# Relatório do Game Designer - Roots of Time (Godot 4.7.2, v1.0.31)

**Projeto:** Roots of Time — jogo 2D side-scroller de sobrevivência amazônica  
**Agente:** Game Designer (Jogabilidade, Mecânicas, Equilíbrio e Progressão)  
**Escopo da análise:** TODOS os sistemas de jogo (movimentação 2D, física, gravidade, pulos, colisões, câmera, parallax, transições de zona, natação, controles, dificuldade, equilíbrio, progressão, objetivos, tutorial, exploração, sobrevivência, culinária, agricultura, coleta, caça, pesca, construção, inventário, Livro da Floresta, ferramentas, fauna, flora, NPCs, missões, estágios de vida, ciclos dia/noite, clima)  
**Arquivos analisados:** project.godot, scenes/village.tscn, systems/actor.gd, systems/survival.gd, systems/wildlife.gd, systems/placement.gd, systems/weather.gd, systems/art.gd, systems/save.gd, systems/village.gd, systems/sound.gd, systems/ambience.gd, systems/paths.gd, ui/journal.gd, content/culinary.json, content/recipes.json, content/riverbanks.json, content/atlas.json, tests/*.gd  
**Regras cumpridas:** análise completa do projeto; nenhuma consulta a outros agentes; nenhuma modificação de código ou recursos; relatório exclusivo em reports/agents/game_designer.md  
**Status:** Relatório individual (problemas confirmados separados de suspeitas/observações; sem invenção de evidências)

---

## 1. Sumário Executivo

Roots of Time (v1.0.31) é um survival 2D lateral com escopo excepcionalmente amplo para um projeto indie: 4 estágios de vida, 3 zonas (Clareira/Mata, Várzea, Foz), ciclo dia/noite, estações (Cheia/Vazante), clima com chuva, fome/sede/vigor/saúde, pesca (vara e rede), caça (arco com interseção elíptica), culinária brasileira (20 pratos, cadeia de preparo multi-ingrediente, 15 estações, 7 utensílios), coleta/agricultura, construção livre de fogueiras e estações, restauração de abrigo em 6 estágios, Livro da Floresta (herbário + compêndio de 49 espécies), 12 missões, 16 conquistas, trocas e encomendas diárias com 4 NPCs, sono e envelhecimento natural, salvamento atômico v15→v16 com backup .bak, multijogador P2P (até 4 sobreviventes, autoridade do servidor) e suíte de testes automatizada extensa (rules.gd, audit_play.gd, hunt.gd, network.gd, reconnect.gd, visual.gd, percurso.gd).

**Veredito geral:** as mecânicas são internas e coerentes; os números de sobrevivência, progressão de vida, pesca, caça, culinária e envelhecimento estão bem definidos e cobertos por testes automatizados. Os problemas mais sensíveis estão em: (a) interação de aggro noturna com Resina de breu (atrái predadores, contrariamente ao propósito protetor), (b) ausência de invulnerabilidade/recuo após mordida, (c) descarte de inventário que destrói itens sem drop físico, (d) pesca com Mãos livres na margem que tenta rede silenciosamente, (e) câmera vertical travada em Y=360 ao ar livre, e (f) tutorial exclusivamente passivo (slides + HUD).

---

## 2. Metodologia e Escopo Analisado

Cada arquivo do escopo listado foi lido na íntegra (incluindo village.gd com 2341 linhas, survival.gd com ~2791 linhas, placement.gd com 1229 linhas, wildlife.gd com 1032 linhas, actor.gd com 318 linhas, journal.gd com >1270 linhas, weather.gd, save.gd, art.gd, sound.gd, ambience.gd, paths.gd, e todos os 7 testes + run.sh). Os conteúdos JSON (culinary.json, recipes.json, riverbanks.json, atlas.json) e a cena village.tscn (um único nó "Vila" com script village.gd) foram inspecionados. Não foi modificado nenhum código ou recurso.

Critérios de classificação usados:
- **Confirmado:** comportamento verificado diretamente na leitura do código-fonte (trecho de linha citado).
- **Suspeita / observação de design:** comportamento provável por leitura de lógica, mas que exigiria execução para confirmar efeito final, ou escolha de projeto intencional que merece revisão.

---

## 3. Visão Geral de Design (Pilares de Jogabilidade)

| Pilar | Como está implementado | Observação |
|---|---|---|
| Movimentação lateral 2D | CharacterBody2D com MOTION_MODE_GROUNDED; A/D e setas; Shift para sprint; W/ESPAÇO para pular; S para descer plataformas one-way | Velocidade base 195/188/174 px/s por estágio de vida; sprint ×1,48 com dreno de vigor |
| Física / gravidade / pulo | gravidade 1280 px/s²; pulo -535 px/s; coyote time 0,10 s; jump buffer 0,10 s; aceleração 18 no chão/água, 10,5 no ar | Estilo Mario/Kirby/Crash declarado no código |
| Plataformas | Plataformas one-way elevadas (y entre 362 e 484) + decks/pontes sobre água; chão em GROUND_Y = 560 | Salto atinge ~112 px; plataformas encadeáveis |
| Natação | in_water() por spans de água; nado com velocidade ×0,68; subir com impulso -440 px/s; wading na beirada | Poraquê causa choque elétrico só enquanto nada |
| Colisão | CollisionShape2D do ator (22×48); colisão física sólida apenas em interiores (HOME_INDOOR); ao ar livre decoração é puramente visual | Estilo side-scroller clássico; aceitável, mas merece nota |
| Câmera | Camera2D com smoothing speed 8, zoom 1,32; Y travado em 360 ao ar livre; limites por zona; shake por trauma (desativável com "Câmera estável") | Parallax apenas na zona Mata (4 segmentos FLUX com sobreposição 120 px) |
| Transições de zona | 4 saídas automáticas nas bordas (ZONE_EXITS) com fade 0,88 s + 0,26 s; cooldown 1,2 s; marca zonas visitadas | Gaps intransponíveis entre zonas (5200–6000, 10400–11200) |
| Sobrevivência | Fome 0,12/s (criança) / 0,15/s (outros); sede 0,16/s; veneno/febre/ferimento drenam HP; desmaio em HP ≤ 1 ou fome 0 | Desmaia até o amanhecer, HP = 65% do máximo, lose item em mãos |
| Estágios de vida | Criança (dia 0–4/6), Jovem (4–8/14), Adulto (8–13/24), Ancião (13+/24); escala 70/82/92/88 px; HP 80/95/115/100; vigor 80/100/120/95 | Envelhecimento automático por dia, abrigo e saberes |
| Clima / estações | Cheia (dias 1–30) e Vazante (31–60); chuva à tarde a partir do dia 2 com aviso 30 s; chuva apaga fogueiras sem breu; noite das 18:30 às 05:30 | Ecologia sazonal (pesca e ervas +35% na Cheia; frutos +35% na Vazante) |
| Culinária | Fogão e estações térmicas; receitas com tempo, utensílios, ingredientes e "no ponto ★" (tendir 25–94%); buffs de refeição (vigor, fortitude, agility); mesa comunitária 3 porções +25% duração | 20 pratos brasileiros + remédios + processamentos |
| Caça | Arco indígena (nível 1–3); alcance 230–320 px; custo 6 vigor; interseção elíptica; kids não matam onça; drop de carne no chão | Dano 1/2/2+(nível≥3); XP hostil 3 / pacífico 2 |
| Pesca | Vara (custo 6, 1 peixe, 4 s) e rede (custo 10, 2 peixes, 5 s); fisgada "no ponto ★"; espécies por rolê baseado em nível de pesca + hora | Níveis de pesca 0/6/16 XP |
| Inventário | 12 slots base (expande +4 quando cheio), pilhas efetivamente ilimitadas, barra de 4 itens usáveis, consumo com [R], armação (baú da mesa) | MAX_STACK declarado mas nunca aplicado |
| Ferramentas | Mãos livres → Cuia → Vara de pesca → Arco indígena (oficina [B], sem enxada); materiais progressivos | ID 2 reservado (sem ferramenta) |
| Livro da Floresta | Herbário/fauna (descoberta por observação estática 2 s ou avistamento), receitas, missões, conquistas, ciclo de vida, controles, coop | +2 XP de saberes por descoberta |
| NPCs / missões | Pajé Raoni (cura), Anciã Jaci (encomenda diária), Caçador Arari (arco/caça), Artesão Rudá (trocas/oficina); confiança 0/2/5/9/14/20 | 12 missões, 8 encomendas diárias cíclicas |
| Salvamento | user://floresta_slot1..3.save; gravação atômica (.tmp → rename + .bak); migração v15→v16; auto-save a cada 14 s | Slots com resumo para HUD |
| Multijogador | P2P ENet (porta 31842), até 4 pares, 5ª conexão recusada; interpolação lerp 19/s; estado via receive_world.receive RPCs | Autoridade do servidor; sincronia de fauna via serialize_net_packed |

---

## 4. Problemas Confirmados

Cada item abaixo foi verificado diretamente no código-fonte (trecho de linha citado). Nenhuma evidência foi inventada.

### GD-001 — Resina de breu atrai felinos à noite (aggro inverso)

- **Gravidade:** Alta
- **Sistema:** Fauna / Combate / Sobrevivência
- **Arquivo:linha:** systems/wildlife.gd, linhas 549–558 (especificamente 555)
- **Status:** Confirmado
- **Descrição:** À noite, Onça-pintada, Onça-parda e Jaguatirica mudam de comportamento quando o jogador está a menos de 105 px segurando "Resina de breu" em mãos: disparam `alert_now = true` e se aproximam a 0,72× da velocidade normal, ignorando zonas seguras e fogueiras.
- **Comportamento atual:** segurar o item de proteção (breu, usado para impermeabilizar fogueiras na chuva) funciona como isca e atrai os predadores mais perigosos do jogo exatamente quando o jogador está mais vulnerável (noite).
- **Comportamento esperado:** a resina não deveria atuar como atrator de predadores; idealmente deveria reduzir a detecção ou, no mínimo, ser neutra.
- **Evidência:** `str(survival.hands.get(nearest_peer, "")) == "Resina de breu"` dispara `alert_now = true` e perseguição (wildlife.gd:555–558).
- **Passos para reproduzir:** 1) Espere a noite (minuto ≥ 1110 ou < 330). 2) Equipe "Resina de breu" nas mãos. 3) Aproxime-se de uma Onça-pintada/Onça-parda/Jaguatirica a menos de 105 px. 4) Observe o badge "!" e o predador se aproximando.
- **Causa raiz:** condição de aggro que usa o item em mãos como atrator em vez de tratá-lo como elemento de proteção.
- **Solução proposta:** remover essa condição ou inverter a lógica (breu reduz o alcance de detecção dos felinos noturnos).
- **Impacto:** o jogador é punido por carregar o item de proteção da fogueira, gerando situações de morte frustrantes e contrárias à intenção de sobrevivência.
- **Teste de validação:** cena de teste noturna com onça + breu em mãos; assertar que `ent.alert` permanece falso e que não há perseguição (`target_vel` zero ou volta para casa).

### GD-002 — Descarte de inventário destrói o item (sem drop físico no mundo)

- **Gravidade:** Média
- **Sistema:** Inventário / Jogabilidade
- **Arquivo:linha:** systems/survival.gd, linhas 920–930 (`drop_inventory_slot`)
- **Status:** Confirmado
- **Descrição:** `drop_inventory_slot(id, slot_idx)` apenas decrementa a pilha (ou limpa o slot) e retorna uma mensagem de texto; nenhum nó de item é instanciado no cenário. O único "drop físico" do jogo são as carcaças de caça (`wildlife.gd:_leave_meat`).
- **Comportamento atual:** o item some da mochila silenciosamente sem aparecer ao pé do personagem.
- **Comportamento esperado:** descartar um item deveria deixá-lo no chão (Sprite2D de item com colígena de interação) ou, pelo menos, a ação deveria ser explicitada como "destruição/lixeira" na interface.
- **Evidência:** leitura da função — não há chamada a `place`, `land.display.add_child` ou criação de nó de item; apenas manipulação de dicionário de inventário.
- **Passos para reproduzir:** 1) Abra a mochila [I]. 2) Selecione um item e descarte (slot de descarte). 3) Verifique se um objeto de item aparece no mundo ao redor do ator.
- **Causa raiz:** a função foi implementada apenas como remoção de mochila, não como deposição no mundo.
- **Impacto:** impossibilidade de organizar itens no chão, criar caches ou compartilhar itens fisicamente; o descarte é destruição silenciosa, o que pode levar o jogador a perder itens por engano.
- **Solução proposta:** instanciar um Sprite2D (ou nó leve) com o ícone do item na posição do ator ao descartar, com pequena área de interação para recolher; ou adicionar confirmação e mensagem clara de "item destruído".
- **Teste de validação:** chamar `drop_inventory_slot` e verificar se existe nó visual correspondente em `land.display` (ou documentar o comportamento como destruição intencional).

### GD-003 — Pesca com "Mãos livres" na margem tenta rede silenciosamente

- **Gravidade:** Média
- **Sistema:** Pesca / Controles
- **Arquivo:linha:** systems/village.gd, linhas 1352–1357 (`shore_method`)
- **Status:** Confirmado
- **Descrição:** `shore_method` mapeia `tool == 0` (Mãos livres) → `"net"`. Se o jogador não tiver o utensílio `fishing_net`, `can_use_fishing_gear` retorna falso e `shore_method` devolve `""` sem qualquer mensagem de feedback.
- **Comportamento atual:** pressionar [E] na margem do igarapé com as mãos livres não faz nada e não explica por quê.
- **Comportamento esperado:** informar que é necessária a Vara de pesca ou a Rede de pesca (ou permitir beber/pegar água com as mãos).
- **Evidência:** `var method := "rod" if tool == 3 else ("net" if tool == 0 else "")` seguido de `if not farm.can_use_fishing_gear(id, method): return ""`.
- **Passos para reproduzir:** 1) Sem Rede de pesca fabricada, com tool_id = 0 (Mãos livres). 2) Posicione-se na margem da água. 3) Pressione [E]. 4) Observe que não há ação, nem mensagem.
- **Causa raiz:** mapeamento da ferramenta 0 para rede sem utensílio e ausência de feedback de bloqueio.
- **Impacto:** atrito de controle para novos jogadores; sensação de controle "quebrado" na beira da água.
- **Solução proposta:** mapear tool 0 para nenhuma ação de pesca e exibir prompt "Produza a Rede de Pesca na Oficina [B] ou equipe a Vara", ou permitir encher a cuia/beber com as mãos na margem.
- **Teste de validação:** sem utensílio de rede, `shore_method(1, 0)` deve retornar `""` e uma mensagem de bloqueio deve ser exibida no HUD.

### GD-004 — Sem janela de invulnerabilidade nem recuo consistente após mordida de fauna

- **Gravidade:** Média
- **Sistema:** Combate / Sobrevivência / Faunna
- **Arquivo:linha:** systems/wildlife.gd (`tick`, mordida ~559–583) e systems/survival.gd (`apply_hazard_hit`, ~1585–1607)
- **Status:** Confirmado (ausência de i-frames verificada no código)
- **Descrição:** ao ser mordido por fauna hostil/peçonhenta, o ator não recebe período de invulnerabilidade (i-frames) nem empurro (knockback) consistente; o predador pode reaplicar dano a cada cooldown (3,2 s para predadores grandes) enquanto o jogador permanece próximo.
- **Comportamento atual:** dano repetido sem janela de recuperação; o único desfecho é o desmaio (HP ≤ 0) e reinício ao amanhecer.
- **Comportamento esperado:** janela curta de invencibilidade + empurro para dar ao jogador chance de fugir para a fogueira/abrigo (conforme a intenção de design declarada em mensagens como "fuja para a fogueira").
- **Evidência:** `apply_hazard_hit` aplica dano e veneno imediatamente; `wildlife.tick` reaplica a cada `cooldown`; não há campo de invulnerabilidade no actor (actor.gd não possui `invulnerable_until`).
- **Passos para reproduzir:** fique parado ao lado de uma Jararaca/Onça; observe a aplicação de dano repetida a cada cooldown sem possibilidade de reação imediata.
- **Causa raiz:** ausência de estado de invulnerabilidade temporária e knockback no ator após dano de fauna.
- **Solução proposta:** adicionar `vulnerable_until` no Actor e knockback direcional ao ser atingido; bloquear novas mordidas durante essa janela.
- **Impacto:** situações de "preso" são letais sem chance de reação, o que prejudica a curva de aprendizado de combate.
- **Teste de validação:** simular duas mordidas em intervalo menor que 0,5 s; assertar que a segunda não aplica dano (janela de imunidade) e que o ator recebe empurro afastado do predador.

### GD-005 — Constante MAX_STACK declarada mas nunca aplicada

- **Gravidade:** Baixa
- **Sistema:** Inventário / Equilíbrio
- **Arquivo:linha:** systems/survival.gd, linha 12 (`const MAX_STACK := 999999`)
- **Status:** Confirmado
- **Descrição:** a constante `MAX_STACK` é declarada, mas nenhuma função de pilha (`add_item`, `set_stack`, `take_active_item`, `consume_ingredients`) a respeita. Pilhas são efetivamente ilimitadas e a mochila expande automaticamente em 4 slots quando cheia.
- **Comportamento atual:** pilhas ilimitadas; constante morta no código.
- **Comportamento esperado:** respeitar o limite de pilha com mensagem de mochila cheia, ou remover a constante para evitar falso contrato de design.
- **Evidência:** `MAX_STACK` aparece apenas na declaração (linha 12); nenhum `if count > MAX_STACK` existe.
- **Passos para reproduzir:** adicionar mais de 999999 unidades de um mesmo item via `add_item`; verificar que é aceito.
- **Causa raiz:** constante de design deixada sem implementação.
- **Impacto:** baixo (pilhas ilimitadas são conveniente para survival), mas cria inconsistência entre documentação de código e comportamento real.
- **Solução proposta:** aplicar o limite (ex.: empilhar até 999999 com aviso) ou remover a constante.
- **Teste de validação:** tentar empilhar acima de MAX_STACK; verificar recusa ou aceitação conforme decisão de design.

### GD-006 — Câmera vertical travada em Y = 360 ao ar livre

- **Gravidade:** Média
- **Sistema:** Câmera / Jogabilidade
- **Arquivo:linha:** systems/village.gd, linha 2012
- **Status:** Confirmado (comportamento rígido de projeto)
- **Descrição:** ao ar livre, `camera.position = Vector2(viewer.x + look_ahead, 360.0)` — a Y da câmera é fixa, sem follow vertical nem deadzone.
- **Comportamento atual:** o personagem no chão (GROUND_Y = 560) fica 200 px abaixo do centro da câmera; janela visível aproximada de Y ≈ 88 a 632 (zoom 1,32, viewport 720). Não há folga para saltos mais altos ou visual de cima para baixo.
- **Comportamento esperado:** câmera 2D lateral pode travar Y, mas com algum deadzone vertical ou follow suave para não esmagar o personagem na borda inferior da tela durante saltos e plataformas elevadas.
- **Evidência:** linha 2012 de village.gd; contraste com o interior da casa (`camera.position = viewer + Vector2(0, -100)`, linha 2004), que sim centraliza no jogador.
- **Passos para reproduzir:** posicione o ator em Y = 560 (chão) e em Y = 362 (plataforma mais alta); observe a posição relativa na tela.
- **Causa raiz:** travamento absoluto de Y da câmera ao ar livre.
- **Impacto:** rigidez visual; pequeno risco de o ator sair da janela em situações de salto alto ou queda; reduz a sensação de espaço nas zonas com plataformas.
- **Solução proposta:** introduzir deadzone vertical suave (ex.: câmera segue Y apenas quando o jogador se aproxima de 150 px das bordas visuais).
- **Teste de validação:** posicionar ator nos extremos Y jogáveis (362 e 560) e confirmar que ambos permanecem dentro da janela de visualização com zoom 1,32.

### GD-007 — Dados de receita duplicados entre recipes.json e culinary.json

- **Gravidade:** Baixa
- **Sistema:** Culinária / Manutenção
- **Arquivo:linha:** systems/survival.gd linha 510 (`var recipes`), content/recipes.json, content/culinary.json
- **Status:** Confirmado
- **Descrição:** o jogo mantém duas fontes de receitas de cozimento: `recipes.json` (tabelas `campfire` e `pan`, usadas por fogueiras via `_handle_campfire` em survival.gd:2234) e `culinary.json` (`dish_recipes`/`processing_recipes`, usadas pelas estações). Receitas como "Peixe moqueado" aparecem nos dois lugares com parâmetros diferentes (tempo 4 vs 5,5 s; ingrediente peixe específico vs "Peixe fresco" com aliases).
- **Comportamento atual:** dupla fonte da verdade para a culinária, risco de divergência futura entre o que a fogueira e o que as estações produzem.
- **Comportamento esperado:** fonte única de receitas, ou separação clara e documentada (ex.: receitas rápidas de fogueira vs receitas completas de estação).
- **Evidência:** recipes.json define `campfire.Tambaqui → ["Peixe moqueado", 4]`; culinary.json define `peixe_moqueado` com ingredientes múltiplos e tempo 5,5.
- **Passos para reproduzir:** comparar o tempo e ingredientes de "Peixe moqueado" na fogueira (recipes.json) vs estação panela_barro (culinary.json).
- **Causa raiz:** evolução incremental do sistema de culinária sem unificação de dados.
- **Impacto:** baixo atualmente (testes cobrem ambos), mas risco de manutenção e inconsistência de balanceamento.
- **Solução proposta:** unificar as tabelas ou documentar explicitamente a separação (fogão rápido = campfire; pratos completos = estações).
- **Teste de validação:** script que compara `recipes` e `culinary.dish_recipes` e reporta itens sobrepostos com parâmetros divergentes.

---

## 5. Suspeitas e Observações de Design (não confirmadas como bugs)

Abaixo, itens que são escolhas de projeto plausíveis ou comportamentos prováveis, mas que não foram executados para confirmação de efeito final, ou que merecem revisão de design.

### GD-S01 — Regeneração de vigor perto da fogueira pode exceder o gasto de sprint

- **Sistema:** Sobrevivência / Equilíbrio
- **Arquivo:** systems/village.gd:1874 (gasto 7,5/s), systems/survival.gd:1774 (regen `(5.5 if near_fire else 2.2) * (1.40 if near_fire else 1.0)`)
- **Descrição:** perto de fogueira acesa, regeneração de vigor = 5,5 × 1,40 = 7,7/s, ligeiramente acima do gasto de sprint (7,5/s). Como sprintar afasta o jogador da fogueira (raio de aquecimento 175 px), é um caso de bordo, mas teoricamente permite sprint infinito enquanto se alternar perto do fogo.
- **Severidade:** Baixa. **Recomendação:** atenuar o multiplicador de fogueira ou limitar o ganho durante sprint.

### GD-S02 — Vida máxima do Ancião é menor que a do Adulto

- **Sistema:** Progressão / Estágios de vida
- **Arquivo:** systems/survival.gd:7 (`LIFE_MAX_HP := [80, 95, 115, 100]`, `LIFE_MAX_STAMINA := [80, 100, 120, 95]`)
- **Descrição:** o Ancião tem 100 HP e 95 vigor, inferiores ao Adulto (115 HP, 120 vigor). É uma escolha de design (fragilidade da velhice), mas pode ser percebida como regressão pelo jogador após o esforço de envelhecer.
- **Severidade:** Baixa. **Recomendação:** manter se intencional, mas comunicar a compensação (ex.: bônus de sabores, confiança, ou desconto de custo de ações) claramente no Livro da Floresta.

### GD-S03 — Sem colisão física com decoração ao ar livre

- **Sistema:** Colisão / Física
- **Arquivo:** systems/placement.gd:438–440 (colisão sólida apenas quando `site_key in HOME_INDOOR`)
- **Descrição:** ao ar livre, árvores, arbustos, groves e estações colocadas não possuem collider; o ator atravessa decoração. Isso é consistente com um side-scroller clássico (solo + plataformas são o que importa), mas pode causar estranheza em comparação com o interior, que tem paredes e colisão.
- **Severidade:** Baixa. **Recomendação:** documentar como estilo intencional; considerar colliders rasos para árvores grandes se houver feedback de jogadores.

### GD-S04 — Tutorial exclusivamente passivo

- **Sistema:** Tutorial / Onboarding
- **Arquivo:** ui/journal.gd (INTRO_SLIDES, linhas 273–283), systems/village.gd (objetivo HUD `update_goal`)
- **Descrição:** o jogo ensina apenas por meio de 3 slides de prólogo e dicas contextuais no HUD (`update_goal`). Não há missão interativa que force o jogador a pular, cozinhar, pescar ou craftar com feedback guiado.
- **Severidade:** Média. **Recomendação:** adicionar um tutorial interativo curto nas primeiras ações (ex.: primeiro pulo na plataforma, primeiro craft na oficina, primeira pesca na vara), integrado às missões principais (q_first_fire, q_first_meal, q_first_tool já existem e podem servir de base).

### GD-S05 — Arco pode ser disparado sem alvo válido (gasta vigor)

- **Sistema:** Caça / Controles
- **Arquivo:** systems/village.gd:1394–1398 (`use_target` com tool 4 dispara em `last_dir` sem target) e systems/wildlife.gd:729–730 (mira inválida não consome, mas disparo com `last_dir` consome)
- **Descrição:** pressionar ataque com arco sem alvo próximo dispara a flecha na última direção e consome vigor, sem penalidade além do custo. Pode ser usado para "teste" de alcance, mas consome um recurso de sobrevivência.
- **Severidade:** Baixa. **Recomendação:** aceitável como treino; opcionalmente adicionar dica de mira quando não há alvo.

### GD-S06 — Poraquê só choque enquanto nada (swimming == true)

- **Sistema:** Fauna / Natação
- **Arquivo:** systems/wildlife.gd:647–653
- **Descrição:** o choque do Poraquê só se aplica quando `observer.get("swimming") == true`. Ficar apenas de molho na beirada (wading) não gera choque. Conforme design ("Evite nadar sobre ele"), mas a distinção wading vs. swimming pode não ficar clara para o jogador.
- **Severidade:** Baixa. **Recomendação:** esclarecer na dica de pesca/água ou no Livro da Floresta.

### GD-S07 — Sono/cama desabilitado no multijogador

- **Sistema:** Sobrevivência / Multijogador
- **Arquivo:** systems/village.gd:1432 (`if target == "bed" and not connected and not test_mode ...`)
- **Descrição:** a cama/rede e o envelhecimento por sono são desabilitados em sessões cooperativas. É uma limitação de projeto aceitável para P2P, mas deve estar clara na tela de sessão.
- **Severidade:** Baixa.

---

## 6. Análise de Equilíbrio e Progressão (números observados no código)

### 6.1 Movimentação e física
| Parâmetro | Valor | Fonte |
|---|---|---|
| Velocidade base (Criança/Jovem) | 195 px/s | village.gd:1842 |
| Velocidade base (Adulto) | 188 px/s | idem |
| Velocidade base (Ancião) | 174 px/s | idem |
| Multiplicador sprint | ×1,48 (~288 px/s) | village.gd:1778 |
| Dreno de vigor sprint | 7,5/s | village.gd:1833 |
| Exaustão sprint | ≤ 2,0 | village.gd:1828 |
| Recupera sprint | ≥ 18,0 | village.gd:1830 |
| Gravidade | 1280 px/s² | village.gd:1869 |
| Impulso de pulo | −535 px/s | village.gd:1874 |
| Altura máxima do pulo (estimada) | ~112 px | v²/2g |
| Coyote time | 0,10 s | village.gd:1851 |
| Jump buffer | 0,10 s | village.gd:1855 |
| Aceleração (chão/água) | 18 | village.gd:1859 |
| Aceleração (ar) | 10,5 | village.gd:1859 |
| Velocidade nado | ×0,68 da base | village.gd:1844 |
| Impulso sair da água | −440 px/s | village.gd:1866 |

**Comentário:** o pulo (~112 px) atinge apenas a primeira plataforma (108 px acima do chão). A cadeia de plataformas está desenhada como degraus (diferenças de ~90–110 px entre plataformas consecutivas), o que torna o platforming exigente mas viável; coyote time e jump buffer mitigam a precisão necessária.

### 6.2 Sobrevivência (metabolismo)
| Parâmetro | Valor | Fonte |
|---|---|---|
| Fome/s | 0,12 (criança) / 0,15 (outros) | survival.gd:1763 |
| Sede/s | 0,16 | survival.gd:1770 |
| Tempo 100 → 0 fome (criança) | ~833 s (~14 min) | calculado; confirmado em rules.gd:530 |
| Dreno HP abaixo de fome 0 | 0,6/s | survival.gd:1790 |
| Desmaio | HP ≤ 1 ou fome 0 | survival.gd:1789–1793 |
| Pós-desmaio | HP = 65% máx, fome = 45, vigor = 75% máx, limpa condições, perde item em mãos, avança até amanhecer | survival.gd:1609–1631 |
| Regen vigor (perto do fogo) | 7,7/s | survival.gd:1774 |
| Regen vigor (longe) | 2,2/s | idem |
| Regen HP se fome ≥ 65 e sem condições | 0,5/s (1,4/s perto do fogo) | survival.gd:1797 |

**Comentário:** curva de sobrevivência suave (~14 minutos de fome cheia até zero para a criança), compatível com sessões curtas. O desmaio é punitivo (perde item em mãos) mas restaurador, funcionando como "checkpoint de amanhecer".

### 6.3 Estágios de vida e envelhecimento
| Transição | Requisitos (ou dia absoluto) | Fonte |
|---|---|---|
| Criança → Jovem | livro encontrado + dia ≥ 4 + abrigo ≥ 1, OU dia ≥ 6 | survival.gd:1539 |
| Jovem → Adulto | dia ≥ 8 + abrigo ≥ 2 + 6 saberes, OU dia ≥ 14 | survival.gd:1541 |
| Adulto → Ancião | dia ≥ 13 + abrigo ≥ 3 + 10 saberes, OU dia 24 | survival.gd:1543 |
| HP por estágio | 80 / 95 / 115 / 100 | survival.gd:7 |
| Vigor por estágio | 80 / 100 / 120 / 95 | survival.gd:8 |
| Escala do sprite | 70 / 82 / 92 / 88 px | survival.gd:6 |

**Comentário:** envelhecimento é automático e não depende apenas de dias (abrigo e saberes aceleram), o que incentiva construção e exploração. O Ancião perde HP/vigor (fragilidade intencional — ver GD-S02).

### 6.4 Caça e pesca
| Parâmetro | Valor | Fonte |
|---|---|---|
| Custo arco | 6 vigor | wildlife.gd:66, survival.gd:1891 |
| Alcance arco (Nv 1/2/3) | 230 / 275 / 320 px | wildlife.gd:736 |
| Dano arco (criança/jovem/adulto/ancião) | 1 / 2 / 2 / 2 (+1 se nível caça ≥ 3) | wildlife.gd:762 |
| HP fauna hostil | Jararaca/Lacraia/Coral 1–2; Escorpião/Aranha 1; Sucuri/Jacaré 3; Onças/Jaguatirica 4 | wildlife.gd:21–51 |
| Caça hostil XP | 3 (+1 se descansado) | wildlife.gd:774 |
| Caça pacífica XP | 2 (+1 se descansado) | idem |
| Níveis de caça | 1 / 2 (≥7 XP) / 3 (≥18 XP) | survival.gd:1114 |
| Custo pesca vara | 6 vigor; duração 4 s − 0,55×(nível−1) | survival.gd:1892, 1919 |
| Custo pesca rede | 10 vigor; duração 5 s − 0,55×(nível−1); 2 peixes | idem |
| Modificadores duração | Cheia ×0,80; evento Cardume ×0,75 | survival.gd:1917–1918 |
| XP pesca | 1 normal / 3 especial ★ (+1 descansado) | survival.gd:1936 |
| Níveis de pesca | 1 / 2 (≥6 XP) / 3 (≥16 XP) | survival.gd:1120 |
| Dano Poraquê (nado) | −10 HP, −26 vigor | survival.gd:1589 |

**Comentário:** criança não consegue matar Onça-pintada (HP 4 vs dano 1, com mensagem de recuo). Arco exige progressão (nível de caça aumenta alcance e dano). Pesca recompesa paciência (fisgada ★) e nível de pesca.

### 6.5 Culinária
| Parâmetro | Valor | Fonte |
|---|---|---|
| Níveis de cozinha (XP) | 1 / 2 (≥3) / 3 (≥8) / 4 (≥15) / 5 (≥25) | survival.gd:353 |
| Multiplicador de tempo por nível | 1,0 → 0,76 (mínimo 0,65) | survival.gd:1134 |
| "No ponto ★" | tendir entre 25% e 94% do progresso | survival.gd:1861–1867 |
| Chance de ★ por nível de cozinha | 12% × (nível−1) se não tendido | survival.gd:2140 |
| Buff Vigor (Pamonha etc.) | −30% custo de vigor, duração 120 s (150 s especial) | survival.gd:355 |
| Buff Fortitude (Feijoada etc.) | −40% fome + regen HP, 140 s (180 s especial) | idem |
| Buff Agilidade (Tacacá etc.) | +14% velocidade, −35% sede, 120 s (150 s especial) | idem |
| Mesa comunitária | 3 porções, +25% duração do buff | survival.gd:2567 |

**Comentário:** cadeia de preparo profunda (ex.: Pé de moleque requer amendoim → torrado → rapadura → caldo de cana → açúcar). Bem balanceada para sessões longas; 20 pratos brasileiros cobrem variedade cultural.

### 6.6 Construção e progressão de abrigo
| Estágio | Nome | Custo (pontos) | Fonte |
|---|---|---|---|
| 0 | Casa em ruínas | — | survival.gd:137 |
| 1 | Estrutura escorada | 4 | SHELTER_COSTS:145 |
| 2 | Telhado remendado | 10 | idem |
| 3 | Paredes rebocadas | 16 | idem |
| 4 | Casa caiada | 24 | idem |
| 5 | Lar restaurado | 34 | idem |
| Ganhos por material | Lenha 1, Argila 2, Material de abrigo 3, Barbante 2, Pedra 3, Palha 2, Breu 3 | SHELTER_MAT_GAINS:146 |
| Bônus Descansado (sono) | abrigo ≥ 1; rested_until = tempo + 90 + 30×estágio | survival.gd:2600 |

**Comentário:** progressão linear e clara; abrigo ≥ 2 também abriga fogueira da chuva (sheltered, survival.gd:1737).

### 6.7 Confiança da aldeia e encomendas
| Nível | Pontos | Efeito |
|---|---|---|
| 0 | 0 | — |
| 1 | 2 | — |
| 2 | 5 | — |
| 3 | 9 | +1 bônus na primeira recompensa de troca (craftsman) |
| 4 | 14 | — |
| 5 | 20 | — |

**Fontes de confiança:** +1 erva curativa ao Pajé, +1 troca com Artesão, +2 encomenda diária (+1 bônus se nível ≥ 3).

---

## 7. O que funciona bem (pontos fortes)

1. **Progressão de vida completa:** 4 estágios com mudanças visuais, atributos e comportamento de fauna (detect_mult para ancião, child não mata onça).
2. **Sistemas de sobrevivência coesos:** fome/sede/vigor/HP com buffs de comida, desmaio com checkpoint de amanhecer, cura via Pajé e remédios.
3. **Culinária profunda e cultural:** 20 pratos brasileiros, 7 utensílios, 15 estações, cadeia de ingredientes, sistema de ★ e buffs temporários.
4. **Ecologia sazonal e climática:** Cheia/Vazante, chuva com aviso, apagamento de fogueira, breu como proteção, mosquito/febre no crepúsculo.
5. **Exploração e descoberta:** Livro da Floresta com avistamento estático (2 s), compêndio de 49 espécies, 3 zonas com transições suaves.
6. **Salvamento robusto:** slots múltiplos, escrita atômica, backup .bak, migração v15→v16, validação rigorosa (save.gd).
7. **Multijogador P2P:** até 4 jogadores, autoridade do servidor, interpolação, 5ª conexão recusada, testes de rede dedicados.
8. **HUD informativo:** 4 barras vitais, hotbar 9 slots (5 ferramentas + 4 usáveis), objetivo dinâmico, toasts de missão/conquista.
9. **Testes automatizados extensos:** rules.gd (auditoria completa), audit_play.gd (loop jogável), hunt.gd (caça), network.gd/reconnect.gd (multijogador), visual.gd (capturas), percurso.gd (performance 60 FPS alvo).

---

## 8. Recomendações de Design (priorizadas)

**Alta prioridade**
1. Corrigir GD-001 (breu atrai felinos à noite) — remove punição contrária ao propósito do item.
2. Adicionar i-frames + knockback após mordida (GD-004) — dá chance de reação ao jogador.
3. Revisar GD-003 (pesca com mãos livres sem feedback) — elimina atrito de controle na beira da água.
4. Adicionar tutorial interativo curto (GD-S04) — melhora retenção de novos jogadores.

**Média prioridade**
5. Avaliar GD-006 (câmera Y travada) — considerar deadzone vertical suave.
6. Decidir GD-002 (descarte destrói item) — adicionar drop físico ou esclarecer como lixeira.
7. Revisar GD-S01 (regen de vigor perto do fogo vs sprint) — balanceamento fino.

**Baixa prioridade**
8. Unificar/documentar receitas duplicadas (GD-007).
9. Aplicar ou remover MAX_STACK (GD-005).
10. Comunicar fraqueza do Ancião no Livro (GD-S02).

---

## 9. Testes de Validação Propostos

Para cada problema confirmado, um teste automatizado pode ser adicionado em tests/:

- **GD-001:** instanciar Wildlife, posicionar onça noturna, ator com "Resina de breu" em mãos a <105 px; rodar `tick` e assertar `ent.alert == false` e ausência de `target_vel` de perseguição.
- **GD-002:** chamar `drop_inventory_slot` com item; assertar se um nó de item existe no mundo (ou documentar destruição intencional).
- **GD-003:** com `tool_id == 0` sem rede, chamar `shore_method(1, 0)`; assertar retorno `""` e exibição de mensagem de bloqueio no HUD.
- **GD-004:** simular duas mordidas em <0,5 s; assertar que a segunda não aplica dano (janela de imunidade) e que há knockback afastado.
- **GD-005:** adicionar >999999 de um item; definir comportamento esperado (recusa com "mochila cheia" ou aceitação documentada).
- **GD-006:** posicionar ator em Y=362 e Y=560 com zoom 1,32; assertar que ambos estão dentro da janela de visualização.
- **GD-007:** comparar `recipes` (recipes.json) e `culinary.dish_recipes`; listar sobreposições com tempo/ingrediente divergentes.

Meta de performance (do percurso.gd): tempo médio de frame ≤ 16,67 ms, P99 ≤ 16,67 ms, zero frames acima de 25 ms (alvo 60 FPS).

---

## 10. Conclusão

Roots of Time v1.0.31 apresenta um design de sobrevivência Amazoniana maduro, com mecânicas internas consistentes, progressão de vida bem definida, ecologia sazonal, culinária profunda e salvamento confiável. Os problemas mais críticos são de clareza de interação (breu atraindo predadores, pesca sem feedback, ausência de i-frames) e de rigidez de câmera, nenhum deles comprometendo a jogabilidade base, mas todos passíveis de correção direcionada que elevaria significativamente a experiência do jogador. O projeto está bem posicionado para a versão 1.0 com os ajustes listados acima.

---

**Assinatura:** Agente Game Designer — Roots of Time  
**Data:** 08/12/2026  
**Versão do projeto analisada:** 1.0.31 (project.godot: config/version)