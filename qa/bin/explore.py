#!/usr/bin/env python3
"""FASE 1.2 — exploração automatizada com xdotool (teclado/mouse reais) + OCR/OpenCV para achar
botões na tela. Executado DENTRO do display isolado (DISPLAY do Xwayland do gamescope).

Variáveis: QA_RUN (pasta do run), QA_CMD, QA_STATE, QA_T0 (epoch do lançamento do jogo).
Cada ação vai para logs/actions.jsonl com timestamp, local nomeado, zona e posição lidas do jogo.
"""
import json, os, subprocess, time, re

RUN = os.environ["QA_RUN"]
CMD = os.environ["QA_CMD"]
STATE = os.environ["QA_STATE"]
T0 = float(os.environ["QA_T0"])
LOG = open(os.path.join(RUN, "logs", "actions.jsonl"), "a", encoding="utf-8")
SHOT = os.path.join(RUN, "logs", "_probe.png")
local_atual = "inicio"


def state():
    try:
        return json.load(open(STATE))
    except Exception:
        return {}


def log(acao, **extra):
    s = state()
    rec = {"t_rel": round(time.time() - T0, 2), "ts": time.strftime("%H:%M:%S"), "acao": acao,
           "local": local_atual, "zona": s.get("zona"), "pos": s.get("pos"),
           "swimming": s.get("swimming"), "alvo": s.get("alvo"), "hp": s.get("hp"),
           "paineis": {k: v for k, v in (s.get("paineis") or {}).items() if v}}
    rec.update(extra)
    LOG.write(json.dumps(rec, ensure_ascii=False) + "\n"); LOG.flush()
    print("[ACT]", rec["t_rel"], acao, rec["zona"], rec["pos"], extra or "")


def xdo(*args):
    subprocess.run(["xdotool", *args], capture_output=True)


def tap(k, wait=0.5, acao=None):
    xdo("key", "--delay", "60", k)
    log(acao or f"tecla {k}")
    time.sleep(wait)


def hold(keys, secs, acao=None):
    ks = keys.split("+")
    pos0 = state().get("pos")
    for k in ks: xdo("keydown", k)
    time.sleep(secs)
    for k in reversed(ks): xdo("keyup", k)
    time.sleep(0.15)
    pos1 = state().get("pos")
    d = None
    if pos0 and pos1:
        d = round(((pos1[0] - pos0[0]) ** 2 + (pos1[1] - pos0[1]) ** 2) ** 0.5, 1)
    log(acao or f"segurar {keys} {secs}s", desloc_px=d, de=pos0)
    return d


def click(x, y, acao, wait=0.6, button="1"):
    xdo("mousemove", str(x), str(y)); time.sleep(0.12)
    xdo("click", button)
    log(acao, clique=[x, y]); time.sleep(wait)


def wheel(direction, n=1, acao=None):
    for _ in range(n): xdo("click", "4" if direction == "up" else "5"); time.sleep(0.12)
    log(acao or f"roda {direction} x{n}")


def bridge(cmd, wait=0.5):
    with open(CMD, "a") as f: f.write(cmd + "\n")
    time.sleep(wait)


def tp(x, y, nome, wait=1.0):
    global local_atual
    local_atual = nome
    bridge(f"tp {x} {y}", 0.45)
    log(f"desloca (atalho QA) -> {nome}", destino=[x, y])
    time.sleep(wait)


def set_time(day, minute, nome):
    bridge(f"time {day} {minute}", 0.5)
    log(f"ajusta hora (atalho QA) dia {day} min {minute} ({nome})")


def ocr_find(words):
    """Procura qualquer palavra da lista no quadro atual (tesseract TSV, 2x, por+eng). Retorna centro (x,y)."""
    if os.path.exists(SHOT): os.remove(SHOT)
    bridge(f"shot {SHOT}", 0.6)
    for _ in range(10):
        if os.path.exists(SHOT) and os.path.getsize(SHOT) > 1000: break
        time.sleep(0.2)
    big = SHOT.replace(".png", "_2x.png")
    subprocess.run(["convert", SHOT, "-resize", "200%", "-colorspace", "Gray", "-normalize", big], capture_output=True)
    rows = []
    for img, sc in ((big, 2), (SHOT, 1)):
        r = subprocess.run(["tesseract", img, "-", "-l", "por+eng", "--psm", "11", "tsv"],
                           capture_output=True, text=True)
        rows += [ln.split("\t") + [str(sc)] for ln in r.stdout.splitlines()[1:]]
    for w in words:
        for c in rows:
            if len(c) >= 13 and c[11].strip() and re.sub(r"\W", "", c[11]).lower().startswith(w.lower()):
                sc = int(c[-1])
                x, y, ww, hh = int(c[6]) // sc, int(c[7]) // sc, int(c[8]) // sc, int(c[9]) // sc
                return (x + ww // 2, y + hh // 2), c[11]
    return None, None


def click_text(words, acao, fallback_key=None, wait=0.8):
    pt, found = ocr_find(words)
    if pt:
        click(pt[0], pt[1], f"{acao} (OCR: '{found}')", wait)
        return True
    if fallback_key:
        tap(fallback_key, wait, f"{acao} (OCR falhou -> tecla {fallback_key})")
    else:
        log(f"{acao} (OCR nao encontrou {words})", falha=True)
    return False


def panel(name):
    return bool((state().get("paineis") or {}).get(name))


def anchor(name, ox, oy, nome, wait=0.9):
    global local_atual
    local_atual = nome
    bridge(f"anchor {name} {ox} {oy}", 0.45)
    log(f"desloca (atalho QA) -> {nome}", ancora=name)
    time.sleep(wait)


def main():
    global local_atual
    # aguarda o jogo exibir a tela de título
    for _ in range(60):
        if panel("titulo"): break
        time.sleep(0.5)
    time.sleep(1.5)
    local_atual = "tela_titulo"
    log("ui: tela de título visível")
    time.sleep(1.2)
    click_text(["Opções", "Opcoes", "Opç"], "ui: menu Opções", wait=1.8)
    click_text(["Voltar"], "ui: Voltar das Opções", fallback_key="Escape", wait=1.0)
    click_text(["Escolher"], "ui: menu Escolher jornada", wait=1.8)
    click_text(["Voltar"], "ui: Voltar de Escolher jornada", fallback_key="Escape", wait=1.0)
    click_text(["Iniciar"], "ui: Iniciar jornada", fallback_key="Return", wait=1.8)
    local_atual = "selecao_personagem"
    log("ui: seleção de personagem")
    click_text(["Iniciar"], "ui: confirmar personagem (Iniciar jornada)", fallback_key="Return", wait=1.8)
    local_atual = "prologo"
    for i in range(5):
        if not panel("prologo"):
            break
        click_text(["Continuar", "Entrar"], f"ui: prólogo página {i + 1}", fallback_key="Return", wait=1.6)
    if panel("prologo"):
        click_text(["Pular"], "ui: pular prólogo", fallback_key="Escape", wait=1.2)
    for _ in range(10):
        if not panel("titulo") and not panel("prologo"): break
        time.sleep(0.5)
    local_atual = "clareira_casa"
    log("jogo: personagem no mundo")
    time.sleep(1.5)

    # --- Zona 1: controles básicos e casa ---
    hold("d", 1.0, "mover D (andar) na clareira")
    hold("a", 1.0, "mover A (andar)")
    hold("Shift_L+Right", 1.0, "correr seta direita + Shift")
    hold("w", 1.2, "mover W rumo à casa")
    hold("w", 0.8, "W contra a fachada da casa")
    tap("e", 1.0, "E diante da fachada")
    local_atual = "porta_casa"
    bridge("door", 0.5); log("desloca (atalho QA) -> porta da casa")
    hold("w", 0.7, "entrar pela porta (W)")
    local_atual = "interior_casa"
    time.sleep(0.8)
    anchor("forest_book", 0, 30, "interior_casa_livro")
    hold("w", 0.25, "aproximar do Livro")
    tap("space", 1.6, "Espaço descobrir o Livro")
    if panel("dialogo"): tap("Escape", 0.8, "fechar mensagem")
    hold("a", 0.8, "andar no interior oeste")
    hold("d", 1.2, "andar no interior leste")
    tap("j", 1.6, "ui: abrir Livro (J)")
    for nome in ["Floresta", "Receitas", "Missões", "Jornada", "Cooperativo", "Opções"]:
        click_text([nome], f"ui: aba do Livro '{nome}'", wait=1.4)
    click_text(["Conquistas"], "ui: Conquistas", wait=1.2)
    tap("j", 1.0, "ui: fechar Livro (J)")
    tp(4600, 767, "interior_casa_saida", 0.6)
    hold("s", 0.9, "sair pela porta (S)")
    local_atual = "clareira_casa"
    tap("i", 1.6, "ui: abrir Mochila (I)")
    tap("i", 0.8, "ui: fechar Mochila (I)")
    tap("b", 1.6, "ui: abrir Oficina/Construção (B)")
    click_text(["Utens"], "ui: aba Utensílios da Oficina", wait=1.2)
    click_text(["Abrigo", "Casa"], "ui: aba Abrigo da Oficina", wait=1.2)
    tap("Escape", 1.0, "ui: fechar Oficina (Esc)")
    tap("c", 1.4, "ui: seletor de personagem (C)")
    tap("Escape", 0.8, "ui: fechar seletor")
    for k in ["1", "2", "3"]:
        tap(k, 0.5, f"selecionar ferramenta {k}")
    wheel("down", 2, "roda do mouse troca ferramenta")
    tap("Escape", 1.4, "ui: menu de pausa (Esc)")
    tap("Escape", 0.8, "ui: retomar (Esc)")

    # coleta e caminhada pela terra firme
    tp(1020, 920, "terra_firme_pomares")
    for k, s in [("d", 1.0), ("s", 1.0), ("a", 1.0)]:
        hold(k, s, f"caminhar {k} nos pomares")
        tap("f", 0.8, "F colher/coletar")
        tap("space", 0.8, "Espaço coletar")
    tp(980, 260, "mata_densa_norte")
    hold("d", 1.5, "caminhar na mata densa")
    hold("w", 1.0, "avançar contra vegetação ao norte")
    tp(1640, 550, "ponte_oeste")
    hold("d", 2.4, "atravessar ponte rústica para a aldeia (D)")
    local_atual = "aldeia"
    hold("d", 1.2, "entrar no terreiro da aldeia")
    tp(2390, 495, "aldeia_paje_malocas")
    for anc, nome in [("healer", "aldeia_paje"), ("elder", "aldeia_ancia"),
                      ("craftsman", "aldeia_artesao"), ("hunter_npc", "aldeia_cacador")]:
        anchor(anc, 0, 26, nome)
        hold("w", 0.2, f"virar para morador ({nome})")
        tap("e", 2.2, f"E conversar ({nome})")
        if panel("dialogo"):
            tap("Return", 1.2, "avançar diálogo (Enter)")
        if panel("dialogo"):
            tap("Escape", 0.7, "fechar diálogo (Esc)")
    tp(2040, 1272, "trapiche_clareira")
    hold("d", 1.0, "andar sobre o trapiche da clareira")
    tap("3", 0.5, "equipar vara (3)")
    tap("e", 3.5, "E lançar linha no trapiche")
    tap("e", 1.2, "E recolher linha")
    hold("d", 1.5, "seguir para a água (nado)")
    local_atual = "igarape_nado"
    hold("s", 1.5, "nadar no igarapé")
    tp(2460, 1680, "margens_sul_igarape")
    tap("f", 0.8, "F coletar barro/argila")
    tp(1460, 1960, "trilha_sul_saida_zona1")
    hold("s", 3.0, "seguir trilha sul até a Zona 2")
    local_atual = "varzea_entrada"

    # --- Zona 2 ---
    tp(7200, 240, "varzea_trilha_central_norte")
    hold("s", 2.5, "descer trilha central da várzea")
    tp(6680, 500, "varzea_cultivos_oeste")
    hold("a", 1.2, "percorrer cultivos oeste"); tap("f", 0.8, "F colher cultivo")
    tp(7460, 560, "varzea_cultivos_leste")
    hold("d", 1.2, "percorrer cultivos leste"); tap("f", 0.8, "F colher cultivo")
    tp(6500, 1310, "varzea_pastagem_sudoeste")
    hold("a", 1.4, "percorrer pastagem"); tap("e", 1.0, "E interagir com animal")
    tp(6965, 1410, "varzea_barreiro")
    hold("d", 1.4, "barreiro")
    tp(7240, 1080, "varzea_engenho_sudeste")
    hold("d", 1.4, "área do engenho"); tap("b", 1.4, "ui: Oficina no engenho"); tap("Escape", 0.8, "fechar")
    set_time(1, 720, "cheia")
    tp(7930, 820, "varzea_igarape_leste_cheia", 1.6)
    hold("d", 1.2, "margem alagável na cheia")
    set_time(35, 720, "vazante")
    tp(7930, 820, "varzea_igarape_leste_vazante", 1.6)
    hold("d", 1.2, "margem na vazante")
    set_time(1, 600, "manhã")
    tp(7675, 1600, "varzea_trilha_sul")
    hold("s", 3.0, "seguir trilha sul até a Zona 3")

    # --- Zona 3 ---
    tp(9840, 250, "foz_entrada_norte")
    hold("s", 1.6, "entrar na região costeira")
    tp(10220, 560, "foz_coqueirais_dende_oeste")
    hold("a", 1.2, "coqueirais"); tap("f", 0.8, "F colher coco/dendê")
    tp(10620, 440, "foz_amendoim_especiarias")
    hold("d", 1.0, "área de amendoim e especiarias"); tap("f", 0.8, "F colher")
    tp(11180, 520, "foz_alargamento_viveiro")
    hold("d", 1.0, "margem do alargamento")
    anchor("costa_peixe", -28, 12, "foz_viveiro_peixes")
    tap("e", 1.6, "E viveiro/cercado de peixes"); tap("Escape", 0.8, "fechar")
    tp(11135, 738, "foz_trapiche_entrada")
    hold("w+d", 0.55, "subir no trapiche da foz (W+D)")
    hold("d", 0.25, "avançar no trapiche (D)")
    tap("e", 3.0, "E pescar no trapiche da foz"); tap("e", 1.0, "E recolher")
    tp(11010, 955, "foz_extracao_sal_sul")
    hold("a", 1.0, "salinas"); tap("f", 0.8, "F coletar sal")
    tp(10420, 930, "foz_trilhas_sul")
    hold("a", 1.5, "trilha natural sul")

    # --- Atmosfera, perigos e sobrevivência ---
    tp(548, 480, "clareira_atmosfera")
    set_time(1, 870, "tarde/chuva"); time.sleep(2.0); log("observar clima tarde")
    set_time(1, 1080, "entardecer"); time.sleep(2.0); log("observar entardecer")
    set_time(1, 1290, "noite"); time.sleep(2.0); log("observar noite na clareira")
    tp(2210, 545, "aldeia_noite"); time.sleep(2.0)
    set_time(16, 620, "dia")
    tp(1420, 1545, "mata_sul_predador")
    time.sleep(2.5); log("aguardar aproximação de predador")
    hold("Shift_L+a", 1.5, "fugir correndo de predador")
    tp(468, 520, "clareira_final")
    tap("Escape", 1.2, "ui: menu de pausa final")
    log("fim da exploração")
    time.sleep(1.0)
    bridge("quit", 0.2)


if __name__ == "__main__":
    try:
        main()
    finally:
        LOG.close()
