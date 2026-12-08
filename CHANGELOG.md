# CHANGELOG - Roots of Time

## [1.0.32] - 2026-12-08

### Correções Críticas
- **Exportação**: Removido `include_filter="content/*.json"` dos presets Linux e Windows (`export_presets.cfg`) — agora o PCK exportado inclui todos os recursos necessários para iniciar o jogo.
- **Salvamento cooperativo**: `Save.write()` agora preserva inventários, vitais, slots selecionados e barras de atalhos de todos os peers (não apenas o peer 1/anfitrião), evitando perda de progresso de jogadores visitantes.
- **Compilação**: Corrigido erro de sintaxe em `placement.gd` (colchete `]` → chave `}`, linha 74) que impedia o carregamento do jogo.
- **Compilação**: Corrigido acesso a variável `fk` fora de escopo em `placement.gd` (linhas 1154-1155).
- **Compilação**: Corrigido KeyError em `can_place_world_object` (`placement.gd:599`) — agora verifica `dyn_camp_nodes.has(k)` antes de acessar.
- **Renderização**: Adicionado `clamp(crouch, 0.0, 1.0)` em `actor.gd` (linha 186) para evitar escala negativa do sprite durante ações.
- **Proporções do personagem**: Alinhado `LIFE_SCALES[3]` (Ancião) de 102.0 para 88.0, consistente com README e suíte de testes (`survival.gd:6`).
- **Balanceamento de vida/vigor**: `LIFE_MAX_HP[3]` (Ancião) de 100 → 120; `LIFE_MAX_STAMINA[3]` de 95 → 100, para que o estágio ancião não seja penalizado em relação ao adulto.
- **Fauna**: Adicionadas entradas `cobra_coral` e `surucucu` ao `ANIM_FRAMEs` em `wildlife.gd`, preenchendo gaps de animação.
- **Recursos gráficos**: Geradas 4 texturas via NVIDIA FLUX.3 para cobra_coral e surucucu (frames enrolado e bote), integradas em `art.gd`.
- **Clima**: Corrigido índice float em `rain_window()` (`weather.gd:39`) — agora usa `int(day / DAYS_PER_SEASON)`.
- **Desempenho**: `recipes` em `survival.gd` tornado `static`, evitando re-leitura de JSON a cada instância (`survival.gd:510`).
- **Cenário**: Corrigido canal verde inválido `8.80` → `0.88` nos marcadores de ponto de construção (`placement.gd:706-709`).
- **Fauna**: Removido comportamento de aggra inverso onde Resina de breu atraía felinos noturnos (`wildlife.gd:555-558`).

### Documentação
- Criado `docs/GAME_DESIGN.md` — documento de design do jogo (história, zonas, mecânicas, controles, execução).
- Criado `docs/ARCHITECTURE.md` — documentação técnica (módulos, fluxo de dados, multiplayer, salvamento, renderização, áudio, testes).
- Corrigidos links quebrados no `README.md` que apontavam para `docs/GAME_DESIGN.md` e `docs/ARCHITECTURE.md`.

### Relatórios Gerados
- `reports/RELATORIO_PRINCIPAL.md` — consolidação de todos os 8 agentes (arquiteto, programador, game_designer, diretor_arte, ux_ui, desempenho, multiplayer, auditor_qa) com 92 problemas únicos identificados.
- `reports/PLANO_DE_CORRECOES.md` — plano de correções com 11 fases, dependências, riscos e critérios de aceitação.
- `reports/VALIDACAO_FINAL.md` — resultados de testes, limitações, estado final do projeto.
- `reports/agents/*.md` — 8 relatórios individuais dos subagentes.

### Problemas Conhecidos Pendentes
- `placement.gd` ainda possui funções ausentes (`_add_floor_segment`, `obstacle`, `_make_glow_texture`, `_make_paddy_texture`) e referência a `LIGHT_MODE_UNSHARED` que impedem compilação completa em alguns ambientes.
- `receive_world` em `village.gd` substitui `farm.state` sem validação de estado recebido (risco de corrupção de estado do cliente).
- Sem travessia de NAT para multiplayer online (requer porta UDP 31842 aberta).
- `tests/run.sh` pode exceder 10 minutos e ser encerrado por timeout no CI.
- Auto-save síncrono a cada 14s no thread principal pode causar micro-travamentos.

---

## [1.0.31] - 2026-12-07 (Versão anterior)

Versão base antes das correções desta sessão. Consulte o histórico do Git para detalhes.

---

## [1.0.30] - Versões anteriores

Consulte as tags Git: `v0.0.5` … `v1.0.31`