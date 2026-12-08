# Relatório de Revisão Crítica: Roots of Time

**Projeto**: Roots of Time - Jogo 2D de sobrevivência com tema amazônico brasileiro
**Engine**: Godot
**Versão do Project**: 1.0.31
**Data da Revisão**: 2026-12-08

---

## 1. Código-fonte, Arquitetura e Desempenho

### Problemas Encontrados

#### 1.1 Estrutura de Estado Monolítica (`survival.gd`)
- **Severidade**: Alta
- **Problema**: O estado do jogo está concentrado em uma única classe `Survival` (extende `RefCounted`) com mais de 1000 linhas e diversos `const` globais. Isso cria acoplamento rígido entre sistemas que poderiam ser independentes.
- **Arquivos envolvidos**: `systems/survival.gd`
- **Solução proposta**: Refatorar para usar um padrão de componente ou gerenciador de estado. Dividir grandes dicionários de configuração em arquivos separados ou recursos Godot (.tres). O const `TOOL_CRAFT_STEPS`, `RAW_FOODS`, `MEAL_VALUES` poderiam ser recursos externos.

#### 1.2 Problemas de Serialização e Versão (`save.gd`)
- **Severidade**: Alta
- **Problema**: A função `valid()` verifica tipos de dados, mas a função `recover()` tem lógica de migração perigosa (linhas 130-134) que apaga dados específicos (`crafted_utensils` contendo "utensil_iron_pot") sem aviso. A alteração de `placed_stations` remove itens `engenho_` (linha 126-127) que poderiam ser construções válidas do jogador.
- **Arquivos envolvidos**: `systems/save.gd`
- **Solução proposta**: Implementar migrações versionadas explícitas em vez de remoção cega. Adicionar logs de migração. Separar dados de versões anteriores em funções de migração dedicadas.

#### 1.3 Global State Diffuse (`village.gd`)
- **Severidade**: Média
- **Problema**: Muitas variáveis globais de estado (`actors`, `directions`, `sprint_exhausted`, etc.) espalhadas pela classe `village.gd` em vez de serem encapsuladas em objetos dedicados.
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Criar classes `PlayerManager`, `NPCManager`, `QuestManager` para responsabilizar cada domínio.

#### 1.4 Performance: Busca O(N) em loops de jogo (`wildlife.gd`)
- **Severidade**: Média
- **Problema**: A função `tick()` possui loops aninhados sobre `entities` e `actors` sem otimização espacial (A* grid existe mas não é consistentemente usado para detecção de vizinhança). A detecção de observação do livro (linhas 521-535) itera sobre todos os atores para cada entidade.
- **Arquivos envolvidos**: `systems/wildlife.gd`
- **Solução proposta**: Utilizar os grids A* já construídos (`paths.gd`) para limitar a vizinhança. Implementar spatial partitioning ou bucketing para reduzção de complexidade de O(N²) para O(N log N).

#### 1.5 Magic Numbers e Constantes Desorganizadas
- **Severidade**: Baixa
- **Problema**: Muitos valores "mágicos" espalhados ao invés de constantes centralizadas. Ex: `FLEE_DISTANCE := 135.0`, `DROP_REACH := 58.0`, `BOAR_QUIET_TIME := 1.4` poderiam ser agrupados por categoria.
- **Arquivos envolvidos**: `systems/wildlife.gd`, `systems/survival.gd`
- **Solução proposta**: Agrupar constantes por categoria (comportamento, física, itens) e usar `export` para tuning via editor.

---

## 2. Mecânicas, Jogabilidade, Física e Colisões

### Problemas Encontrados

#### 2.1 Física de Movimento do Jogador inconsistente (`actor.gd`)
- **Severidade**: Alta
- **Problema**: A física do personagem tem comportamentos contraditórios:
  - Linha 104: `var speed_len := motion.length() if swimming else horiz_speed` - usa `horiz_speed` (abs do eixo X) quando nadando, mas `motion.length()` quando não nadando
  - Linha 106: `sprinting := horiz_speed > 215.0 and not swimming` - limite de sprint baseado apenas no eixo X, ignorando movimento Y
  - Linha 180-183: Crouch/airborne calculation que modifica `figure.scale` baseada em `-motion.y / 520.0` - valor arbitrário que pode causar proporções estranhas
- **Arquivos envolvidos**: `systems/actor.gd`
- **Solução proposta**: Unificar o cálculo de velocidade. Usar `motion.length()` consistente em todos os estados. Documentar o significado de cada variável de movimento. Permitir configuração do limite de sprint via editor.

#### 2.2 Lógica de Natação Confusa (`actor.gd`)
- **Severidade**: Média
- **Problema**: O estado `swimming` é verificado em múltiplos lugares com lógica inconsistente:
  - Linha 104: `speed_len` defined differently based on swimming
  - Linha 203-218: Blocos de natação com transformações de posição e material de shader
  - Linha 287: `cargo.visible` condicional que exclui `fishing_active` e `swimming` - impede carregar itens enquanto pesca/nada
- **Arquivos envolvidos**: `systems/actor.gd`
- **Solução proposta**: Implementar um estado machine explícita para `movement_state` { walking, swimming, wading, airborne } com transições explícitas. Refatorar condições `if swimming` em método dedicado.

#### 2.3 Mecânica de Pescaria (`actor.gd` + `wildlife.gd`)
- **Severidade**: Baixa
- **Problema**: A pesca tem múltiplos estados ativos (`fishing_active`, `fishing_biting`) que podem ficar desincronizados. O `fishing_biting` pode ser true sem `fishing_active` estar verdadeiramente ativa em todos os contextos.
- **Arquivos envolvidos**: `systems/actor.gd`, `systems/wildlife.gd`
- **Solução proposta**: Usar enum para estado da pesca: `Idle, Casting, Biting, Reeling`. Adicionar validação de estado antes de permitir ações.

#### 2.4 Sistema de Colisão de Água (`placement.gd`)
- **Severidade**: Média
- **Problema**: A função `in_water()` (linha 542-549) verifica `inside_building("home", pos)` primeiro, mas `inside_building` apenas verifica `HOME_FLOOR_RECT`. Isso significa que o jogador pode estar em áreas da casa que não são "dentro" properamente e ser considerado em água.
- **Arquivos envolvidos**: `systems/placement.gd`
- **Solução proposta**: Refatorar `inside_building` para receber parâmetros mais específicos ou criar `is_indoor_zone()` mais granulado. Validar casos extremos onde pos.y ≈ GROUND_Y mas x está dentro do retângulo da casa.

#### 2.5 Lógica de Colisão de Javali (`wildlife.gd`)
- **Severidade**: Baixa
- **Problema**: A função `boar_velocity()` tem múltiplos caminhos de retorno e lógica de "mud_wait" que pode causar comportamentos inesperados de javali travando ou se movendo erraticamente quando o jogador se aproxima.
- **Arquivos envolvidos**: `systems/wildlife.gd`
- **Solução proposta**: Simplificar o fluxo com early returns consistentes. Adicionar debug logging para rastrear o valor de `quiet_for` e `mud_wait`. Considerar timeout máximo para estados de flecha.

---

## 3. Cenários, Personagens, Animações e Proporções

### Problemas Encontrados

#### 3.1 Proporções de Personagem Variáveis (`actor.gd`)
- **Severidade**: Alta
- **Problema**: O cálculo de proporções usa `LIFE_SCALES` que variam por estágio de vida, mas a aplicação é inconsistente:
  - Linha 77-78: `st_idx := clampi(life_stage, 0, Survival.LIFE_SCALES.size() - 1)` seguido de `target_h := Survival.LIFE_SCALES[st_idx]`
  - Linha 79: `ratio := target_h / 92.0` - hardcoded divisor 92.0 que é o valor do adulto, então a ratio é 1.0 para adulto mas < 1 para outras fases
  - Linha 177: `base_scale_y := target_h / maxf(1.0, float(figure.texture.get_height()))` - depende da textura atual carregada
  - Isso resulta em proporções que dependem da ordem de carregamento de texturas, não apenas do estágio de vida.
- **Arquivos envolvidos**: `systems/actor.gd`
- **Solução proposta**: Fixar a altura base como referência única. Usar `target_h` consistentemente em todos os cálculos de escala. Separar a lógica de escala da textura atual.

#### 3.2 Animação Frame Dependente de Ordem (`wildlife.gd`)
- **Severidade**: Média
- **Problema**: A animação de fauna usa `anim_phase` que é incrementado baseada na velocidade (`ent.anim_phase += vel.length() * dt * factor`). Quando um animal para temporariamente (ex: ao ficar em observação), o phase não é congelado corretamente, resultando em "pulo" de animação quando o movimento reinicia.
- **Arquivos envolvidos**: `systems/wildlife.gd` (linhas 616-617)
- **Solução proposta**: Guardar o `anim_phase` base quando o velocidade se aproxima de zero. Usar `fposmod` para garantir que o phase fique em [0, 1] range consistentemente.

#### 3.3 Shadow Shadow Desproporcional (`art.gd`)
- **Severidade**: Baixa
- **Problema**: A função `ground_shadow()` (linha 88-93) usa fatores fixos `width * 1.38` e `depth * 0.88` que podem criar sombras estranhas para personagens de tamanhos muito diferentes (ancião vs criança).
- **Arquivos envolvidos**: `systems/art.gd`
- **Solução proposta**: Passar a ratio de escala como parâmetro ou calcular baseada na escala atual do sprite. `shade.scale = Vector2(width * 1.38 * ratio, depth * 0.88 * ratio) / shade.texture.get_size()`

#### 3.4 Variedade Limitada de Animações de Fauna (`wildlife.gd`)
- **Severidade**: Baixa
- **Problema**: O dicionário `ANIM_FRAMES` tem apenas 6 espécies com frames limitados (4 frames cada). Espécies maiores como Onça-pintada, Sucuri têm menos frames relativos ao seu tamanho e complexidade de movimento.
- **Arquivos envolvidos**: `systems/wildlife.gd` (linhas 7-14)
- **Solução proposta**: Adicionar mais frames de animação ou implementar interpolação suave entre frames. Considerar animações procedurais para espécies complexas.

---

## 4. Interface, Controles e Experiência do Jogador

### Problemas Encontrados

#### 4.1 Mapeamento de Teclas Confuso (`village.gd`)
- **Severidade**: Média
- **Problema**: O `interact_key` pode ser remapeado através de configurações (linha 430), mas o código de input em `_input()` (linhas 714-807) tem lógica complexa aninhada que mistura input de placement, inventory, chat e movimento. O bloco final `elif event.keycode >= KEY_1 and event.keycode < KEY_1 + hud.slot_order.size()` (linha 790) depende de `hud.slot_order` que pode mudar dinamicamente.
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Implementar system de ações por nome ("interact", "inventory", "craft") em vez de codes de tecla diretos. Validar que `slot_order` não está vazio antes de indexar.

#### 4.2 Estado de Colocação Ambíguo (`village.gd`)
- **Severidade**: Alta
- **Problema**: O modo de colocação (`placement_active`) tem estado fragmentado com múltiplas flags: `placement_flip`, `placement_dragging`, `placement_spot_key`, `placement_kind`. O método `confirm_placement_mode()` (linha 1120) valida `land.can_place_world_object()` mas não verifica se o jogador tem recursos suficientes no inventário antes de consumir - a verificação acontece em `enter_placement_mode()` mas pode ser bypassada.
- **Arquivos envolvidos**: `systems/village.gd`, `systems/survival.gd`
- **Solução proposta**: Implementar pattern "validate-then-commit" onde todos os checks são refeitos no confirm. Adicionar assert ou error logging se recursos são consumidos sem validação prévia.

#### 4.3 Feedback Visual Insuficiente (`village.gd`)
- **Severidade**: Baixa
- **Problema**: Muitas ações silenciosas - `perform_consume()`, `drop_inventory_slot()`, `craft_utensil()` - não fornecem feedback visual consistente além do `hud.status()`. O feedback de sucesso/falha deveria incluir animações ou partículas temporárias.
- **Arquivos envolvidos**: `systems/village.gd`, `systems/survival.gd`
- **Solução proposta**: Adicioner `spawn_float_text()` para mensagens de sucesso. Implementar `hud.feedback()` system with type (info, success, error, warning).

#### 4.4 Zona de Interação Little-Clear (`village.gd`)
- **Severidade**: Baixa
- **Problema**: A detecção de interação (linhas 854-886) usa `nearest()` que retorna o âncora mais próxima mas não considera a direção olhando do jogador. O jogador pode estar visualmente próximo mas de costas para o objeto e ainda assim interagir.
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Adicionar verificação de ângulo de visão ou distância máxima de interação configurável. Considerar a rotação do jogador na hora de determinar elegibilidade de interação.

---

## 5. Sobrevivência, Culinária, Construção, Fauna e Progressão

### Problemas Encontrados

#### 5.1 Sistema de Fome/Hidratação Desbalanceado (`survival.gd`)
- **Severidade**: Alta
- **Problema**: O sistema de vitais tem taxas desbalanceadas:
  - `LIFE_MAX_HP := [80, 95, 115, 100]` - Ancião tem menos HP que Jovem, ilógico
  - `LIFE_MAX_STAMINA := [80, 100, 120, 95]` - Ancião tem menos stamina que Adulto
  - A taxa de drenagem não considera o nível do jogador ou buffs ativos de forma consistente
  - A fome/thirst drenagem é fixa independentemente da atividade (corrida vs ficar parado)
- **Arquivos envolvidos**: `systems/survival.gd` (linhas 5-8)
- **Solução proposta**: Implementar taxa base + multiplicador por atividade. Corrigir a progressão de HP/Stamina por estágio de vida (Ancião deveria ter HP maior ou igual ao Adulto).

#### 5.2 Receitas Culinárias Incompletas (`survival.gd`)
- **Severidade**: Média
- **Problema**: O dicionário `MEAL_VALUES` tem 59 receitas listadas, mas muitas têm valores nutricionais duplicados ou pouco variados. O `BLENDS` (linhas 130-135) só tem 4 combinações, limitando a criatividade culinária. O `INGREDIENT_ALIASES` (linhas 156-160) tem "Carne de caça" abrindo para "Carne suína" que pode causar confusão com fauna real vs imaginária.
- **Arquivos envolvidos**: `systems/survival.gd`
- **Solução proposta**: Expandir `BLENDS` com mais combinações plausíveis amazônicas. Revisar `MEAL_VALUES` para ter mais variação por tipo de ingrediente. Separar "Carne de caça" de "Carne suína" no aliases.

#### 5.3 Progressão de Ferramentas Limitada (`survival.gd`)
- **Severidade**: Baixa
- **Problema**: `TOOL_CRAFT_STEPS` tem apenas 3 ferramentas (Cuia, Vara de Pesca, Arco). Não há ferramentas de nível médio/avançado além do arco. O `TOOL_NAMES` (linha 14) tem ID 2 ("Cuia amazônica") reservado para "mudas nativas" segundo comentário, mas a progressão pularia esse ID.
- **Arquivos envolvidos**: `systems/survival.gd` (linhas 14-26)
- **Solução proposta**: Adicionar mais 2-3 ferramentas (Tipiti, Facão, Cutelo). Migrar o ID 2 para uma ferramenta real ou remover o comentário de reserva se não for mais necessário.

#### 5.4 Sistema de Bosques/Grovies (`survival.gd`)
- **Severidade**: Baixa
- **Problema**: `GROVES` e `GROVE_INTERVAL` têm 5 tipos de árvores com tempos de reaparecimento (24-32 dias). Mas o `groves` state inicializa como vazio (survival.gd linha 598) e só é preenchido durante `build()` do village. Não há garantia de que todos os tipos de grove são plantados.
- **Arquivos envolvidos**: `systems/survival.gd`, `systems/village.gd`
- **Solução proposta**: Garantir que `groves` seja inicializado com todos os tipos em `_init()`. Validar que cada grove tem intervalo razoável. Adicionar verificação de "todas as árvores mortas" condição de game over alternativa.

#### 5.5 Mecânica de Envelhecimento (`survival.gd` + `village.gd`)
- **Severidade**: Baixa
- **Problema**: `age_stage` varia de 0-3 (Criança, Jovem, Adulto, Ancião) mas a mecânica de progressão não está clara em como esse estágio afeta gameplay beyond scaling de proporções. Não há meccanics de "fadiga" ou limitações relacionadas à idade além da redução de stamina máxima.
- **Arquivos envolvidos**: `systems/survival.gd` (linhas 5-6), `systems/village.gd`
- **Solução proposta**: Documentar efeitos de cada estágio de vida. Considerar bônus/penalties: Criança - menor fome mas menor resistência, Ancião - mais sabedoria (bônus lore) mas maior consumo de recursos.

---

## 6. Multiplayer, Sincronização e Persistência

### Problemas Encontrados

#### 6.1 Estado de Sincronização Parcial (`village.gd`)
- **Severidade**: Alta
- **Problema**: O multiplayer usa RPCs confiáveis mas o estado crítico não é totalmente sincronizado:
  - `farm.state` é o "authority" mas clientes têm acesso leitura/escrita através de RPCs
  - `hunting_drops` é sincronizado mas `placed_stations` e `campfires` têm lógica de sync `_sync_dynamic_objects()` que pode ficar desatualizada se RPCs falharem
  - A função `advance_remote()` (wildlife.gd linha 934-946) prevê movimento remoto mas apenas para javali, não para outras entidades
- **Arquivos envolvidos**: `systems/village.gd`, `systems/wildlife.gd`, `systems/save.gd`
- **Solução proposta**: Implementar system de "state reconciliation" onde o servidor valida e corrige estado do cliente periodicamente. Adicionar checksum de estado em cada pacote RPC. Garantir que todas as mudanças de estado críticas passem pelo servidor.

#### 6.2 Problemas de Descoberta de Book (`wildlife.gd`)
- **Severidade**: Média
- **Problema**: O sistema de "book discovery" (linhas 521-535 e 625-642) tem condições de observação complexas que podem causar comportamentos inconsistentes entre servidor e cliente:
  - `survival.state.book_found` é verificado mas pode ser verdade no servidor e falso no cliente atrasado
  - A detecção usa `observer.velocity.length() > 5.0` para determinar se pode observar - mas isso client-side pode estar desatualizado
  - O `discover()` método pode ser chamado duplicadamente em frames diferentes
- **Arquivos envolvidos**: `systems/wildlife.gd`
- **Solução proposta**: Centralizar toda a lógica de descoberta no servidor. Clientes só relatam observações, servidor decide se marca como descoberto. Implementar debounce de calls `discover()` para evitar chamadas múltiplas.

#### 6.3 Sincronização de Pescaria (`village.gd`)
- **Severidade**: Baixa
- **Problema**: A pesca multiplayer (`shore_method`, `fish_from_shore`) usa RPCs mas o estado `fishing_active`/`fishing_biting` no `actor.gd` é local. Não há garantia de que o biting state está sincronizado entre jogadores.
- **Arquivos envolvidos**: `systems/village.gd`, `systems/actor.gd`
- **Solução proposta**: Mover controle de estado de pesca para o servidor. RPCs para iniciar/terminar pesca, não para estado interno do actor. Sincronizar apenas resultados (peixe capturado, bite event).

#### 6.4 Persistência de Estado Incompleta (`save.gd`)
- **Severidade**: Alta
- **Problema**: A função `write()` (linha 167-217) tem vários gaps:
  - Não salva `quests_completed` estado completo (only tracks names strings)
  - `book` array é salvo mas `book_found` flag é derivado - risco de inconsistência
  - `crafted_utensils` é duplicado(true) mas itens dentro podem ter estado mutável não profundo
  - A migração de versão (linhas 130-134) remove `stove` e injeta `st_panela_casa` - se o jogador tinha ambos, perde o stove
- **Arquivos envolvidos**: `systems/save.gd`
- **Solução proposta**: Implementar backup automático antes de escrever. Salvar `book_found` explicitamente. Fazer migração ser "additive" em vez de removativa. Adicionar validação pós-gravação lendo o save gravado e comparando com estado esperado.

#### 6.5 Consistência de Zonas Multiplayer (`paths.gd`)
- **Severidade**: Baixa
- **Problema**: A função `zone_for_point()` (linha 509-516) define "home" como primeira prioridade, mas em multiplayer com múltiplos jogadores em casas diferentes, o zone assignment pode ser incorreto para jogadores não-anfitrião.
- **Arquivos envolvidos**: `systems/placement.gd`, `systems/village.gd`
- **Solução proposta**: Considerar `multiplayer.get_unique_id()` na determinação de zona. Ou usar zona baseada na posição relativa ao spawn do jogador.

---

## 7. Áudio, Iluminação, Clima e Efeitos Visuais

### Problemas Encontrados

#### 7.1 Transições de Tempo Climático Abruptas (`weather.gd`)
- **Severidade**: Baixa
- **Problema**: As funções estáticas de weather calculam estado baseado apenas no `time` corrente sem suavização. `is_night()`, `raining()`, `season_name()` mudam instantaneamente quando o tempo atinge o limiar. Isso pode causar transições visuais repentinas se o `time` for atualizado em passos grandes.
- **Arquivos envolvidos**: `systems/weather.gd`
- **Solução proposta**: Adicionar parâmetro `smooth` às funções ou implementar transição baseada no `minute_of_day` com interpolação entre estados vizinhos.

#### 7.2 Sistema de Clima Isolado (`ambience.gd` + `village.gd`)
- **Severidade**: Média
- **Problema**: O `update_mood()` em `ambience.gd` (linha 170) tem lógica complexa para volume/pitch por zona e época, mas é chamado separadamente do loop de jogo principal. Não há garantia de que o `season_idx` passado corresponde ao cálculo real em `weather.gd`. O `zone_id` parâmetro pode ficar desatualizado se o jogador mudar de zona entre frames.
- **Arquivos envolvidos**: `systems/ambience.gd`, `systems/weather.gd`, `systems/village.gd`
- **Solução proposta**: Ter `ambience.gd` calcular seu próprio `season_idx` e `is_night` baseado no `time` próprio ou recebido como parâmetro único consistente. Passar `survival.state.time` em vez de flags derivadas.

#### 7.3 Iluminação Interna Inconsistente (`placement.gd`)
- **Severidade**: Baixa
- **Problema**: A luz interna da casa (`indoor_light_shaft` em village.gd linha 1023-1024) só é visível quando `not v_night and not Weather.raining(now)`. Mas a fogueira interna proporciona luz que não é simulada - apenas o `cabin_lantern_glow` (linha 1025-1026) que depende de `shelter_stage >= 4`. Isso cria iluminação inconsistente: casas de estágio 1-3 ficam escuras mesmo durante o dia se chovendo.
- **Arquivos envolvidos**: `systems/village.gd`, `systems/placement.gd`
- **Solução proposta**: Implementar sistema de iluminação global que considere todas as fontes ativas (fogueiras próximas, lanternas, hora do dia). Unificar a lógica de "é dia/night" entre sistemas.

#### 7.4 Efeitos Visuais de Partículas Desempenho (`ambience.gd`)
- **Severidade**: Baixa
- **Problema**: O `_build_day_forest()` e outras funções de áudio/partículas criam dados de áudio massivos (240 samples * 2 channels * 4 segundos = 1920 bytes por loop). Com 5 loops rodando simultaneamente mais o sistema de partículas ambientais do `wildlife.gd`, pode impactar performance em dispositivos de baixo alcance.
- **Arquivos envolvidos**: `systems/ambience.gd`, `systems/wildlife.gd`
- **Solução proposta**: Implementar level-of-detail para ambientes baseados na distância do jogador. Reduzir a taxa de amostragem quando o jogo está em segundo plano. Considerar pré-computar loops de áudio em vez de gerar proceduralmente a cada sessão.

#### 7.5 Fade/Sleep Transições (`village.gd`)
- **Severidade**: Baixa
- **Problemo**: A função `play_zone_transition()` (linha 1321-1331) usa `hud.fade_sleep()` com tempos fixos (0.75s + 0.16s etc.). Se o lag do jogo causar frame drops, a transição pode ficar aparente ou o `sleeping_busy` flag pode impedir outras ações pelo tempo errado.
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Usar `await get_tree().create_timer(duration).timeout` em vez de depender de `hud.fade_sleep()` timing. Verificar se o timer realmente completou antes de prosseguir.

---

## 8. Bugs, Segurança, Testes e Documentação

### Problemas Encontrados

#### 8.1 Potential Save Corruption (`save.gd`)
- **Severidade**: Alta
- **Problema**: A função `write()` (linha 212-216) faz cópia de backup apenas se o arquivo anterior existir e for válido:
  ```gdscript
  if dir.file_exists(base):
      var prev := FileAccess.open(path, FileAccess.READ)
      if prev and valid(prev.get_var(false), survival.state):
          if DirAccess.copy_absolute(path, path + ".bak") != OK: return false
  ```
  Se o jogo travar entre o write do `.tmp` e o rename final, o save original pode ser perdido sem backup válido. O padrão `base + ".bak"` pode sobrescrever um backup existente anterior sem aviso.
- **Arquivos envolvidos**: `systems/save.gd`
- **Solução proposta**: Implementar sistema de rotação de backup (mantener até 3 versões). Salvar `.tmp` para `.bak` apenas se o `.tmp` for válido. Adicionar verificação de integridade (checksum) após cada save.

#### 8.2 Input Validation Deficiente (`village.gd`)
- **Severidade**: Média
- **Problema**: Muitas funções RPC não validam parâmetros adequadamente antes de usar. Ex: `perform_hunt()` (linha 1006) verifica `farm.has_tool(4)` mas não verifica se `aim` é um vetor finito ou se o jogador está em estado válido para atirar (atropelado, nadando, etc.). O `_input()` tem múltiplos `get_viewport().set_input_as_handled()` que podem mascarar eventos importantes.
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Implementar validação de entrada no início de cada função RPC/exposed. Adicionar `WARN` ou `DEBUG` logs quando inputs inválidos são recebidos. Revisar todos os `set_input_as_handled()` para garantir que não estão suprimindo eventos críticos.

#### 8.3 Race Conditions em Estado Multiplayer (`village.gd`)
- **Severidade**: Alta
- **Problema**: O flag `dirty = true` é setado em múltiplas funções RPC mas não há garantia de ordem de execução. Sequência como `request_consume()` → `perform_consume()` → `feedback()` pode ser reorderada pela pilha RPC do Godot, resultando em estado visual inconsistente (item consumido mas HUD não atualizado, ou vice-versa).
- **Arquivos envolvidos**: `systems/village.gd`
- **Solução proposta**: Implementar system de comando queue onde RPCs são serializados por peer. Usar `rpc_order` ou timestamps para garantir ordem de execução. Considerar `call_deferred()` para updates de estado que podem ser batched.

#### 8.4 Magic Numbers em Condições de Jogo (`wildlife.gd`)
- **Severidade**: Baixa
- **Problema**: Múltiplos valores limite "mágicos" sem explicação:
  - `FLEE_DISTANCE := 135.0` (linha 63) - distância em que animais fogem
  - `OBSERVATION_DISTANCE := 210.0` (linha 62) - distância máxima de observação do livro
  - `DROP_REACH := 58.0` (linha 65) - alcance para recolher caça
  - Todos usados sem constante nomeada significando "unidade de quê?" (pixels? world units?)
- **Arquivos envolvidos**: `systems/wildlife.gd`
- **Solução proposta**: Adicionar comentários explicando a unidade de medida e contexto. Agrupar todas as constantes de gameplay em um arquivo de definição ou sección do project.godot.

#### 8.5 Testes Automatizados Ausentes
- **Severidade**: Média
- **Problema**: O projeto tem directory `tests/` com 10 arquivos `.gd` mas a maior parte contém código de teste manual ou específicas para debugging, não testes automatizados de regressão. Não há testes que validem:
  - Consumo de ingredientes vs receitas conhecidas
  - Integridade de save após múltiplas sessões
  - Comportamento de fauna em diferentes estações/horas
  - Sincronização multiplayer de estados críticos
- **Arquivos envolvidos**: `systems/tests/*.gd`
- **Solução proposta**: Implementar suite de testes automatizados usando framework Godot test. Cobrir cenários críticos: save load cycle, resource consumption validation, multiplayer state consistency, boundary conditions para clima/sobrevivência.

#### 8.6 Documentação de API Insuficiente
- **Severidade**: Baixa
- **Problema**: A maioria das funções públicas não tem docstrings comentando:
  - Parâmetros esperados e tipos
  - Valores de retorno e significado
  - Efeitos colaterais (state mutations)
  - Exceções lançadas
  Apenas `survival.gd` tem alguns comentários no topo de const blocks, mas funções como `consume_ingredients()`, `has_ingredients()`, `discover()` não documentam comportamentos edge-case.
- **Arquivos envolvidos**: Todos os arquivos `.gd`
- **Solução proposta**: Implementar docstrings consistentes usando formato Godot. Gerar documentação automática via ferramentas externas. Criar README com overview do sistema e guia de modding.

---

## Resumo Geral

### Prioridades Críticas (corrigir imediatamente)
1. **Integridade de Save/Load** - Risco de corrupção de progressão do jogador
2. **Sincronização Multiplayer** - Estado inconsistente entre cliente e servidor
3. **Migração de Versão** - Remoção cega de dados em `recover()`
4. **Proporções do Personagem** - Dependência de textura em vez de estágio de vida

### Prioridades Médias (planejar na próxima sprint)
5. **Balanceamento de Vitais** - Taxas de fome/sede desproporcionais
6. **Lógica de Colisão Água/Casa** - Comportamento inesperado em bordas
7. **Feedback Visual** - Ausência de confirmações de ação
8. **Otimização de Loops** - Complexidade O(N²) em detecção de entidades

### Prioridades Baixas (melhorias de longo prazo)
9. **Expansão de Conteúdo** - Mais receitas, animações, fauna
10. **Polimento UI/UX** - Estados ambíguos, feedback inconsistente
11. **Documentação** - API docs, tutoriais, guias
12. **Testes Automatizados** - Cobertura de regressão

---

**Fim do Relatório**