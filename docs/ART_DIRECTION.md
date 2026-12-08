# Roots of Time — Direção de Arte & Composição de Cenário Lateral

> **Referência artística permanente compartilhada entre todos os agentes.**
> Este documento é a fonte de verdade da composição visual. Todo segmento
> gerado (FLUX.1-dev) e toda decisão de integração seguem este texto.
> Metas: cada região = **uma pintura contínua**, não uma montagem de
> objetos sobrepostos ao fundo (ref.: *The Jungle Book*, *Donkey Kong
> Country*). Identidade amazônica preservada.

---

## 0. Estado atual (o que já existe)

- O jogo **já é um 2D horizontal** (side-scroll): gravidade, pulo, coyote
  time, jump buffer, plataformas one-way, nado. **Movimento/salto/controles
  NÃO mudam** — a tarefa é arte + integração.
- `systems/placement.gd` monta o mundo: fundo em parallax
  (`side_bg_*`, z=-30, **só visível em `mata``) + faixa de chão em tile
  (`side_ground_tile`/`side_sand_tile`, z=-2) + **dezenas de sprites
  independentes sobrepostos** (árvores, arbustos, pedras, casas, fogueiras,
  NPCs, coletáveis) com sombra e shaders (vento/painterly). **Esse é o
  problema "montagem de objetos" a eliminar.**
- 3 zonas + casa. Mundo por zona = 5200×720; viewport 1280×720 @ zoom 1.32.
- **Reaproveitar** (economizar tokens): `reports/design/assets/`
  (keyart, estágios do protagonista, conceito aldeia/várzea);
  `content/riverbanks.json` (heightmaps de chão: `clearing`, `baixada`,
  `varzea_ground`, `costa_ground`); `reports/art_baseline/` (17 capturas).

### Limites do FLUX (obrigatório comunicar)
- **Não existe "FLUX.3"** neste endpoint. Usa-se **`flux.1-dev`**
  (qualidade, 5–100 steps, 768–1344px, `cfg_scale` 1–9, seed reprodutível)
  como equivalente; `flux.2-klein-4b` só para iteração rápida.
- O MCP FLUX é **texto→imagem** (sem imagem-referência/img2img). A
  continuidade entre segmentos é garantida por: **descriptor de estilo
  compartilhado + seed fixo + extremidades sobrepostas + emenda em feather
  no Godot**. (O `tools.generate_image` do OpenCode suporta referência, mas
  a brief manda o MCP FLUX; serve apenas como fallback de validação.)

---

## 1. Os 7 agentes (papéis no piloto `mata`)

1. **Orquestrador** — este ciclo, dependências, prioridade, protege
   movimento/jump/RPCs/save; rodar `tests/run.sh` após mudanças.
2. **Direção de Arte** — este documento (bíblio de composição).
3. **Geração Gráfica** — FLUX.1-dev: 1 keyart → segmentos contínuos →
   camadas separadas **só** para animado/interativo/parallax.
4. **Level Design** — art ↔ geometria: heightmaps → chão real,
   `PLATFORMS`/`DECK_SPANS`/`WATER_SPANS` sobre o terreno pintado.
5. **Culinária & Mecânicas** — estações fixas (fogueira, forno, pilão,
   moinho, engenho) como **parte da cena**, com estados visuais coerentes.
6. **Programação** — reescreve a parte de **fundo+chão** de `placement.gd`
   (segmentos pintados); **deixa intactos** `anchors`, colisões,
   `ZONE_*`, `WATER_SPANS`, `DECK_SPANS`, `PLATFORMS`, toda interação.
7. **Crítico & Validação** — `qa/bin/capture_scene.gd` + `tests/run.sh`;
   checa emendas, objetos flutuantes, escala, perspectiva, alinhamento,
   repetição; devolve aos responsáveis.

---

## 2. Descriptor de estilo compartilhado (o coração da continuidade)

> **O mesmo bloco de estilo vai em TODA geração** (keyart e segmentos),
> só varia a parte de "conteúdo da região". Isto, + seed, + extremidades
> sobrepostas, é o que impede a quebra visual entre segmentos.

```
MEDIUM  : hand-painted digital illustration, painterly, visible brushwork,
          semi-impasto texture, 2D side-scrolling video-game background.
PERSPEC : strict side / eye-level (slightly high) 2D perspective, flat
          ground line, NO top-down, NO isometric, NO vanishing-point
          top-down, NO 3D render.
STRUCT  : ONE continuous scene, 3 depth planes (far / mid / foreground),
          foreground objects physically grounded on a single ground line;
          terrain, trees, roots, rocks, huts and fixed structures are
          PAINTED INTO the scene as one painting — not pasted sprites.
LIGHT   : warm dappled Amazonian sunlight filtering through the canopy,
          soft volumetric light shafts, gentle morning/afternoon glow;
          consistent light direction across the whole segment.
PALETTE : deep forest greens #223d16 / #33501f / #4a7a34 ; warm ochre &
          amber #c9a24a / #e8b85a ; teal water #12565a ; earthy brown
          #5a3d26 ; soft cream highlights; slightly desaturated, matte,
          cohesive (no neon, no flat vector).
SCALE   : child survivor ≈ 70–92 px tall; tall trees 150–290 px; ground
          line sits at y≈560 of 720; cabin ≈ 268 px; huts ≈ 210–230 px.
MOOD    : cozy, lush, mysterious, inviting, lived-in.
REJECT  : no UI / HUD / text / letters, no cartoon outline, no flat vector,
          no photo-realism, no 3D, no top-down/isometric, no hard seam,
          no floating objects, no duplicated/tiling repetition.
REF     : The Jungle Book & Donkey Kong Country lush hand-painted
          side-scroller depth.
```

---

## 3. Esquema de profundidade (3 planos) — anti-"montagem de objetos"

Cada segmento é **uma pintura** com três planos fundidos (não em camadas
separadas, excito parallax de fundo e elementos animados):

| Plano | Conteúdo | Profundidade | Parallax |
|---|---|---|---|
| **Fundo (far)** | copas/arbóreo distante, névoa, céu, sol | mais escuro/azulado, borrado | `bg_tex` (z=-30) |
| **Meio (mid)** | troncos, árvores médias, ruínas, casas, fumaça | meia-luz | pintado no segmento |
| **Frente (foreground)** | sub-bosque, raízes, pedras, chão, estações, água | mais claro/quentes | segment + foreground |

Regras:
- O **chão é parte da pintura**, não um tile repetido. A altura do chão
  segue a `heightmap` (se existir) — ver `content/riverbanks.json`.
- **Sombras de contato** (grounding) são pintadas sob cada objeto de
  frente, nunca um "stamp" genérico.
- Elementos **animados/interativos/parallax** (folhas ao vento, chama da
  fogueira, água, NPCs) ficam em camadas **separadas**; o resto é pintura
  única.

---

## 4. Composição da Zona `mata` (Clareira & Igarapé) — piloto

Percurso da esquerda para a direita (x global, `GROUND_Y=560`):

| x | Conteúdo (geometria real a preservar) |
|---|---|
| 0–290 | entrada/lima, `shelter_work` (290) |
| ~290–470 | **casa abandonada** (`home`, 420) |
| 620–1300 | `craft_bench` (765), fogueira/colheita (880 mandioca, 1070 abóbora, 1260 milho) |
| 1380–2190 | **bosques frutíferos**: banana (1380), açaí (1680), castanha (2040) |
| 2190–2480 | pimenta (2190), plataformas |
| **2480–2980** | **igarapé (água) + ponte rústica** (deck 2495–2965, ponte ~2730) |
| 3000–3120 | margem, trapiche (2455/2910) |
| 3120–4100 | **aldeia indígena**: 3 palafitas (3180/3540/4040), fogueira (3390), NPCs (3120–3650), secador de peixe, pilão |
| 4100–4680 | temperos (3690), horta (3840), **guaianã (4320), cupuaçu (4680)** |
| 5060–5200 | **saída → varzea** (5060–5200) |

### Regras de continuidade específicas da `mata`
- **Uma única direção de luz** (sol alto-esquerda, dourado de manhã) em
  todos os segmentos — mesmo ângulo, mesmo calor.
- **Continuidade de vegetação**: a mesma espécie de copa/arbusto que
  encerra um segmento abre o seguinte; extremidades **sobrepostas ~120 px**
  com feather no Godot.
- **Transição mata→varzea**: à direita o terreno sobe suavemente (a
  `heightmap` `clearing` sobe de y≈132→393) e a luz fica mais aberta
  (campo de cultivo ao longe).
- **Cores**: mata = verdes profundos + âmbar; a água do igarapé é teal
  `#12565a` com espuma creme; a madeira da ponte/casa é marrom `#5a3d26`.

### Segmentação da `mata` (4 segmentos, 16:9, ~1280×720, sobrepostos)
- **A** x 0–1500 : clareira + casa + bancada + bosques (banana/açaí/castanha)
- **B** x 1500–3000 : bosques → **igarapé + ponte** (água teal, espuma)
- **C** x 2900–4300 : margem → **aldeia indígena** (palafitas, fogueira, pilão)
- **D** x 4200–5200 : guaianã/cupuaçu → **subida** para a saída (varzea)
- Cada segmento **herda o descriptor de estilo** e declara "continuação da
  cena anterior, mesmo ângulo de luz, mesma paleta, mesma escala,
  vegetação sobreposta na borda esquerda".

---

## 5. Paleta & escala (tabelas permanentes)

**Paleta base (amazônia, levemente dessaturada, matte):**
- Verde profundo `#223d16` · verde médio `#33501f` · verde folhagem `#4a7a34`
- Âmbar `#c9a24a` · dourado `#e8b85a` · água teal `#12565a` · marrom terra `#5a3d26`
- Creme/destaque `#f3ead0` · céu matinal `#cfe3d6`

**Escala (px, em mundo 720-alto):**
| Elemento | Altura |
|---|---|
| criança sobrevivente | 70–92 (4 estágios: 70/82/92/88) |
| arbusto | 58–92 |
| casa/abrigo | ~268 |
| palafita | 210–230 |
| árvore média | 150–210 |
| árvore grande (castanha/samauma) | 210–290 |
| linha do chão | y = 560 (de 720) |
| superfície da água | y = 566 |

---

## 6. Protocolo de geração (FLUX.1-dev)

1. **1 keyart** (hero da `mata`, com o protagonista para escala) — é a
   referência visual permanente.
2. **Validar** a keyart (coerência, identidade amazônica, estilo).
3. **Segmentos A–D** com o mesmo descriptor + seed + "continuação".
4. **Camadas separadas** só para: parallax de fundo, chama/fumaça da
   fogueira, água animada, folhas ao vento, NPCs, itens coleáveis.
5. **Emenda** no Godot: sobrepor bordas ~120 px com feather horizontal.
6. **QA**: `xvfb-run godot --path . --script res://qa/bin/capture_scene.gd`
   → comparar `reports/art_baseline/`.

---

## 7. Critérios de validação (Crítico & Validação)

- [ ] **Emendas**: sem costura visível entre segmentos.
- [ ] **Flutuantes**: nenhum objeto sem sombra/ancoragem no chão.
- [ ] **Escala**: protagonista ~70–92px; árvores 150–290px; casa ~268px.
- [ ] **Perspectiva**: lado/olho, nunca top-down/isométrico.
- [ ] **Colisões**: `anchors`/colisões não se moveram; plataformas e água
  alinhadas à pintura.
- [ ] **Repetição**: sem tiling visível do chão/fundo.
- [ ] **Identidade**: flora/fauna amazônica (castanheira, açaí, copaíba,
  vitória-régia, onça, tambaqui) coerente.
- [ ] **Funcional**: `tests/run.sh` verde (movimento, pulo, culinária,
  multiplayer intactos).
