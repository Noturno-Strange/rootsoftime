# Revisão visual e desempenho — versão 1.0.28

## Síntese da revisão anterior (v1.0.26)
O crítico avaliou as seis capturas e o vídeo final de 60 segundos em 1920 × 1080 a 60 quadros por segundo. Na sequência do cais, inspecionou amostras a cada terço de segundo e um recorte em 21,2 s.

A travessia do tablado para a água mostra submersão parcial, ondulação e oclusão pela canoa. A cabeça continua visível junto ao pilar. Na várzea, o enquadramento mostra o arroz e o curso d’água. Clareira, interior, aldeia e foz conservaram silhuetas e profundidade legíveis.

## Auditoria visual e pipeline multiagente (v1.0.28)
A verificação gráfica independente em 1280 × 720 (30 fps nominais via `gamescope --backend headless` com GPU `AMD Radeon RX 6600`, FFmpeg e OpenCV) extraiu 295 quadros, condensados em 208 quadros-chave únicos e 81 capturas selecionadas cobrindo UI/UX, Zonas 1–3, os 9 grupos de fauna, as 4 fases da vida e ciclo dia/chuva/crepúsculo/noite/nado. Os relatórios de Crítico de UI/Cenários, Crítico de Mecânicas/Pesquisa, Crítico de Linguagem/Tradução e Consolidador fundamentaram as correções integradas nesta versão:

- Folha `assets/amazon_fixes.png` (9 elementos pintados à mão no atlas: `coconut_palm` sem corte nas frondes, `sea_salt_rock`, `especiarias_colhidas`, `weaver`, `gardener`, `cow`, `bull_pasture`, `hen` e `pasture_fence`) e retratos alinhados de `Caçador Arari` e `Artesão Rudá` em `assets/npc_portraits.png`.
- Reposicionamento em terreno seco de `foz_pier` (`FOZ_PIER_BOUNDS` e `FOZ_PIER_DECK`), `costa_sal`, `salt_drying_beds`, `jacare_2`, `cupinzeiro_1` e touceiras aquáticas (`vitoria_*` dentro d’água); canoa afastada do cais da Clareira e curral na Várzea oeste da trilha principal.
- Relevo sazonal Cheia/Vazante reforçado em `systems/terrain_blend.gdshader`, nuvens de chuva ampliadas em `systems/weather.gd` (240 partículas), iluminação noturna/fogueiras sem atenuação de sombra (`LIGHT_MODE_UNSHADED`) e luz da lanterna da casa restaurada em `systems/placement.gd` e `systems/village.gd`.
- Padronização visual de painéis HUD/Livro/Mochila/Estação/Cooperativo e quebra dinâmica em `ui/journal.gd`.

## Testes gráficos e benchmark executados (v1.0.28)
- `godot --path . --script tests/visual.gd -- --test`: concluído com saída 0 (`Percurso gráfico amazônico: OK`).
- `godot --path . --script tests/percurso.gd -- --test --fotos`: concluído com saída 0.
- `godot --disable-vsync --path . --script tests/percurso.gd -- --test` (1920 × 1080, `gl_compatibility`, `vsync = 0`): `84350` amostras em `60,00` s, média `0,711 ms`, `p99 = 2,865 ms`, `máx = 15,502 ms`, `1405,8 FPS`, `quadros_acima_25_ms = 0`, `aprovado = true` (`desempenho.json`).

## Limitações registradas
- O executável `tesseract` não estava disponível localmente para OCR automático; a validação ortográfica dos textos da UI e do compêndio foi feita por extração estruturada (`player_visible_texts.md`) + `aspell -l pt_BR` com glossário de 162 termos (0 palavras sinalizadas), complementada por inspeção visual direta das folhas de captura.
- Mantidos integralmente os parâmetros `LIFE_SCALES` (`[70.0, 82.0, 92.0, 88.0]`), o fluxo físico de bancadas/`[B]`, os 20 pratos tradicionais brasileiros + `Javali`, `farinha_dagua` em `forno_lenha`, `"fish_pen"` e `"Curral"` conforme `docs/GAME_DESIGN.md`, `docs/ART_DIRECTION.md` e `tests/rules.gd`.
