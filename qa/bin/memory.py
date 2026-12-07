#!/usr/bin/env python3
"""P0 / P0b / P5 — Memória delta, glossário estruturado e suíte de regressão (sem LLM).

Uso:
  python3 qa/bin/memory.py show                           # P0: lê só hash/versão do índice
  python3 qa/bin/memory.py regress <run_dir>              # P0b: roda regression.json sem LLM
  python3 qa/bin/memory.py update <consolidado.json> <run_dir> [glossary_patch.json]
"""
import hashlib, json, os, sys, time

MEM = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "memory")
IDX = os.path.join(MEM, "index.json")


def load(p, default):
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else default


def save(p, d):
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def sha256_files(names):
    h = hashlib.sha256()
    for n in sorted(names):
        p = os.path.join(MEM, n)
        if os.path.exists(p):
            h.update(n.encode()); h.update(open(p, "rb").read())
    return h.hexdigest()[:16]


def ensure_files():
    os.makedirs(MEM, exist_ok=True)
    defaults = {
        "glossary.json": {"idioma_origem": "pt-BR", "idioma_alvo": "pt-BR", "termos": [], "entradas": []},
        "issues.json": [],
        "references.json": [],
        "regression.json": [],
        "environment.json": {},
    }
    for name, d in defaults.items():
        p = os.path.join(MEM, name)
        if not os.path.exists(p):
            save(p, d)


def refresh_index(last_run=None):
    ensure_files()
    idx = load(IDX, {"versao": 2, "arquivos": {
        "glossario": "glossary.json", "problemas": "issues.json",
        "referencias": "references.json", "regressao": "regression.json",
        "ambiente": "environment.json"}})
    idx["versao"] = 2
    idx["arquivos"]["regressao"] = "regression.json"
    iss = load(os.path.join(MEM, "issues.json"), [])
    gl = load(os.path.join(MEM, "glossary.json"), {})
    reg = load(os.path.join(MEM, "regression.json"), [])
    refs = load(os.path.join(MEM, "references.json"), [])
    idx["hash"] = sha256_files(idx["arquivos"].values())
    if last_run:
        idx["ultimo_run"] = last_run
    idx["resumo"] = {
        "glossario_termos": len(gl.get("termos", [])) + len(gl.get("entradas", [])),
        "problemas_total": len(iss),
        "problemas_abertos": sum(1 for i in iss if i.get("status", "aberto") == "aberto"),
        "referencias": len(refs),
        "testes_regressao": len(reg),
    }
    idx["atualizado"] = time.strftime("%Y-%m-%dT%H:%M:%S")
    save(IDX, idx)
    return idx


def run_regression(run_dir):
    reg = load(os.path.join(MEM, "regression.json"), [])
    out = {"total": len(reg), "falhas": [], "passaram": 0, "ignorados": 0}
    actions_p = os.path.join(run_dir, "logs", "actions.jsonl")
    texts_p = os.path.join(run_dir, "evidence", "texts.json")
    acts = [json.loads(l) for l in open(actions_p, encoding="utf-8") if l.strip()] if os.path.exists(actions_p) else []
    texts = load(texts_p, [])
    all_text = "\n".join(t.get("texto", "") for t in texts)
    for r in reg:
        chk = r.get("checagem", "")
        esp = r.get("esperado", "")
        if chk.startswith("texto_presente:"):
            needle = chk.split(":", 1)[1]
            ok = needle.lower() in all_text.lower()
            (out["falhas"].append({**r, "motivo": f"'{needle}' ausente em texts.json"}) if not ok else None)
            out["passaram"] += int(ok)
        elif chk.startswith("texto_ausente:"):
            needle = chk.split(":", 1)[1]
            ok = needle.lower() not in all_text.lower()
            (out["falhas"].append({**r, "motivo": f"'{needle}' ainda aparece em texts.json"}) if not ok else None)
            out["passaram"] += int(ok)
        elif chk.startswith("acao_ok:"):
            needle = chk.split(":", 1)[1]
            matched = [a for a in acts if needle.lower() in (a.get("acao") or "").lower()]
            ok = bool(matched) and not any(a.get("falha") for a in matched)
            (out["falhas"].append({**r, "motivo": f"ação '{needle}' ausente ou falhou"}) if not ok else None)
            out["passaram"] += int(ok)
        else:
            out["ignorados"] += 1
    os.makedirs(os.path.join(run_dir, "evidence"), exist_ok=True)
    save(os.path.join(run_dir, "evidence", "regression_result.json"), out)
    print(json.dumps(out, ensure_ascii=False))


def key_of(item):
    base = (str(item.get("local", "")) + "|" + str(item.get("correcao", ""))[:80]).lower()
    return hashlib.sha1(base.encode()).hexdigest()[:12]


def update_memory(consolidado_path, run_dir, glossary_patch=None):
    ensure_files()
    cons = load(consolidado_path, {})
    iss = load(os.path.join(MEM, "issues.json"), [])
    reg = load(os.path.join(MEM, "regression.json"), [])
    known_iss = {i.get("chave") for i in iss}
    known_reg = {(r.get("tela"), r.get("checagem")) for r in reg}
    added_iss, added_reg = 0, 0
    for it in cons.get("itens", []):
        k = key_of(it)
        if k not in known_iss:
            iss.append({
                "chave": k, "id": it.get("id"), "sev": it.get("sev"),
                "local": it.get("local"), "evidencia": it.get("evidencia"),
                "correcao": it.get("correcao"), "validacao": it.get("validacao"),
                "status": "aberto", "run": os.path.basename(run_dir),
                "registrado": time.strftime("%Y-%m-%d"),
            })
            known_iss.add(k); added_iss += 1
        rg = it.get("regressao")
        if isinstance(rg, dict) and rg.get("checagem"):
            rk = (str(it.get("local", "")), rg["checagem"])
            if rk not in known_reg:
                reg.append({"tela": str(it.get("local", "")), "checagem": rg["checagem"],
                            "esperado": rg.get("esperado", ""), "origem": it.get("id")})
                known_reg.add(rk); added_reg += 1
    save(os.path.join(MEM, "issues.json"), iss)
    save(os.path.join(MEM, "regression.json"), reg)
    if glossary_patch and os.path.exists(glossary_patch):
        gl = load(os.path.join(MEM, "glossary.json"), {"idioma_origem": "pt-BR", "idioma_alvo": "pt-BR", "termos": [], "entradas": []})
        gl.setdefault("entradas", [])
        patch = load(glossary_patch, [])
        seen_e = {e.get("termo_alvo", "").lower() for e in gl["entradas"]}
        terms = set(gl.get("termos", []))
        for e in patch:
            if isinstance(e, str):
                terms.add(e)
            elif isinstance(e, dict) and e.get("termo_alvo"):
                terms.add(e["termo_alvo"])
                if e["termo_alvo"].lower() not in seen_e:
                    gl["entradas"].append({
                        "termo_origem": e.get("termo_origem", e["termo_alvo"]),
                        "termo_alvo": e["termo_alvo"],
                        "contexto": e.get("contexto", ""),
                    })
                    seen_e.add(e["termo_alvo"].lower())
        gl["termos"] = sorted(terms, key=str.lower)
        save(os.path.join(MEM, "glossary.json"), gl)
    idx = refresh_index(last_run=os.path.basename(run_dir))
    print(f"P5 OK: +{added_iss} problemas, +{added_reg} regressões | hash={idx['hash']}")


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "show"
    if cmd == "show":
        idx = refresh_index()
        print(json.dumps(idx, ensure_ascii=False, indent=1))
    elif cmd == "regress":
        run_regression(sys.argv[2])
    elif cmd == "update":
        update_memory(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else None)


if __name__ == "__main__":
    main()
