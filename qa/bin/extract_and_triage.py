#!/usr/bin/env python3
"""P1.4-P1.6 + P2 — Extração local, dedup pHash/SSIM, OCR estruturado (texts.json),
mosaicos e triagem determinística (hunspell, placeholders, WCAG AA OpenCV, anomalias de ação)
respeitando orçamento max_imgs_agente=40.

Uso: python3 qa/bin/extract_and_triage.py qa/runs/<id>
"""
import hashlib, json, os, re, shutil, subprocess, sys
import cv2
import numpy as np

RUN = os.path.abspath(sys.argv[1])
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MEM = os.path.join(ROOT, "qa", "memory")
VIDEO = os.path.join(RUN, "video", "session.mp4")
FR_ALL = os.path.join(RUN, "frames", "all")
SHOTS = os.path.join(RUN, "shots")
EVD = os.path.join(RUN, "evidence")
LOGS = os.path.join(RUN, "logs")
FPS = 30
HASH_DIST = 6
SSIM_DUP = 0.93
MAX_GAP_S = 6.0
MAX_IMGS = 40


def sh(cmd, inp=None):
    return subprocess.run(cmd, input=inp, capture_output=True, text=True)


def dhash(gray):
    s = cv2.resize(gray, (9, 8), interpolation=cv2.INTER_AREA)
    return int("".join("1" if b else "0" for b in (s[:, 1:] > s[:, :-1]).flatten()), 2)


def ssim(a, b):
    a = cv2.resize(a, (320, 180)).astype(np.float64)
    b = cv2.resize(b, (320, 180)).astype(np.float64)
    c1, c2 = (0.01 * 255) ** 2, (0.03 * 255) ** 2
    ma, mb = cv2.GaussianBlur(a, (7, 7), 1.5), cv2.GaussianBlur(b, (7, 7), 1.5)
    sa = cv2.GaussianBlur(a * a, (7, 7), 1.5) - ma ** 2
    sb = cv2.GaussianBlur(b * b, (7, 7), 1.5) - mb ** 2
    sab = cv2.GaussianBlur(a * b, (7, 7), 1.5) - ma * mb
    return float((((2 * ma * mb + c1) * (2 * sab + c2)) / ((ma ** 2 + mb ** 2 + c1) * (sa + sb + c2))).mean())


def rel_lum(bgr):
    rgb = np.array([bgr[2], bgr[1], bgr[0]], dtype=np.float64) / 255.0
    lin = np.where(rgb <= 0.03928, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    return float(0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2])


def wcag_contrast(crop):
    """Estima razão de contraste WCAG (1..21) entre texto (percentil extremo) e fundo (borda)."""
    if crop.size == 0 or crop.shape[0] < 4 or crop.shape[1] < 4:
        return None
    border = np.concatenate([crop[0, :], crop[-1, :], crop[:, 0], crop[:, -1]], axis=0)
    bg = np.median(border, axis=0)
    bg_l = rel_lum(bg)
    flat = crop.reshape(-1, 3)
    lums = 0.2126 * (flat[:, 2] / 255.0) + 0.7152 * (flat[:, 1] / 255.0) + 0.0722 * (flat[:, 0] / 255.0)
    fg = flat[np.argmin(lums)] if bg_l > 0.35 else flat[np.argmax(lums)]
    fg_l = rel_lum(fg)
    hi, lo = max(bg_l, fg_l), min(bg_l, fg_l)
    return round((hi + 0.05) / (lo + 0.05), 2)


def load_actions():
    p = os.path.join(LOGS, "actions.jsonl")
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []


def action_at(acts, t):
    best = None
    for a in acts:
        if a.get("t_video", -1) <= t + 0.08:
            best = a
        else:
            break
    return best


def anomaly_flags(img):
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    m, s = float(g.mean()), float(g.std())
    f = []
    if m < 10: f.append("quase_preto")
    if m > 245: f.append("quase_branco")
    if s < 5: f.append("uniforme")
    return f


def make_mosaics(items, prefix, out_dir):
    paths = []
    for k in range(0, len(items), 12):
        chunk = items[k:k + 12]
        tiles = []
        for m in chunk:
            im = cv2.imread(os.path.join(RUN, m["shot"]))
            if im is None:
                continue
            im = cv2.resize(im, (426, 240))
            lbl = f"#{m['index']} {m['t']:.1f}s {(m.get('tela') or '')[:16]} {(m.get('acao') or '')[:22]}"
            cv2.rectangle(im, (0, 0), (426, 18), (0, 0, 0), -1)
            cv2.putText(im, lbl, (4, 13), cv2.FONT_HERSHEY_SIMPLEX, 0.38, (255, 255, 255), 1, cv2.LINE_AA)
            tiles.append(im)
        while len(tiles) < 12:
            tiles.append(np.zeros((240, 426, 3), np.uint8))
        rows = [np.hstack(tiles[r * 4:(r + 1) * 4]) for r in range(3)]
        p = os.path.join(out_dir, f"{prefix}_{k // 12:02d}.jpg")
        cv2.imwrite(p, np.vstack(rows), [cv2.IMWRITE_JPEG_QUALITY, 82])
        paths.append(os.path.relpath(p, RUN))
    return paths


def main():
    for d in (FR_ALL, SHOTS, EVD, os.path.join(EVD, "mosaics"), os.path.join(EVD, "crops")):
        if os.path.isdir(d) and d in (FR_ALL, SHOTS, os.path.join(EVD, "crops")):
            shutil.rmtree(d)
        os.makedirs(d, exist_ok=True)

    r = sh(["ffmpeg", "-y", "-loglevel", "error", "-i", VIDEO, "-vf", f"fps={FPS}", "-q:v", "3",
            os.path.join(FR_ALL, "f_%06d.jpg")])
    if r.returncode != 0:
        print(r.stderr); sys.exit(1)

    files = sorted(os.listdir(FR_ALL))
    acts = load_actions()
    meta = json.load(open(os.path.join(LOGS, "session_meta.json"))) if os.path.exists(os.path.join(LOGS, "session_meta.json")) else {}
    vid_dur = len(files) / FPS
    scale = (vid_dur / meta["wall_s"]) if meta.get("wall_s") else 1.0
    for a in acts:
        if "t_rel" in a:
            a["t_video"] = round(a["t_rel"] * scale, 2)
    with open(os.path.join(LOGS, "actions.jsonl"), "w", encoding="utf-8") as fo:
        for a in acts:
            fo.write(json.dumps(a, ensure_ascii=False) + "\n")

    act_idx = {}
    for a in acts:
        if "t_video" in a:
            act_idx.setdefault(int(round((a["t_video"] + 0.5) * FPS)) + 1, a)

    manifest = []
    prev_g, prev_h, last_t = None, None, -999.0
    for i, fn in enumerate(files, start=1):
        t = (i - 1) / FPS
        im = cv2.imread(os.path.join(FR_ALL, fn))
        if im is None:
            continue
        g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY)
        h = dhash(g)
        reason = []
        if prev_g is None:
            reason.append("inicio")
        else:
            hd = bin(h ^ prev_h).count("1")
            if hd > HASH_DIST:
                s = ssim(g, prev_g)
                if s < SSIM_DUP:
                    reason.append(f"mudanca_cena(hd={hd},ssim={s:.2f})")
        if i in act_idx:
            reason.append("acao")
        an = anomaly_flags(im)
        if an:
            reason.append("anomalia:" + "+".join(an))
        if not reason and t - last_t >= MAX_GAP_S:
            reason.append("periodico")
        if reason:
            out = f"shot_{i:06d}.jpg"
            shutil.copy(os.path.join(FR_ALL, fn), os.path.join(SHOTS, out))
            a = action_at(acts, t) or {}
            manifest.append({
                "index": i, "t": round(t, 2), "shot": f"shots/{out}",
                "phash": f"{h:016x}", "motivo": reason,
                "tela": a.get("local") or "desconhecido",
                "zona": a.get("zona"), "acao": a.get("acao"),
                "paineis": list((a.get("paineis") or {}).keys()),
                "pos": a.get("pos"),
            })
            prev_g, prev_h, last_t = g, h, t

    # OCR estruturado em quadros de UI/menus/diálogo/livro/HUD (evitando excesso)
    ui_items = [m for m in manifest if (
        m["paineis"] or "ui:" in (m["acao"] or "") or "E conversar" in (m["acao"] or "")
        or "inicio" in m["motivo"] or m["tela"] in ("tela_titulo", "selecao_personagem", "prologo", "clareira_casa")
    )]
    # deduplica por tela+paineis mantendo até 2 amostras por estado para não estourar tempo
    ocr_targets, seen_state = [], {}
    for m in ui_items:
        st = (m["tela"], tuple(sorted(m["paineis"])), (m["acao"] or "")[:24])
        if seen_state.get(st, 0) < 1:
            ocr_targets.append(m); seen_state[st] = 1
    ocr_targets = ocr_targets[:45]

    texts = []
    wcag_issues = []
    tid = 0
    tmp_ocr = os.path.join(EVD, "_ocr2x.png")
    for m in ocr_targets:
        im = cv2.imread(os.path.join(RUN, m["shot"]))
        g = cv2.resize(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
        cv2.imwrite(tmp_ocr, g)
        r = sh(["tesseract", tmp_ocr, "-", "-l", "por+eng", "--psm", "11", "tsv"])
        lines = {}
        for row in r.stdout.splitlines()[1:]:
            c = row.split("\t")
            if len(c) < 12 or not c[11].strip():
                continue
            conf = float(c[10]) if c[10].replace("-", "").replace(".", "").isdigit() else -1
            if conf < 45:
                continue
            lk = (c[2], c[3], c[4])
            x, y, w, h = int(c[6]) // 2, int(c[7]) // 2, int(c[8]) // 2, int(c[9]) // 2
            e = lines.setdefault(lk, {"words": [], "x0": x, "y0": y, "x1": x + w, "y1": y + h, "confs": []})
            e["words"].append(c[11].strip()); e["confs"].append(conf)
            e["x0"] = min(e["x0"], x); e["y0"] = min(e["y0"], y)
            e["x1"] = max(e["x1"], x + w); e["y1"] = max(e["y1"], y + h)
        for e in lines.values():
            txt = " ".join(e["words"]).strip()
            if len(txt) < 3:
                continue
            tid += 1
            bbox = [e["x0"], e["y0"], e["x1"] - e["x0"], e["y1"] - e["y0"]]
            pad = 3
            crop = im[max(0, e["y0"] - pad):min(720, e["y1"] + pad), max(0, e["x0"] - pad):min(1280, e["x1"] + pad)]
            cr = wcag_contrast(crop)
            rec = {"id": f"T-{tid:04d}", "texto": txt, "bbox": bbox, "tela": m["tela"],
                   "shot": m["shot"], "t": m["t"], "acao": m["acao"], "conf_ocr": round(sum(e["confs"]) / len(e["confs"]), 1),
                   "wcag": cr, "altura_px": bbox[3]}
            texts.append(rec)
            if (cr is not None and cr < 4.5 and bbox[3] < 24) or bbox[3] < 10:
                wcag_issues.append({"id": rec["id"], "tela": m["tela"], "shot": m["shot"], "t": m["t"],
                                    "texto": txt, "bbox": bbox, "wcag": cr, "altura_px": bbox[3]})
    if os.path.exists(tmp_ocr):
        os.remove(tmp_ocr)

    # P2 pré-filtro determinístico de linguagem (hunspell pt_BR + glossário + placeholders)
    gl = json.load(open(os.path.join(MEM, "glossary.json"), encoding="utf-8")) if os.path.exists(os.path.join(MEM, "glossary.json")) else {}
    whitelist = {w.lower() for w in gl.get("termos", [])}
    whitelist |= {e.get("termo_alvo", "").lower() for e in gl.get("entradas", [])}
    # desdobra palavras hifenizadas do glossário
    for w in list(whitelist):
        for p in w.split("-"):
            if len(p) >= 3:
                whitelist.add(p)

    words_map = {}
    placeholder_hits = []
    for rec in texts:
        txt = rec["texto"]
        if re.search(r"%[sdif]|\{\d+\}|\{[a-z_]+\}|Ã[£©ª¡³µº]|â€", txt):
            placeholder_hits.append(rec)
        for tok in re.findall(r"[A-Za-zÀ-ÖØ-öø-ÿ]{3,}", txt):
            if tok.lower() not in whitelist:
                words_map.setdefault(tok, []).append(rec["id"])

    hunspell_suspects = []
    if words_map:
        r = sh(["hunspell", "-d", "pt_BR", "-l"], inp="\n".join(words_map.keys()) + "\n")
        for bad in sorted(set(ln.strip() for ln in r.stdout.splitlines() if ln.strip())):
            if bad.lower() not in whitelist and len(bad) >= 4:
                hunspell_suspects.append({"palavra": bad, "ocorrencias": words_map.get(bad, [])[:5]})

    # P2 anomalias de ações (actions.jsonl)
    action_anomalies = []
    for a in acts:
        if a.get("falha"):
            action_anomalies.append({"t": a.get("t_video"), "tela": a.get("local"), "acao": a.get("acao"), "motivo": "ocr_nao_encontrou"})
        if a.get("desloc_px") is not None and a["desloc_px"] == 0.0 and "parede" not in (a.get("acao") or "") and "fachada" not in (a.get("acao") or ""):
            action_anomalies.append({"t": a.get("t_video"), "tela": a.get("local"), "acao": a.get("acao"), "motivo": "deslocamento_zero", "paineis": a.get("paineis")})

    # Mosaicos + seleção por agente respeitando ORCAMENTO (max_imgs_agente=40)
    scenery_items = [m for m in manifest if not m["paineis"] and m["tela"] not in ("tela_titulo", "selecao_personagem", "prologo")]
    ui_mosaics = make_mosaics(ocr_targets[:36], "ui", os.path.join(EVD, "mosaics"))
    scenery_mosaics = make_mosaics(scenery_items[:72], "scenery", os.path.join(EVD, "mosaics"))

    # Recortes de alta resolução para suspeitos WCAG/linguagem (até 12)
    crops_A, crops_C = [], []
    for idx_w, w in enumerate(wcag_issues[:10]):
        im = cv2.imread(os.path.join(RUN, w["shot"]))
        if im is None: continue
        x, y, ww, hh = w["bbox"]
        c = im[max(0, y - 24):min(720, y + hh + 24), max(0, x - 40):min(1280, x + ww + 40)]
        p = os.path.join(EVD, "crops", f"wcag_{idx_w:02d}_{w['id']}.jpg")
        cv2.imwrite(p, c, [cv2.IMWRITE_JPEG_QUALITY, 90])
        crops_C.append({"crop": os.path.relpath(p, RUN), **w})

    # Seleciona frames-chave por zona/cenário para Agente B (<= 16 frames + mosaicos <= 24 total)
    key_B, seen_tela = [], set()
    for m in scenery_items:
        if m["tela"] not in seen_tela:
            key_B.append(m); seen_tela.add(m["tela"])
    key_B = key_B[:18]

    # Seleciona screenshots de telas/estados para Agente C (<= 14 telas + mosaicos + recortes <= 28 total)
    key_C, seen_ui = [], set()
    for m in ocr_targets:
        k = (m["tela"], tuple(m["paineis"]))
        if k not in seen_ui:
            key_C.append(m); seen_ui.add(k)
    key_C = key_C[:14]

    # Grava artefatos finais
    json.dump({"fps": FPS, "total_quadros": len(files), "selecionados": len(manifest),
               "quadros": manifest}, open(os.path.join(EVD, "manifest.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    json.dump(texts, open(os.path.join(EVD, "texts.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    triage_A = {
        "agente": "A", "orcamento_imgs": MAX_IMGS,
        "mosaicos": ui_mosaics[:4], "telas_ui": [m["shot"] for m in key_C[:8]],
        "total_textos_ocr": len(texts),
        "hunspell_suspeitos": hunspell_suspects[:60],
        "placeholders_ou_encoding": placeholder_hits[:20],
        "texts_json": "evidence/texts.json",
    }
    triage_B = {
        "agente": "B", "orcamento_imgs": MAX_IMGS,
        "mosaicos": scenery_mosaics[:6],
        "frames_chave": [{"tela": m["tela"], "zona": m["zona"], "t": m["t"], "shot": m["shot"], "acao": m["acao"]} for m in key_B],
    }
    triage_C = {
        "agente": "C", "orcamento_imgs": MAX_IMGS,
        "mosaicos": ui_mosaics[:4],
        "telas_estados": [{"tela": m["tela"], "paineis": m["paineis"], "t": m["t"], "shot": m["shot"], "acao": m["acao"]} for m in key_C],
        "wcag_suspeitos_total": len(wcag_issues),
        "wcag_recortes": crops_C,
        "acoes_anomalas": action_anomalies[:30],
        "actions_jsonl": "logs/actions.jsonl",
    }
    for name, data in (("triage_A.json", triage_A), ("triage_B.json", triage_B), ("triage_C.json", triage_C)):
        json.dump(data, open(os.path.join(EVD, name), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    st_p = os.path.join(RUN, "state.json")
    st = json.load(open(st_p)) if os.path.exists(st_p) else {}
    st["fase"] = "P2_triagem_concluida"
    st["metricas_p1_p2"] = {
        "quadros_totais": len(files), "quadros_selecionados": len(manifest),
        "textos_ocr": len(texts), "hunspell_suspeitos": len(hunspell_suspects),
        "placeholders_hits": len(placeholder_hits), "wcag_suspeitos": len(wcag_issues),
        "acoes_anomalas": len(action_anomalies),
    }
    json.dump(st, open(st_p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("OK:", json.dumps(st["metricas_p1_p2"], ensure_ascii=False))


if __name__ == "__main__":
    main()
