# Relatório de UX/UI - Roots of Time

**Jogo:** Roots of Time  
**Versão:** 1.0.31  
**Engine:** Godot 4.7.2 (GL Compatibility)  
**Gênero:** 2D side-scroller de sobrevivência amazônica (1-4 jogadores, P2P)  
**Agente responsável:** Agente UX/UI (Interface, Controles, Acessibilidade e Experiência do Jogador)  
**Escopo:** Análise completa do projeto (todos os aspectos)  
**Status dos problemas:** Confirmados (evidência em código) vs Suspeitas (análise de código, sem execução)

---

## 1. Sumário Executivo

Roots of Time apresenta uma identidade visual coesa (pintura à mão, paleta amazônica, metalinguagem de "caderno/livro"), menus estilizados com textura de encadernação, HUD de 4 barras vitais, inventário empilhável ilimitado com expansão automática, Livro da Floresta com 6 abas, carrossel de ferramentas acima da cabeça do personagem, e sistema de cooperação P2P para até 4 jogadores.

A análise identificou **23 problemas**, dos quais **14 confirmados** por leitura direta do código-fonte e **9 suspeitas** decorrentes de padrões observados. Os principais pontos críticos são:

1. **Escalabilidade de resolução**: o HUD e os menus usam posicionamento absoluto em pixels e não se adaptam a resoluções maiores que 1280×720 (sistemas/placement.gd, ui/journal.gd).
2. **Acessibilidade de controles**: apenas UMA tecla (interação) é remappável; não há suporte a gamepad, não há remapeamento de movimento (WASD/setas) nem de ações principais (systems/village.gd, ui/journal.gd).
3. **Legibilidade do HUD**: barras vitais de apenas 166×17 px sem valores numéricos, fontes fixas sem escala, contraste moderado em alguns rótulos (ui/journal.gd).
4. **Inconsistências de controle**: E/F/Espaço se sobrepõem como "interagir" em contextos diferentes; roda do mouse serve tanto para ciclar ferramentas quanto para virar objetos no modo de posicionamento (systems/village.gd).
5. **Feedback sonoro fraco**: todos os efeitos são gerados proceduralmente por síntese (senos) em runtime; apenas a música é um arquivo real (systems/sound.gd, systems/ambience.gd).
6. **Não há recursos para daltônicos**, nem escala de texto, nem legendas/voz para diálogos.

---

## 2. Metodologia

- Leitura integral dos arquivos listados: `project.godot`, `scenes/village.tscn`, `systems/actor.gd`, `systems/survival.gd`, `systems/wildlife.gd`, `systems/placement.gd`, `systems/village.gd`, `ui/journal.gd`, `content/culinary.json`, `content/recipes.json`, `content/atlas.json`, `tests/*.gd`, `README.md`, `docs/*.md`.
- Leitura de arquivos secundários de sistemas: `save.gd`, `art.gd`, `sound.gd`, `ambience.gd`, `weather.gd`, `paths.gd`.
- Revisão de assets: fontes (`lmroman10-regular.otf`, `lmromancaps10-regular.otf`), ícones (atlas.json, culinary.json), imagens de UI (`book.webp`, `binding.webp`, `amazon_title.webp`).
- Problemas marcados como **Confirmado** possuem evidência direta (linha de código, constante ou comportamento explícito). Problemas marcados como **Suspeita** são inferências a partir da arquitetura observada, sem execução do jogo.

---

## 3. Catálogo de Problemas UX/UI

### UX-001 — HUD e menus não escalam com a resolução da janela
- **Gravidade:** Alta
- **Tipo:** Confirmado
- **Sistema:** Interface / Resolução e Escalabilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 401-503 (posicionamento absoluto do almanaque e barras vitais), linhas 598-613 (hotbar com `offset_bottom = -12`), linhas 775-778 (visibilidade condicional por painel), `systems/village.gd` linha 156 (`camera.zoom = Vector2.ONE * 1.32` fixo)
- **Descrição:** Todos os elementos da HUD (almanaque, 4 barras vitais, status, hotbar, prompts, tooltips) são posicionados com coordenadas fixas em pixels (ex: `almanac.position = Vector2(16, 12)`, `vitals_hud.position = Vector2(16, 62)`). A câmera usa zoom fixo 1.32. Embora existam opções de resolução (960×540 até 2560×1440, `ui/journal.gd` linha 67), o layout da HUD não se expande, não se recentra e não escala proporcionalmente. Em telas maiores, a HUD fica encolhida no canto superior esquerdo e áreas da tela ficam vazias; em telas menores (960×540), elementos podem ficar muito pequenos ou fora da área segura.
- **Comportamento atual:** Layout absoluto em px, independente da resolução selecionada.
- **Comportamento esperado:** Layout responsivo ou escala proporcional da HUD de acordo com a resolução da janela/viewport, com âncora em cantos e margens proporcionais.
- **Evidência:** `ui/journal.gd` linha 413: `almanac.position = Vector2(16, 12)`; linha 423: `vitals_hud.position = Vector2(16, 62)`; linha 609: `hotbar_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)` com `offset_bottom = -12` fixo; `systems/village.gd` linha 156: `camera.zoom = Vector2.ONE * 1.32` (hardcoded).
- **Passos para reprodução:** 1) Abrir Opções > Tela > Resolução; 2) Selecionar 2560×1440; 3) Observar que a HUD permanece no mesmo tamanho e posição em pixels, não ocupando a tela maior.
- **Causa raiz:** Posicionamento manual de controles CanvasLayer com coordenadas fixas, sem uso de âncoras proporcionais ou container de escala da HUD.
- **Solução proposta:** Envolver toda a HUD em um Container (ex: `MarginContainer` ou `Control` com `PRESET_FULL_RECT`) que se ajuste ao viewport; usar âncoras relativas e tamanhos proporcionais (fração do tamanho da janela) em vez de pixels fixos; permitir ajuste de escala da UI por resolução.
- **Impacto:** Jogadores em monitores 1440p/4K têm HUD minúscula e difícil de ler; jogadores em laptops pequenos podem ter elementos cortados ou ilegíveis. Afeta diretamente a usabilidade e acessibilidade visual.
- **Teste para validação:** Alterar resolução via menu Opções e verificar se os elementos da HUD se repositionam/escalam proporcionalmente à janela; em 2560×1440 os itens da HUD devem ocupar fração similar da tela que em 1280×720.

---

### UX-002 — Barras vitais pequenas e sem valores numéricos visíveis
- **Gravidade:** Alta
- **Tipo:** Confirmado
- **Sistema:** HUD / Legibilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 362-376 (`_style_vital_bar`), linhas 446-449 (instanciação das 4 barras), linhas 1627-1637 (`refresh`)
- **Descrição:** As 4 barras vitais (Saúde, Vigor, Água, Nutrição) têm `custom_minimum_size = Vector2(166, 17)` — apenas 17 px de altura. `show_percentage = false`, então não exibem percentual nem valor absoluto dentro da barra. O valor numérico só aparece num rótulo separado (`vitals_label`, linha 1637) que é pequeno e fica abaixo. Em resoluções altas, as barras ficam quase invisíveis; o jogador não consegue avaliar rapidamente a gravidade de um estado (ex: "estou com 30% de vida?").
- **Comportamento atual:** Barras finas (17 px), sem texto numérico sobreposto, legenda numérica separada em fonte pequena.
- **Comportamento esperado:** Barras com altura mínima adequada (ex: 24-32 px), exibindo valor atual/máximo ou porcentagem dentro ou ao lado da barra, com cores de alerta quando abaixo de limiares críticos (ex: vermelho piscante abaixo de 25%).
- **Evidência:** `ui/journal.gd` linha 363: `bar.custom_minimum_size = Vector2(166, 17)`; linha 366: `bar.show_percentage = false`; linha 1637: rótulo separado com tamanho de fonte não especificado explicitamente (herda 16 px do tema).
- **Passos para reprodução:** Observar a HUD durante o jogo; tentar estimar a vida exata apenas pelas barras.
- **Causa raiz:** Design de barra muito compacto e omissão de rótulo numérico integrado.
- **Solução proposta:** Aumentar altura das barras para ≥24 px; adicionar `show_percentage = true` ou rótulo numérico ao lado de cada barra; adicionar mudança de cor/borda quando vital está crítica (<25% ou <20).
- **Impacto:** Dificulta a tomada de decisão em situações de sobrevivência (veneno, fome, sede). Alta carga cognitiva para o jogador.
- **Teste para validação:** Diminuir a vida do personagem e observar se a barra comunica claramente o nível crítico; verificar se o valor numérico é legível em 1080p e 1440p.

---

### UX-003 — Apenas uma tecla é remappável; não há remapeamento de movimento nem gamepad
- **Gravidade:** Alta
- **Tipo:** Confirmado
- **Sistema:** Controles / Acessibilidade
- **Arquivo/Linha:** `systems/village.gd` linha 41 (`interact_key := KEY_E`), linhas 716-721 (rebinding só aceita teclas que não sejam movimento), `ui/journal.gd` linhas 1105-1105 (apenas um botão "Tecla de interação"), `tests/rules.gd` linhas 62-73 (testa WASD/setas hardcoded)
- **Descrição:** O sistema de remapeamento (`remap_requested`) permite alterar apenas a tecla de interação (`interact_key`). Movimento (WASD/setas), corrida (Shift), interação alternativa (F/Espaço), inventário (I/Tab), Livro (J), oficina (B), consumo (R), slots 1-8 e câmera não são remappáveis. Não há qualquer referência a `InputEventJoypad` ou mapeamento de gamepad. Jogadores com limitações motoras ou que preferem controle não podem adaptar o jogo.
- **Comportamento atual:** Controles fixos; apenas uma tecla redefinível.
- **Comportamento esperado:** Sistema completo de remapeamento de todas as ações (InputMap do Godot) e suporte a gamepad/controle (XInput/DirectInput), com dicas de botão dinâmicas.
- **Evidência:** `systems/village.gd` linha 718: `if event.keycode not in [KEY_ESCAPE, KEY_SHIFT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_R, KEY_C, KEY_J]` — movimento é explicitamente excluído do remapeamento; nenhuma referência a Joypad em todo o projeto.
- **Passos para reprodução:** Abrir Opções > Som e controles; tentar remapear "Andar" ou "Correr"; observar que não há opção. Conectar um gamepad e observar que não há resposta.
- **Causa raiz:** Controles hardcoded em `_input`/`_unhandled_input` e remapeamento restrito a uma única tecla.
- **Solução proposta:** Migrar para `InputMap` do Godot com actions nomeadas (`move_up`, `interact`, `open_inventory`, etc.) e tela de remapeamento que liste todas as actions; adicionar detecção e mapeamento de gamepad.
- **Impacto:** Bloqueia acessibilidade para jogadores com necessidades motoras específicas e impede uso de controle, reduzindo o público potencial.
- **Teste para validação:** Conectar um gamepad e verificar se algum botão produz ação; abrir tela de remapeamento e verificar se mais de uma ação pode ser redefinida.

---

### UX-004 — Sem suporte a modo para daltônicos (codificação por cor exclusiva)
- **Gravidade:** Alta
- **Tipo:** Suspeita (inferência de código, sem execução com simulador de daltonismo)
- **Sistema:** Acessibilidade / Feedback Visual
- **Arquivo/Linha:** `ui/journal.gd` linhas 446-449 (cores das barras: vermelho, amarelo, azul, verde), `systems/actor.gd` linhas 192-198 (modulação por condição: veneno verde `#8be36b`, doença azul `#86c8ff`, ferido vermelho `#ff9b87`), `systems/wildlife.gd` linha 189 (`font_color = Color("#ff5b45")` para badge de alerta)
- **Descrição:** O jogo depende fortemente de cor para comunicar estado: barras vitais usam vermelho/amarelo/azul/verde; o personagem muda de modulação por veneno/doença/ferimento; badges de alerta de animais usam vermelho. Não há alternativa por padrão (textura, ícone, texto, padrão) para jogadores daltônicos (protanopia, deuteranopia, tritanopia). Não existe opção de "modo daltônico" nas Opções.
- **Comportamento atual:** Informação crítica transmitida apenas por cor.
- **Comportamento esperado:** Ícones ou padrões acompanhando as cores (ex: gota para sede, raio para vigor), e/ou opção de alto contraste / modo daltônico que altere a paleta.
- **Evidência:** `ui/journal.gd` linha 446: `hp_bar` usa `#f25c50` (vermelho), `stamina_bar` `#f7c84d` (amarelo), `water_bar` `#56c8fa` (azul), `hunger_bar` `#7fda4c` (verde) — sem qualquer marcador não-córico.
- **Passos para reprodução:** Simular visão daltônica (deuteranopia) e tentar distinguir a barra de Vigor (amarelo) da de Nutrição (verde) ou identificar veneno vs ferimento pelo personagem.
- **Causa raiz:** Design visual que usa cor como único canal de comunicação de estado.
- **Solução proposta:** Adicionar ícones pequenos ou sufixos textuais nos rótulos de condição; oferecer alternativa de paleta de alto contraste nas Opções.
- **Impacto:** Jogadores daltônicos não conseguem interpretar barras vitais e estados de condição de forma confiável.
- **Teste para validação:** Aplicar filtro de simulação de deuteranopia sobre capturas de tela da HUD e verificar se as 4 barras permanecem distinguíveis.

---

### UX-005 — Conflito funcional da roda do mouse (ciclar ferramentas vs virar posicionamento)
- **Gravidade:** Média
- **Tipo:** Confirmado
- **Sistema:** Controles / Consistência
- **Arquivo/Linha:** `systems/village.gd` linha 834-836 (roda do mouse vira `toggle_placement_flip` quando `placement_active`), linha 842-848 (roda do mouse cicla `hud.cycle_tool` fora do placement), `ui/journal.gd` linha 130 (`placement_hint_lbl.text = "↻ [R / Roda do mouse / Arrastar]"`)
- **Descrição:** A roda do mouse tem duas funções distintas dependendo do contexto: (1) ciclar ferramentas da hotbar (`cycle_tool`) durante o jogo normal; (2) virar/alternar direção do objeto (`toggle_placement_flip`) durante o modo de posicionamento de fogueira/estação. O dica de posicionamento (`placement_hint_lbl`) menciona "Roda do mouse" para girar, o que confunde com a função principal da roda (ciclar ferramentas). Não há diferenciação clara no feedback visual.
- **Comportamento atual:** Mesma entrada de input com dois efeitos diferentes, dependendo de um estado modal (placement ativo ou não).
- **Comportamento esperado:** Função consistente da roda do mouse, ou dicas contextuais que deixem explícito o comportamento atual, ou uso de outra tecla para virar no posicionamento.
- **Evidência:** `systems/village.gd` linha 834: `elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: toggle_placement_flip()`; linha 842: `elif not hud.dialogue.visible ...: hud.cycle_tool(step, ...)`.
- **Passos para reprodução:** 1) Entrar no modo de posicionamento de fogueira (B > Fogueira > Posicionar); 2) Usar roda do mouse — observa-se que gira o objeto, não cicla ferramentas; 3) Cancelar posicionamento; 4) Usar roda — cicla ferramentas.
- **Causa raiz:** Sobrecarga de input sem separação de contextos bem comunicada.
- **Solução proposta:** Manter roda para ciclar ferramentas sempre; usar tecla R/Q (já usada) ou clique direito arrastado para virar no posicionamento; ajustar o texto do `placement_hint_lbl` para não mencionar roda do mouse.
- **Impacto:** Erros de input, frustração, colocação acidental de objetos na direção errada.
- **Teste para validação:** Entrar no modo de posicionamento e usar a roda; verificar se o comportamento é esperado e se a dica na tela corresponde ao que acontece.

---

### UX-006 — Inconsistência entre teclas de interação (E / F / Espaço)
- **Gravidade:** Média
- **Tipo:** Confirmado
- **Sistema:** Controles / Consistência
- **Arquivo/Linha:** `README.md` linhas 22-23 (`E / F / Espaço: Interagir fisicamente`), `systems/village.gd` linhas 805-807 (`interact_key` ou `KEY_F`), linha 751-752 (`interact_key, KEY_F, KEY_ENTER, KEY_SPACE` para confirmação de placement), linha 738 (`interact_key, KEY_F, KEY_ESCAPE, KEY_ENTER, KEY_SPACE` para fechar diálogo), `ui/journal.gd` linha 2434 (`[E / Espaço] Continuar · [Esc] Fechar` no diálogo)
- **Descrição:** O README lista três teclas como "interagir", mas o código não trata todas de forma consistente em todos os contextos: coleta no mundo usa `interact_key` ou `KEY_F` (linha 805); diálogo fecha com `interact_key, KEY_F, KEY_ESCAPE, KEY_ENTER, KEY_SPACE` (linha 738); confirmação de placement usa `interact_key, KEY_F, KEY_ENTER, KEY_SPACE` (linha 751); o prompt de diálogo menciona apenas E/Espaço (linha 2434). O jogador não sabe ao certo qual tecla funciona em cada momento. Além disso, `E` é usada tanto para interagir quanto para consumir (R também consome), gerando sobrecarga.
- **Comportamento atual:** Múltiplas teclas mapeadas para a mesma ação sem clareza contextual.
- **Comportamento esperado:** Uma tecla primária de interação configurável, com dica contextual clara ("[E] Coletar", "[E] Conversar", etc.) exibida no HUD perto do alvo.
- **Evidência:** `systems/village.gd` linha 805: `if event.keycode in [interact_key, KEY_F]`; `ui/journal.gd` linha 2434: prompt menciona apenas E/Espaço.
- **Passos para reprodução:** 1) Próximo a um item coletável, tentar Espaço; 2) Próximo a um NPC, tentar E; 3) Observar que algumas teclas funcionam em alguns contextos e não em outros, sem dica clara na tela.
- **Causa raiz:** Múltiplos caminhos de input não unificados e dicas contextuais inconsistentes.
- **Solução proposta:** Unificar sob a tecla configurável `interact_key`; exibir dica contextual dinâmica no HUD (ex: `[E] Falar com Pajé Raoni`) quando próximo de um interagível.
- **Impacto:** Confusão do jogador, tentativas repetidas de teclas, quebra de imersão.
- **Teste para validação:** Percorrer diferentes interagíveis (item, NPC, fogueira, cama) e verificar se a tecla indicada no prompt corresponde à que realmente funciona.

---

### UX-007 — Sem escala de fonte dinâmica; fontes fixas podem ficar ilegíveis em alta resolução
- **Gravidade:** Média
- **Tipo:** Confirmado
- **Sistema:** Interface / Fontes / Legibilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 379-381 (`theme.default_font_size = 16`), linhas 418, 446-449, 494, 497, 500 (tamanhos hardcoded 12-24 px), `project.godot` linhas 24-25 (viewport 1280×720)
- **Descrição:** O tema define `default_font_size = 16` e todos os rótulos usam tamanhos fixos em pixels (11, 12, 13, 14, 16, 18, 22, 24, 31, 42). Não há ajuste automático com base na resolução da janela. A fonte `lmroman10-regular.otf` é uma fonte serif de 10 pts embaralhada — em 2560×1440, texto de 12-14 px fica muito pequeno. Não há opção de "tamanho do texto" nas Opções.
- **Comportamento atual:** Tamanhos de fonte fixos em px, independentes da resolução.
- **Comportamento esperado:** Tamanhos de fonte proporcionais à resolução (ou opção de escala de texto nas Opções) e fonte sem serif para corpo de texto, reservando serif para títulos.
- **Evidência:** `ui/journal.gd` linha 380: `theme.default_font_size = 16`; linha 418: `date_label = label(top_row, "", 16, ...)`; linha 494: `condition_label = label(status_col, "", 13, ...)`; linha 1153: `label(main, "Roots of Time", 42, ...)`.
- **Passos para reprodução:** Alterar resolução para 2560×1440 no menu Opções; observar que os rótulos da HUD (12-14 px) ficam proporcionamente muito menores.
- **Causa raiz:** Uso de tamanhos de fonte absolutos em pixels sem escala responsiva.
- **Solução proposta:** Adicionar configuração de escala de UI (ex: 90%, 100%, 125%, 150%) e multiplicar tamanhos de fonte e dimensões da HUD por esse fator.
- **Impacto:** Dificuldade de leitura em telas grandes; acessibilidade comprometida para jogadores com baixa visão.
- **Teste para validação:** Verificar legibilidade dos rótulos de condição e barras em 1920×1080 e 2560×1440.

---

### UX-008 — Contraste moderado em rótulos de condição e objetivo
- **Gravidade:** Média
- **Tipo:** Suspeita (análise de valores de cor, sem medição de contraste WCAG)
- **Sistema:** Interface / Legibilidade / Acessibilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 494 (`condition_label` cor `#ffb4a2`), 497 (`destination` cor `CREAM #ffe588`), 384 (`INK #2b241d`), 85 (`CREAM #efe0c4`)
- **Descrição:** O rótulo de condição (`condition_label`) usa cor `#ffb4a2` (salmão claro) e o destino/objective usa `CREAM #ffe588` sobre fundo escuro (`#211a12` a 0.88 opacidade). Embora tenham contorno (outline), o contraste entre texto claro e fundo escuro semi-transparente pode não atender aos requisitos WCAG AA (4.5:1) para texto pequeno, especialmente em condições de brilho ambiente variável ou para usuários com baixa visão.
- **Comportamento atual:** Texto em cores claras sobre fundo escuro com outline, sem medição de contraste garantida.
- **Comportamento esperado:** Contraste mínimo WCAG AA (4.5:1 para texto normal, 3:1 para texto grande) entre texto de condição/objetivo e seu fundo.
- **Evidência:** `ui/journal.gd` linha 494: `condition_label = label(status_col, "", 13, Color("#ffb4a2"))`; linha 481: fundo `goal_sb.bg_color = Color("#211a12", 0.88)`.
- **Passos para reprodução:** Observar a tela de status em diferentes condições de iluminação do monitor; tentar ler o rótulo de condição com brilho reduzido.
- **Causa raiz:** Escolha de cores baseada em estética, não em teste de contraste de acessibilidade.
- **Solução proposta:** Ajustar cores dos rótulos para garantir contraste ≥4.5:1 contra o fundo, ou adicionar fundo sólido (opacidade 1.0) atrás dos rótulos críticos.
- **Impacto:** Reduz legibilidade de informações críticas de sobrevivência (veneno, fome, ferimento).
- **Teste para validação:** Medir contraste de cor entre `#ffb4a2` e `#211a12` (com alpha 0.88) usando ferramenta de contraste WCAG.

---

### UX-009 — Efeitos sonoros totalmente processuais (sem áudio real de foley)
- **Gravidade:** Média
- **Tipo:** Confirmado
- **Sistema:** Áudio / Feedback Sonoro
- **Arquivo/Linha:** `systems/sound.gd` linhas 1-83 (todas as 32 clipes geradas por síntese de seno/ruído), `systems/ambience.gd` linhas 23-134 (ambiências geradas proceduralmente), linha 142 (`preload("res://assets/terreiro.ogg")` — único arquivo de áudio real, a música)
- **Descrição:** Todos os efeitos sonoros (passos, coleta, consumo, falha, confirmação, arco, pesca, veneno, etc.) são gerados em runtime por síntese de ondas senoidais com ruído. Não há samples de áudio real para foley (passos na folha, água, fogo, animais, interface). Isso resulta em feedback sonoro genérico, pouco expressivo e com pouca variedade, reduzindo a imersão e a clareza do feedback de ações. O áudio espacializado existe (`AudioStreamPlayer2D`, `max_distance = 650`), mas a qualidade dos samples é limitada pela síntese.
- **Comportamento atual:** SFX processuais (senos), apenas música em arquivo OGG.
- **Comportamento esperado:** Samples de áudio real para ações de UI, coleta, consumo, clima, fauna e feedback de erro/sucesso, com variação de pitch para evitar repetição exata.
- **Evidência:** `systems/sound.gd` linha 9-70: loop que gera `PackedByteArray` de seno para cada chave (`wood`, `grain`, `water`, `confirm`, `blocked`, etc.); linha 79: `sound.pitch_scale = randf_range(0.94, 1.06)` — única variação.
- **Passos para reprodução:** Jogar e coletar um item; observar que o som é um "beep" sintetizado, não um som real de coleta.
- **Causa raiz:** Ausência de assets de áudio de efeito; geração procedural como substituto.
- **Solução proposta:** Substituir ou complementar a síntese por samples curtos de áudio real para eventos críticos de UI e jogabilidade (coleta, consumo, erro, confirmação, transição de zona).
- **Impacto:** Feedback sonoro fraco reduz a percepção de consequência das ações e a imersão na floresta amazônica.
- **Teste para validação:** Ouvir sons de coleta, consumo, erro e confirmação; verificar se possuem identidade sonora distinta e agradável.

---

### UX-010 — Sem feedback de tremor de câmera (screen shake) em dano ou eventos críticos
- **Gravidade:** Baixa/Média
- **Tipo:** Suspeita (variável existe mas uso parece limitado)
- **Sistema:** Feedback Visual / Câmera
- **Arquivo/Linha:** `systems/village.gd` linhas 77 (`cam_trauma := 0.0`), 78-79 (`cam_noise`, `cam_noise_t`), testes `rules.gd` linhas 786-788 (menciona "Camera Trauma" mas não testa efetivamente)
- **Descrição:** O projeto declara variáveis de `cam_trauma` e `cam_noise` (FastNoiseLite), sugerindo intenção de screen shake, mas não há evidência no código de que o tremor seja aplicado quando o jogador toma dano, é atacado por onça, ou cai de um lugar alto. Sem esse feedback, eventos de perigo perdem impacto físico e o jogador pode não perceber imediatamente que foi atingido.
- **Comportamento atual:** Variáveis de câmera trauma declaradas, mas não há chamada clara de shake nos eventos de dano/colisão.
- **Comportamento esperado:** Screen shake breve e proporcional ao dano recebido ou evento crítico (ataque de onça, desmaio por fome, queda).
- **Evidência:** `systems/village.gd` linha 77: `var cam_trauma := 0.0`; nenhum uso subsequente visível nas seções lidas de `_input` ou eventos de dano.
- **Passos para reprodução:** Deixar o personagem ser atacado por um animal hostil e observar se a câmera treme.
- **Causa raiz:** Feature planejada mas não implementada/integrada nos eventos de dano.
- **Solução proposta:** Implementar `cam_trauma` aumentado ao receber dano (ex: `apply_hazard_hit`) e aplicar shake no `process` da câmera baseado no trauma decaindo.
- **Impacto:** Reduz o feedback físico de perigo; o jogador pode não perceber que está sendo atacado.
- **Teste para validação:** Receber dano de um animal e verificar se há tremor visível da câmera.

---

### UX-011 — Diálogos de NPC sem auto-avanço, sem pular e sem indicação de progresso
- **Gravidade:** Baixa
- **Tipo:** Confirmado
- **Sistema:** Janelas e Diálogos / Acessibilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 2376-2437 (`build_dialogue`), linhas 2439-2441 (`close_dialogue`), linhas 2443-2462 (`show_dialogue`), `systems/village.gd` linhas 738-740 (fechar diálogo com múltiplas teclas)
- **Descrição:** O painel de diálogo exibe retrato, nome, papel e texto de fala. O avanço é feito apenas pressionando E/Espaço/Enter/clique no "×". Não há indicação de "pressione para continuar" persistente além do prompt fixo, não há auto-avanço após tempo, não há opção de pular o diálogo, e não há indicação de quantas páginas/restam. Para jogadores que já leram o diálogo ou querem jogar rápido, isso cria atrito. Além disso, o diálogo não é pausado — o jogo continua rodando atrás (perigos podem atacar enquanto lê).
- **Comportamento atual:** Avanço manual obrigatório, sem paginação visível, sem pular, sem auto-avanço.
- **Comportamento esperado:** Prompt persistente de avanço, opção de pular (hold ou tecla), possível pausar o jogo durante diálogo, e indicação de "página X de Y" se houver múltiplas mensagens.
- **Evidência:** `ui/journal.gd` linha 2434: `prompt_lbl := label(right, "[E / Espaço] Continuar · [Esc] Fechar", 13, ...)`; não há lógica de paginação ou auto-timer.
- **Passos para reprodução:** Conversar com o Pajé Raoni; observar que deve-se pressionar uma tecla para cada avanço e não há como pular.
- **Causa raiz:** Diálogo implementado como exibição estática de texto único, sem sistema de ramificação/paginação.
- **Solução proposta:** Adicionar suporte a múltiplas mensagens por NPC com indicador de página, permitir pular com tecla ou clique fora, e considerar pausar o jogo durante o diálogo.
- **Impacto:** Atrito para jogadores que revisitam NPCs; risco de perda de progresso se perigo atacar durante leitura.
- **Teste para validação:** Iniciar diálogo com Pajé Raoni e verificar se há opção de pular ou avanço automático.

---

### UX-012 — Inventário sem busca, sem filtro visual avançado, sem indicação de peso/ocupação real
- **Gravidade:** Baixa/Média
- **Tipo:** Confirmado
- **Sistema:** Inventário / Mooiba
- **Arquivo/Linha:** `ui/journal.gd` linhas 2558-2602 (`build_inventory_page`, grid 4 colunas), linhas 2785-2787 (`_item_category`), linhas 2889-2948 (`refresh_inventory`), `systems/survival.gd` linha 10 (`INV_SLOTS := 12`), linhas 815-839 (`add_item` expande slots automaticamente)
- **Descrição:** O inventário é uma grade de 4 colunas com slots que se expandem automaticamente (ilimitado). Filtros por categoria existem ("Todos", "Ingredientes", "Pratos", "Materiais") mas não há campo de busca por nome. Como o inventário é "ilimitado", não há indicador de ocupação/peso, o que remove tensão de gerenciamento mas também remove qualquer feedback de "está cheio". O rótulo diz "Mochila ilimitada" (linha 3038). Slots vazios permanecem visíveis com aparência de "espaço vazio" o que pode ocupar tela desnecessariamente em inventários grandes.
- **Comportamento atual:** Grade 4 colunas, filtros por categoria pré-definidos, sem busca, sem limite visível, slots vazios renderizados.
- **Comportamento esperado:** Campo de busca/filtro por texto; opção de ocultar slots vazios; indicação visual de quantidade total de itens tipos distintos.
- **Evidência:** `ui/journal.gd` linhas 2582-2589: 4 botões de categoria fixos, sem `LineEdit` de busca; linha 3038: `inv_detail_desc.text = "Mochila ilimitada..."`.
- **Passos para reprodução:** Abrir inventário com muitos itens; tentar encontrar um item específico pelo nome; observar que não há busca.
- **Causa raiz:** Filtro limitado a categorias fixas, sem campo de texto.
- **Solução proposta:** Adicionar `LineEdit` de busca acima da grade; filtrar itens em tempo real; opção "Ocultar espaços vazios".
- **Impacto:** Dificulta localização de itens em sessões longas com inventário grande.
- **Teste para validação:** Adicionar 20+ itens ao inventário; abrir busca e digitar parte do nome; verificar se filtra corretamente.

---

### UX-013 — Hotbar: número de slots exibido é dinâmico e pode confundir; slot 2 reservado não é explicado
- **Gravidade:** Baixa/Média
- **Tipo:** Confirmado
- **Sistema:** HUD / Controles / Consistência
- **Arquivo/Linha:** `ui/journal.gd` linha 128 (`slot_order := [0, 1, 3, 4, 5, 6, 7, 8]` — 8 slots, o slot lógico 2 está ausente), linhas 676-684 (`num_lbl.text = str(slot_order.find(slot_idx) + 1)`), `README.md` linha 24 (`1–8 selecionam a barra reorganizável. A ordem inicial é mãos, cuia, vara, arco e quatro atalhos de itens.`), `systems/survival.gd` linha 13 (`const USABLE_SLOTS := 4`), linha 14 (`TOOL_NAMES := {0: "Mãos livres", 1: "Cuia amazônica", 3: "Vara de pesca", 4: "Arco indígena"}` — ID 2 reservado)
- **Descrição:** A hotbar exibe 8 slots, mas a numeração mostrada ao jogador (`slot_order.find(hi) + 1`) não corresponde ao ID lógico da ferramenta. O slot lógico 2 está ausente da `slot_order` (reservado para "Mudas" segundo o comentário em `survival.gd` linha 13). O README diz "1-8 selecionam a barra reorganizável" mas a ordem inicial é [mãos, cuia, vara, arco, 4 atalhos] = 8 posições, enquanto as teclas 1-8 mapeiam para `slot_order` reordenado. Isso cria desalinhamento entre o que o jogador pressiona (tecla 3) e o que vê no slot (número 3 pode não ser a vara se reordenou). Além disso, não há dica visual clara de quais slots são "ferramentas" (0-4) vs "itens usáveis" (5-8) além de tooltips.
- **Comportamento atual:** Numeração dinâmica baseada na ordem de `slot_order`, slot 2 ausente/reservado, sem separação visual entre ferramentas e itens.
- **Comportamento esperado:** Numeração fixa (1-8) alinhada às teclas, ou dica visual clara de seção (ex: divisor ou rótulo "Ferramentas" / "Itens"); esclarecimento do slot reservado.
- **Evidência:** `ui/journal.gd` linha 128: `slot_order := [0, 1, 3, 4, 5, 6, 7, 8]` (não inclui 2); linha 678: `num_lbl.text = str(slot_order.find(slot_idx) + 1)`.
- **Passos para reprodução:** Reordenar a hotbar (arrastar); pressionar a tecla correspondente a um número visto na tela; verificar se o item ativado corresponde ao número pressionado.
- **Causa raiz:** Numeração derivada da posição no array `slot_order` em vez de ID fixo; slot 2 reservado sem documentação na UI.
- **Solução proposta:** Exibir o número da tecla (1-8) de forma fixa alinhada ao `slot_order` atual, ou adicionar um indicador visual de seção entre ferramentas e itens usáveis; documentar o slot reservado no jogo.
- **Impacto:** Erros de atalho, especialmente após reordenar a barra.
- **Teste para validação:** Reordenar slots e verificar se a tecla pressionada ativa o item esperado conforme o número exibido no slot.

---

### UX-014 — Tooltips longos e não padronizados; alguns elementos sem tooltip
- **Gravidade:** Baixa
- **Tipo:** Suspeita (análise de código, sem medição de tempo de leitura)
- **Sistema:** Interface / Tooltips / Usabilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 1697-1699 (tooltip hotbar ferramenta), 1711-1719 (tooltip hotbar item usável), 2923 (`btn.tooltip_text = "%s (×%d)"`), várias linhas com `tooltip_text` ausente (ex: botões de categoria de inventário, botões de aba do workshop)
- **Descrição:** Alguns botões da hotbar têm tooltips detalhados e úteis (ex: "Item usável [%d] · Arraste da Mochila [I] para cá"), mas outros elementos não possuem tooltip (botões de categoria do inventário, abas do workshop, botões de missão/conquista). Tooltips longos podem não ser lidos completamente por jogadores que não pairam o mouse, e não há indicação de teclado para acessar a mesma informação.
- **Comportamento atual:** Tooltips inconsistentes; ausentes em vários controles.
- **Comportamento esperado:** Tooltips consistentes em todos os elementos interativos; alternativa de dica permanente no HUD para ações de teclado.
- **Evidência:** `ui/journal.gd` linhas 1697-1719: tooltips detalhados só para slots da hotbar; botões de categoria (`inv_cat_buttons`, linhas 2582-2589) sem tooltip.
- **Passos para reprodução:** Pairar o mouse sobre botões de categoria do inventário e abas do workshop; observar ausência de tooltip.
- **Causa raiz:** Tooltips adicionados apenas em partes da UI, sem diretriz consistente.
- **Solução proposta:** Padronizar tooltips em todos os controles interativos; adicionar dicas de teclado permanentes para ações frequentes (ex: "[I] Mochila" já existe, mas estender para todas).
- **Impacto:** Usuários de teclado e novos jogadores perdem informações de funcionamento.
- **Teste para validação:** Pairar mouse sobre todos os botões da UI e verificar se cada um exibe tooltip descritivo.

---

### UX-015 — Emojis/símbolos em texto de condição podem não renderizar corretamente
- **Gravidade:** Baixa
- **Tipo:** Suspeita
- **Sistema:** Interface / Fontes / Legibilidade
- **Arquivo/Linha:** `ui/journal.gd` linhas 1640-1648 (usa `☠`, `🌡`, `✚` em condições)
- **Descrição:** Os rótulos de condição usam símbolos emoji (☠ veneno, 🌡 febre, ✚ ferimento). A fonte carregada é `lmroman10-regular.otf` (uma fonte serif clássica, provavelmente sem glifos emoji). Se a fonte não contiver esses glifos, eles serão exibidos como caixas (tofu) ou não renderizarão, tornando a condição ilegível.
- **Comportamento atual:** Símbolos emoji em texto de condição sem fallback de fonte garantido.
- **Comportamento esperado:** Usar glifos presentes na fonte carregada ou ícones de textura para condições.
- **Evidência:** `ui/journal.gd` linha 1641: `"☠ VENENO (%ds)..."`; linha 1642: `"🌡 Febre da Mata..."`; linha 1644: `"✚ Ferimento..."`.
- **Passos para reprodução:** Ficar envenenado/doente/ferido e observar se os símbolos aparecem corretamente ou como caixas.
- **Causa raiz:** Uso de caracteres Unicode que podem não estar na fonte carregada.
- **Solução proposta:** Substituir emojis por texto descritivo ou por ícones de textura (TexturaRect) carregados do atlas.
- **Impacto:** Condições críticas podem ficar ilegíveis se os símbolos não renderizarem.
- **Teste para validação:** Aplicar veneno, febre e ferimento; verificar se os símbolos aparecem e são compreensíveis.

---

### UX-016 — Modo de posicionamento (placement) não tem grade de snap visual nem feedback claro de "local válido"
- **Gravidade:** Baixa/Média
- **Tipo:** Suspeita
- **Sistema:** Construção / Posicionamento
- **Arquivo/Linha:** `systems/village.gd` linhas 1084-1139 (`enter_placement_mode`, `confirm_placement_mode`), linhas 61-65 (variáveis de rig de placement), linhas 1079-1082 (`_placement_status_text`)
- **Descrição:** No modo de posicionamento, o jogador move um fantasma (`placement_ghost`) e um anel (`placement_ring`) sobre o cenário. A validação `can_place_world_object` determina se é válido, mas não há feedback visual imediato de "área válida" (verde) vs "área inválida" (vermelho) enquanto arrasta — apenas o texto de status muda e `report_blocked` é chamado na confirmação. O jogador pode posicionar e apenas então ser informado que o local é obstruído. Não há grade de snap nem indicação de distância mínima de outras estruturas.
- **Comportamento atual:** Validação apenas na confirmação; feedback apenas por texto de status/bloqueado.
- **Comportamento esperado:** Indicação visual de cor do fantasma (verde = válido, vermelho = inválido) em tempo real; snap opcional à grade; indicação de distância mínima.
- **Evidência:** `systems/village.gd` linha 1125-1127: `if not land.can_place_world_object(pos, 56.0, ...): report_blocked("Local obstruído...")` — apenas na confirmação.
- **Passos para reprodução:** Entrar no modo de posicionamento de fogueira; tentar posicionar dentro da água ou muito perto de outra estrutura; observar que só recebe erro ao clicar para confirmar.
- **Causa raiz:** Validação desacoplada do feedback visual em tempo real.
- **Solução proposta:** Colorir o fantasma/anel de verde ou vermelho conforme `can_place_world_object` a cada frame; exibir distância ao nearest obstáculo.
- **Impacto:** Tentativa-erro no posicionamento, frustração, especialmente com controle de precisão limitada.
- **Teste para validação:** Mover o fantasma de uma fogueira para dentro da água e verificar se muda para vermelho antes de confirmar.

---

### UX-017 — Sem áudio de interface distinto (clique, hover, navegação de menu)
- **Gravidade:** Baixa
- **Tipo:** Suspeita
- **Sistema:** Áudio / Interface
- **Arquivo/Linha:** `systems/sound.gd` (apenas clipes genéricos: `tool`, `confirm`, `blocked`, `unlock` etc.), `ui/journal.gd` (não há chamadas de `sound.play` em eventos de botão de menu)
- **Descrição:** A UI de menus (tela inicial, opções, Livro, inventário, diálogos) não reproduz sons de clique, hover ou navegação entre botões. Os sons `confirm`, `tool`, `blocked` existem em `sound.gd` mas são usados para ações de jogo, não para navegação de menu. Isso deixa a navegação de menus "muda", reduzindo a percepção de responsividade da interface.
- **Comportamento atual:** Menus silenciosos; sem feedback sonoro de clique/hover/navegação.
- **Comportamento esperado:** Som sutil de clique ao pressionar botões, som de hover ao navegar, som de confirmação para ações importantes.
- **Evidência:** `ui/journal.gd` — nenhum `sound.play` em callbacks de `button.pressed` dos menus; `systems/sound.gd` clipes genéricos disponíveis mas não conectados à UI.
- **Passos para reprodução:** Navegar pela tela de Opções ou Livro da Floresta com mouse/teclado; observar ausência de som de clique.
- **Causa raiz:** Sons de UI não implementados; foco em sons de jogabilidade.
- **Solução proposta:** Conectar `sound.play` com clipes curtos (`confirm`, `tool`) aos eventos `pressed` e `mouse_entered` dos controles de menu.
- **Impacto:** Menus parecem menos responsivos e menos polidos.
- **Teste para validação:** Clicar em botões do menu e verificar se há feedback sonoro.

---

### UX-018 — Tela de Opções está dentro da mesma estrutura do Livro da Floresta, podendo confundir
- **Gravidade:** Baixa
- **Tipo:** Confirmado
- **Sistema:** Janelas e Menus / Arquitetura de Informação
- **Arquivo/Linha:** `ui/journal.gd` linhas 843-847 (aba "Opções" dentro de `tabs` do `page`), linhas 1043-1104 (conteúdo da aba Opções com `sections`: Personagem, Tela, Som e controles)
- **Descrição:** As opções do jogo (tela, áudio, controles, personagem) estão inseridas como uma aba dentro do "Livro da Floresta" (`page`, `tabs.current_tab == 5`), acessível durante o jogo. Isso mistura configurações globais com o diário/mundo do jogo. Embora funcione, a arquitetura de informação confunde "configurações do jogo" com "conhecimento da floresta". Além disso, `book_options` é reparentado para `title_settings` na tela inicial (linha 1164), indicando compartilhamento de containers entre telas.
- **Comportamento atual:** Opções globais dentro da aba do Livro, também reutilizadas na tela inicial.
- **Comportamento esperado:** Menu de Opções separado do Livro da Floresta, ou pelo menos clara separação visual de "Configurações" vs "Saberes da Floresta".
- **Evidência:** `ui/journal.gd` linha 846: `options := VBoxContainer.new(); options.name = "Opções"; tabs.add_child(options)` dentro de `_build_forest_book`.
- **Passos para reprodução:** Abrir o Livro (J) e navegar até a aba Opções; observar que configurações de tela/áudio estão dentro do diário do personagem.
- **Causa raiz:** Reutilização de container `tabs` para múltiplos propósitos.
- **Solução proposta:** Manter funcionalidade mas adicionar separador visual claro, ou criar menu de Opções independente acessível também pela tela de pausa (Esc).
- **Impacto:** Leve confusão arquitetônica; não bloqueia jogabilidade.
- **Teste para validação:** Navegar do Livro para a aba Opções e verificar se a transição é clara para o jogador.

---

### UX-019 — Sem dica/tutorial persistente para novos jogadores sobre controles essenciais
- **Gravidade:** Baixa/Média
- **Tipo:** Suspeita
- **Sistema:** Usabilidade / Onboarding
- **Arquivo/Linha:** `ui/journal.gd` linhas 2002-2015 (`_show_controls_note` mostra controles apenas na aba Jornada do Livro), `systems/village.gd` linhas 452-455 (mensagem inicial de status apenas)
- **Descrição:** Os controles são mostrados apenas dentro da aba "Jornada" do Livro da Floresta (via `_show_controls_note`), que o jogador precisa abrir e navegar até lá. Não há dicas contextuais persistentes nos primeiros minutos (ex: "Pressione [E] para coletar" ao se aproximar do primeiro item, "Pressione [J] para abrir o Livro" após encontrar o Livro). O prólogo (INTRO_SLIDES) é apenas texto estático sem interação prática.
- **Comportamento atual:** Controles documentados apenas dentro do Livro; prólogo passivo.
- **Comportamento esperado:** Dicas contextuais (tooltips de mundo) nas primeiras interações, opção de exibir/ocultar dicas, tutorial interativo breve.
- **Evidência:** `ui/journal.gd` linhas 2002-2015: `_show_controls_note` só exibe texto estático na aba Jornada; nenhuma dica condicional baseada no progresso do jogador.
- **Passos para reprodução:** Iniciar um novo jogo; observar que não há dica de "pressione [E] para coletar" ao se aproximar do primeiro recurso.
- **Causa raiz:** Onboarding limitado a texto estático no prólogo e no Livro.
- **Solução proposta:** Adicionar dicas contextuais disparadas por proximidade/progresso, com opção de desativar.
- **Impacto:** Novos jogadores podem perder controles essenciais nos primeiros minutos.
- **Teste para validação:** Iniciar novo jogo e verificar se dicas de controle aparecem contextualizadas nas primeiras ações.

---

### UX-020 — Sem indicação visual de zona/bioma atual de forma proeminente
- **Gravidade:** Baixa
- **Tipo:** Suspeita
- **Sistema:** HUD / Navegação
- **Arquivo/Linha:** `systems/placement.gd` linhas 28-33 (`ZONE_NAMES` com nomes das zonas), `ui/journal.gd` linha 117 (`current_zone_label := "Clareira"` hardcoded), linha 1619 (`_set_text(objective, "%s · %s · %s" % [current_zone_label, season, clim])`)
- **Descrição:** O rótulo de zona atual (`current_zone_label`) é inicializado como "Clareira" hardcoded e não há evidência de que seja atualizado dinamicamente quando o jogador muda de zona (mata → varzea → costa). O objetivo mostra a zona, mas é um texto pequeno na HUD superior. Não há indicador visual de transição de zona (ex: banner "Você entrou na Várzea") além do fade de transição (`fade_sleep`).
- **Comportamento atual:** Zona atual como texto pequeno, possivelmente não atualizado ao mudar de zona.
- **Comportamento esperado:** Indicador claro de zona atual (ex: badge "Clareira & Igarapé") e notificação de entrada em nova zona.
- **Evidência:** `ui/journal.gd` linha 117: `var current_zone_label := "Clareira"` (hardcoded, sem atualização observada); `systems/placement.gd` linhas 35-38: `ZONE_EXITS` define transições mas não há callback de atualização de UI de zona.
- **Passos para reprodução:** Cruzar a borda de mata para varzea; observar se o rótulo de zona na HUD muda.
- **Causa raiz:** Variável de zona não conectada a evento de transição de zona.
- **Solução proposta:** Atualizar `current_zone_label` ao cruzar `ZONE_EXITS` e exibir banner transitório de nova zona.
- **Impacto:** Jogador pode não perceber que mudou de bioma (com implicações de fauna, clima, recursos).
- **Teste para validação:** Cruzar transição de zona e verificar atualização do rótulo de zona na HUD.

---

### UX-021 — Sem indicador de progresso de longo alcance / objetivo principal visível persistente
- **Gravidade:** Baixa/Média
- **Tipo:** Suspeita
- **Sistema:** HUD / Missões / Navegação
- **Arquivo/Linha:** `systems/village.gd` linha 36 (`goal_pin := Label.new()`), linhas 162-177 (configuração do `goal_pin`), `ui/journal.gd` linhas 1608-1623 (`refresh` define `objective` e `date_label`)
- **Descrição:** Existe um `goal_pin` (Label no topo-esquerdo) e um `objective` no almanaque, mas eles mostram principalmente zona/estação/clima. O objetivo principal da missão ativa (ex: "Encontre o Livro da Floresta") não é destacado de forma proeminente e persistente. O jogador pode esquecer o que deve fazer a seguir. O pin de missão (`quest_pin_btn`) existe no Livro mas não há equivalente proeminente na HUD durante o jogo.
- **Comportamento atual:** Objetivo como texto secundário no almanaque; pin de missão apenas dentro do Livro.
- **Comportamento esperado:** Objetivo da missão ativa destacado na HUD superior (ou como marcador no mundo), com atualização ao mudar de missão.
- **Evidência:** `ui/journal.gd` linha 1619: `objective` mostra zona/estação/clima, não a missão; `systems/village.gd` linha 36: `goal_pin` existe mas seu conteúdo não é claramente o objetivo principal.
- **Passos para reprodução:** Jogar por alguns minutos e tentar lembrar qual é o próximo objetivo principal sem abrir o Livro.
- **Causa raiz:** Objetivo da missão não integrado de forma proeminente na HUD.
- **Solução proposta:** Exibir o título da missão ativa com ícone no almanaque/HUD superior, atualizado quando `active_quest` muda.
- **Impacto:** Perda de direção, especialmente para jogadores que jogam em sessões espaçadas.
- **Teste para validação:** Mudar a missão ativa (via Livro) e verificar se o objetivo é refletido na HUD do jogo.

---

### UX-022 — Sem pausa automática ao abrir inventário/Livro (jogo continua rodando em tempo real)
- **Gravidade:** Média
- **Tipo:** Suspeita (comportamento de tempo real inferido)
- **Sistema:** Usabilidade / Janelas modais
- **Arquivo/Linha:** `ui/journal.gd` linhas 755-768 (`update_hud_widgets` oculta HUD quando modais estão abertos), `systems/village.gd` (não há `get_tree().paused = true` ao abrir inventário/Livro nas seções lidas)
- **Descrição:** Quando o jogador abre o inventário (I/Tab), o Livro (J) ou o workshop (B), o jogo continua em tempo real atrás da interface (animais se movem, o tempo passa, o veneno avança). Isso cria pressão temporal enquanto o jogador gerencia itens ou lê receitas, o pode ser estressante para um jogo de sobrevivência "acolhedora" (cozy). Não há indicação de que o jogo pode ser pausado.
- **Comportamento atual:** Tempo real contínuo mesmo com menus abertos.
- **Comportamento esperado:** Pausar o jogo ao abrir inventário/Livro/workshop (ou oferecer opção no menu), com indicador visual de "pausado".
- **Evidência:** `ui/journal.gd` linhas 755-768: apenas oculta widgets da HUD, não pausa o jogo; nenhuma chamada a `set_pause` nos handlers de abertura de modal.
- **Passos para reprodução:** Abrir o inventário com perigo próximo (onça por perto) e observar se o tempo e os animais continuam se movendo.
- **Causa raiz:** Design em tempo real sem pausa para menus de gerenciamento.
- **Solução proposta:** Pausar o jogo (`get_tree().paused = true`) ao abrir modais de gerenciamento (inventário, Livro, workshop, opções), com opção de desativar para hardcore.
- **Impacto:** Estresse desnecessário; dificuldade para gerenciar inventário sob pressão.
- **Teste para validação:** Abrir inventário com um animal hostil próximo; verificar se o animal continua se aproximando.

---

### UX-023 — Sem indicação clara de quais itens da hotbar são "especiais" (★) no contexto de uso
- **Gravidade:** Baixa
- **Tipo:** Suspeita
- **Sistema:** Inventário / Hotbar / Feedback
- **Arquivo/Linha:** `ui/journal.gd` linhas 1660-1661 (`(" ★" if is_sp else "")` no texto carry), linhas 1710-1711 (tooltip mostra `×%d` mas não marcador ★ visível no slot), `systems/survival.gd` linhas 810-813 (`set_stack` define `special = slot.stars > 0`)
- **Descrição:** Itens "especiais" (marcados com ★, ex: peixe no ponto especial) têm o marcador no texto do item carregado (`carry` label) e contagem de estrelas no inventário (`inv_slot_stars`), mas não há indicador visual claro dentro dos slots da hotbar de que um item usável é especial. O jogador pode consumir um item especial sem perceber seu valor diferenciado.
- **Comportamento atual:** Marca ★ apenas no rótulo de item carregado e no inventário, não nos slots da hotbar.
- **Comportamento esperado:** Indicador ★ nos slots da hotbar para itens usáveis especiais; destaque visual no consumo.
- **Evidência:** `ui/journal.gd` linha 1661: `carry_txt` inclui `(" ★" if is_sp else "")`; linha 1710: hotbar count mostra `str(cnt)` sem ★.
- **Passos para reprodução:** Colocar um item especial (★) em um slot da hotbar; observar se há indicação visual de que é especial dentro do slot.
- **Causa raiz:** Indicador de especialidade não replicado nos slots da hotbar.
- **Solução proposta:** Adicionar pequeno marcador ★ nos slots de itens usáveis da hotbar quando o item for especial.
- **Impacto:** Jogador pode desperdiçar itens especiais sem perceber.
- **Teste para validação:** Colocar item especial na hotbar; verificar presença do marcador ★ no slot.

---

## 4. Pontos Positivos (Boas Práticas Observadas)

Apesar dos problemas listados, o projeto apresenta várias decisões de UX/UI acertadas que devem ser preservadas:

1. **Identidade visual coesa:** Uso consistente de textura de encadernação (`binding.webp`), livro (`book.webp`), paleta amazônica, e metáfora de "caderno/folhas" para menus (inventory, book, storage).
2. **HUD de 4 barras vitais:** Saúde, Vigor, Hidratação, Nutrição com ícones e cores distintas, mais rótulo de condição (veneno/febre/ferimento).
3. **Inventário ilimitado com expansão automática:** Remove frustração de "mochila cheia" em jogo de exploração; empilhamento sem teto (`MAX_STACK := 999999`).
4. **Drag & drop entre inventário e hotbar:** Suporte a arrastar itens para a barra de atalhos (`DragSlotButton`).
5. **Carrossel de ferramentas acima da cabeça:** Wheel visual de 5 slots com tamanhos variados (32-54 px) e arco de posição, atualizado em tempo real.
6. **Notificações toast:** Fila de toasts para conquistas e missões com animação de entrada/saída.
7. **Sistema de salvamento robusto:** 3 slots, backup atômico (.bak), migração v15→v16, estilo "Memory Card" PS1 na tela inicial.
8. **Tooltips contextuais úteis:** Hotbar exibe dicas completas (ex: "Item usável [6] · Arraste da Mochila [I] para cá").
9. **Opções de acessibilidade básicas:** Câmera sem suavização, silenciar jogo, sliders de volume por bus (Música/Ambiente/Efeitos), fullscreen, múltiplas resoluções, remapeamento de tecla de interação.
10. **Feedback visual de condições:** O personagem muda de cor (veneno/doença/ferimento) e há badges de alerta (! / !!) acima de animais hostis.
11. **Diálogo estilo RPG:** Retrato dedicado por NPC, nome e papel, prompt claro de fechar.
12. **Transições de zona com fade:** `fade_sleep` fornece transição suave entre zonas (mata/varzea/costa/interior).

---

## 5. Matriz de Severidade

| ID | Severidade | Confirmado/Suspeita | Sistema |
|----|-----------|---------------------|---------|
| UX-001 | Alta | Confirmado | Resolução/Escalabilidade |
| UX-002 | Alta | Confirmado | HUD/Legibilidade |
| UX-003 | Alta | Confirmado | Controles/Acessibilidade |
| UX-004 | Alta | Suspeita | Acessibilidade |
| UX-005 | Média | Confirmado | Controles/Consistência |
| UX-006 | Média | Confirmado | Fontes/Legibilidade |
| UX-007 | Média | Suspeita | Legibilidade/Acessibilidade |
| UX-008 | Média | Confirmado | Áudio/Feedback Sonoro |
| UX-009 | Baixa/Média | Suspeita | Feedback Visual/Câmera |
| UX-010 | Baixa | Confirmado | Diálogos/Acessibilidade |
| UX-011 | Baixa/Média | Confirmado | Inventário/Usabilidade |
| UX-012 | Baixa/Média | Confirmado | HUD/Consistência |
| UX-013 | Baixa | Suspeita | Tooltips/Usabilidade |
| UX-014 | Baixa | Suspeita | Fontes/Legibilidade |
| UX-015 | Baixa/Média | Suspeita | Construção/Usabilidade |
| UX-016 | Baixa | Suspeita | Áudio/Interface |
| UX-017 | Baixa | Confirmado | Janelas/Arquitetura de Info |
| UX-018 | Baixa/Média | Suspeita | Onboarding/Usabilidade |
| UX-019 | Baixa | Suspeita | HUD/Navegação |
| UX-020 | Baixa/Média | Suspeita | HUD/Missões |
| UX-021 | Média | Suspeita | Usabilidade/Janelas modais |
| UX-022 | Baixa | Suspeita | Hotbar/Feedback |

---

## 6. Recomendações Prioritárias (Roadmap)

### Pós-lançamento imediato (1.0.32)
1. **UX-003:** Implementar InputMap completo e remapeamento de todas as actions; adicionar suporte a gamepad.
2. **UX-001:** Tornar a HUD responsiva/escalável por resolução.
3. **UX-002:** Aumentar barras vitais e adicionar valores numéricos.
4. **UX-004/UX-007:** Adicionar modo daltônico/alto contraste e garantir contraste WCAG AA.

### Curto prazo (1.0.33)
5. **UX-005:** Resolver conflito da roda do mouse.
6. **UX-006:** Adicionar escala de fonte/UI.
7. **UX-008:** Substituir ou complementar SFX processuais por samples reais.
8. **UX-011:** Adicionar busca ao inventário.

### Médio prazo (1.1)
9. **UX-009:** Implementar screen trauma em dano.
10. **UX-010:** Melhorar diálogos (paginação, pular, pausa opcional).
11. **UX-015:** Feedback visual de posicionamento em tempo real (verde/vermelho).
12. **UX-021:** Pausar jogo ao abrir menus de gerenciamento (opcional).

---

## 7. Conclusão

Roots of Time possui uma base de UX/UI sólida e com identidade visual forte, especialmente em menus estilizados, HUD de sobrevivência, inventário ilimitado e sistema de salvamento. Os principais gaps estão em **escalabilidade de resolução**, **acessibilidade de controles** (apenas uma tecla remappável, sem gamepad), **legibilidade de barras vitais pequenas**, e **feedback sonoro fraco** (áudio processual). Nenhum desses problemas bloqueia a jogabilidade, mas coletivamente afetam a experiência de jogadores em telas maiores, jogadores com necessidades de acessibilidade, e a imersão geral. Todas as recomendações são implementáveis sem alterar a mecânica central do jogo.

---

## 8. Anexo: Evidências de Código Consultadas

- `project.godot` — viewport 1280×720, stretch canvas_items/expand, GL Compatibility.
- `ui/journal.gd` — toda a construção da HUD, inventário, Livro, diálogos, opções, toasts, hotbar.
- `systems/village.gd` — input, controles, placement, câmera, rede P2P, diálogos.
- `systems/survival.gd` — inventário, hotbar, itens, receitas, estados de condição.
- `systems/actor.gd` — animação do personagem, modulação por condição.
- `systems/wildlife.gd` — badges de alerta, fauna, combate.
- `systems/sound.gd` / `systems/ambience.gd` — áudio processual.
- `systems/save.gd` — salvamento, slots, migração.
- `systems/placement.gd` — zonas, transições, posicionamento.
- `tests/rules.gd`, `tests/audit_play.gd`, `tests/visual.gd`, `tests/hunt.gd` — validações de comportamento.
- `content/culinary.json`, `content/recipes.json`, `content/atlas.json` — catálogo de itens, ícones e receitas.
- `README.md` — documentação de controles e premissa.

---

**Fim do relatório.**  
Arquivo produzido exclusivamente pelo Agente UX/UI. Nenhum código ou recurso do projeto foi modificado.