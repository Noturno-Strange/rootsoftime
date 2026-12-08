# Relatório de Arquitetura: Roots of Time

**Projeto**: Roots of Time - Jogo 2D de sobrevivência com tema amazônico brasileiro  
**Engine**: Godot 4 (configurado como versão 1.0.31)  
**Papel**: ARQUITETO do projeto - foco em arquitetura geral, fluxos de dados, escalabilidade, design de sistemas e estruturas de dados

---

## 1. Código-fonte, Arquitetura e Desempenho

### Visão Geral da Arquitetura

O projeto adota uma arquitetura modular baseada em **RefCounted** e **Node2D** como padrões base. O fluxo de dados principal gira em torno de um objeto `Survival` (sistemas/survival.gd) que mantém o estado global do jogador em um dicionário `state`, servindo como fonte única de verdade para:

- Vitals (HP, fome, sede, stamina)
- Inventário e barra de itens usáveis
- Progressão (XP, nível, ferramentas desbloqueadas)
- Questas e conquistas
- Buffs e estados de status

### Fluxo de Dados Principais

1. **Survival.gd** - Motor de sobrevivência central com ~1000 linhas
   - Gerencia estado global (`state: Dictionary`)
   - Funções de inventário (`add_item`, `consume_slot`, `sort_inventory`)
   - Sistemas de crafting, cozimento e reforma de abrigo
   - Controle de vitais e buffs
   - Progressão e avaliação de metas

2. **Actor.gd** - Comportamento do personagem (CharacterBody2D)
   - Animação, renderização e estado visual
   - Input handling implicitamente através de `activity` e `action_time`
   - Sistema de natação, mergulho e estados de terreno
   - Controle de itens segurados e ferramentas

3. **Wildlife.gd** - Fauna e ecologia
   - Gerenciamento de entidades ambientais (`entities: Array[Dictionary]`)
   - IA de patrulha, aggro e fuga
   - Sistema de colisão e detecção de jogador
   - Drop de carne e sincronização

4. **Weather.gd** - Sistema climático
   - Simulação de estações (Cheia/Vazante)
   - Janelas de chuva baseadas em tempo do dia
   - Ciclo dia/noite e efeitos ambientais

5. **Village.gd** - Nó raiz da vila
   - Multiplayer via ENet (até 4 jogadores)
   - Placement de estruturas e estações culinárias
   - Gestão de zona e transição entre regiões
   - Interface HUD e eventos RPC

### Problemas de Arquitetura Encontrados

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **Estado global mutável sem proteção** | Alta | `systems/survival.gd` | O dicionário `state` é modificado diretamente em múltiplos pontos sem validação consistente. O método `ensure_peer` adiciona vitais padrão, mas não há garantia de consistência entre clientes em multiplayer. | Recomendado encapsular o estado com métodos de acesso controlados e usar RPCs para sincronização em vez de depender de dicionário mutable direto. |
| **Código disperso em sistemas** | Média | Múltiplos arquivos `.gd` | Lógica de inventário está em `survival.gd`, mas manipulação de HUD e input está em `village.gd`. Funções de crafting e consumos estão fragmentadas. | Sugere-se criar um módulo de "Game Systems" centralizado com interfaces claras entre gameplay e presentation. |
| **Múltiplas responsabilidades em Actor.gd** | Alta | `systems/actor.gd` | O personagem lida com animação, física, UI (itens segurados), condições de estado (veneno, ferido, doente) e até effects visuais (brilho). Isso torna difícil isolar lógica de animação da lógica de gameplay. | Separar em `ActorAnimation` (apenas visual) e `ActorBody` (física/colisão/estado). |
| **Performance: busy loops em Wildlife.tick** | Média | `systems/wildlife.gd` | O método `tick()` itera sobre todas as entidades (`entities.size()`) verificando observação, aggro, movimento para cada frame. Com muitas entidades ativas, isso pode impactar FPS. | Implementar zona espacial (spatial partition) ou cooldowns mais agressivos para verificação de observação. |
| **Sincronização multiplayer inconsistente** | Alta | `systems/village.gd` + `systems/survival.gd` | O estado é sincronizado via RPCs, mas há `dirty = true` flags manuais que podem ficar desalinhadas. O método `serialize_net` tem lógica condicional complexa baseada em `entities[idx]` indices que podem mudar entre clientes. | Implementar sistema de snapshots consistentes com IDs de entidade estáveis e validação do lado do cliente. |

---

## 2. Mecânicas, Jogabilidade, Física e Colisões

### Sistema de Vitals e Sobrevivência

O sistema de vitals (`survival.gd:535-536`) segue uma estrutura simples:
```gd
func _default_vitals() -> Dictionary:
    return {"hp": 80.0, "hunger": 100.0, "thirst": 85.0, "stamina": 80.0, "poison": 0.0, "wound": 0.0, "illness": 0.0}
```

#### Mecânicas Principais Encontradas

| Mecânica | Arquivo | Descrição |
|----------|---------|-----------|
| **Fome e Sede** | `survival.gd` | `hunger` decai com o tempo (não explicitamente mostrado neste trecho, mas referenciado em buffs). `thirst` gerenciado através da cuia (item ID 1). |
| **Stamina** | `survival.gd:18` | `[80, 100, 120, 95]` por estágio de vida. Gastos em actions via `stamina_cost`. |
| **HP e Dano** | `survival.gd:7` | `[80, 95, 115, 100]` por estágio. Dano aplicado via `apply_hazard_hit` e `apply_illness`. |
| **Buffs** | `survival.gd:355-377` | `MEAL_BUFF_SPECS` define efeitos temporários (vigor, fortitude, agilidade) com duração em segundos. |

### Problemas de Mecânicas e Jogabilidade

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **Decaimento de fome/sede não visível** | Média | `survival.gd` | O código não mostra decrements explícitos de hunger/thirst por `delta` tempo. Pode haver decaimento em outro lugar ou depender de `action_time`. | Auditar onde `state.hunger` e `state.thirst` são reduzidos - provável que esteja em `actor.gd` ou loop principal não mostrado neste trecho. |
| **Cálculo de stamina desbalanceado** | Média | `survival.gd:729` | `if float(survival.ensure_peer(shooter_id).stamina) < survival.stamina_cost(shooter_id, HUNT_VIGOR)` - o custo fixo `HUNT_VIGOR := 6.0` pode ser muito alto para estágios iniciais onde `LIFE_MAX_STAMINA[0] = 80`. | Implementar escalonamento de custo baseado em `life_stage` ou percentual do max stamina. |
| **Colisão de área de efeito ambiguo** | Baixa | `systems/wildlife.gd:549` | `aggro_range` calculations usam multiplicadores (`1.22 if is_night else 1.0`) que podem criar comportamento inconsistente entre dia/noite. | Documentar claramente os multiplicadores e testar comportamento em diferentes condições de luz. |
| **Mecânica de pesca shore não validada** | Baixa | `systems/actor.gd:305-317` | `get_rod_tip_world()` tem lógica complexa com `x_frac` e `y_frac` que dependem de `figure.flip_h` e `action_time`, mas não há validação se o jogador está em terra ou água. | Adicionar verificação `is_on_floor()` ou estado de natação antes de calcular dica da pesca. |

---

## 3. Cenários, Personagens, Animações e Proporções

### Proporções e Escalonamento

O sistema de escalonamento de vida (`survival.gd:5-6`) define:
```gd
const LIFE_STAGES := ["Criança", "Jovem", "Adulto", "Ancião"]
const LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]
```

- **Criança** (stage 0): escala 70 → 76% da altura base
- **Jovem** (stage 1): escala 82 → 89% da altura base  
- **Adulto** (stage 2): escala 92 → 100% (referência base)
- **Ancião** (stage 3): escala 88 → 96% da altura base

### Animação e Frame Management

`actor.gd:76-131` gerencia animações através de strings formatadas:
- Keys como `"surv%d_%s_run%d"` `% [char_idx, age_band, frame_idx]`
- Transições entre run/idle/crouch baseadas em `action_time`
- Systemo de reach (`reach = sin(PI * act_t)`) para animações de ações

### Problemas de Animações e Proporções

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **Inconsistência entre LIFE_SCALES e alturas de textura** | Alta | `survival.gd:6` vs `actor.gd:79` | `target_h` calculado a partir de `LIFE_SCALES[st_idx]` mas depois comparado com `figure.texture.get_height()` em `actor.gd:172`. Se a textura do personagem não seguir a razão esperada, proporções ficam estranhas. | Garantir que atlases de sprites sejam gerados com alturas consistentes com `LIFE_SCALES` ou normalizar durante o `paint()`. |
| **Frame keys dependem de atlas carregado dinamicamente** | Média | `art.gd:49-57` | O atlas JSON (`res://content/atlas.json`) define regiões de textura. Se frames forem adicionados ou removidos, os keys `"surv%d_%s_run%d"` podem quebrar. | Implementar validação no init ou usar enum/constant em vez de strings formatadas para keys de animação. |
| **Shadow scaling desproporcional** | Baixa | `actor.gd:118-121` | `shadow_sprite.scale = Vector2(sx, sy) / shadow_sprite.texture.get_size()` onde `sx := 52.0 * ratio` - sombra pode ficar muito pequena ou grande dependendo da escala. | Fixar tamanho da sombra ou usar shader para modulação em vez de scaling. |
| **Crouch calculation bug potencial** | Baixa | `actor.gd:178-186` | `crouch` pode ficar negativo se `reach > 0.19` em actions `pick/seed/harvest/fertilize`, resultando em scale_y negativa. | Adicionar `clamp(crouch, 0.0, 1.0)` ou garantir que `reach` nunca exceda 0.19. |

---

## 4. Interface, Controles e Experiência do Jogador

### Sistema de Input

O input é tratado em `village.gd:_input()` com mapeamento complexo:
- Teclas numéricicas (`KEY_1` a `KEY_9`) mapeadas via `hud.slot_order`
- `interact_key` configurável via settings (padrão `KEY_E`)
- `rebinding` mode para remapear teclas

### HUD e Journal

- `ui/journal.gd` - Diário de progresso
- Indicadores de zona, status messages, feedback float text
- Systemo de crafting station através de workshop/station panels

### Controles de Veículo/Navigation

- Movimentação via `velocity.move_toward()` em wildlife
- Camera smoothing via `camera.position_smoothing_enabled`
- Zoom camera via wheel (modifier ctrl)

### Problemas de Interface e Controles

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **Input rebinding incompleto** | Alta | `village.gd:716-723` | O modo rebinding aceita teclas específicas mas **não valida** se a tecla já está em uso por outra função. Permite sobrepor `KEY_E` (interact) sem aviso, quebrando gameplay. | Implementar check `hud.key_conflicts(new_key)` antes de aceitar o novo binding. |
| **Foco de GUI não gerenciado** | Média | `village.gd:_input()` | Múltiplas verificações `hud.inventory_page.visible`, `hud.dialogue.visible`, etc. podem entrar em conflito se múltiplas telas estiverem abertas simultaneamente. | Implementar stack de modal states ou `gui_get_focus_owner()` centralizado. |
| **Feedback visual de ação incompleto** | Baixa | `actor.gd:235-236` | `breath_mult` apenas aplicado quando `not moving and not airborne and action_time <= 0.0 and not fishing_active` - exclui casos de movimento lento ou nadando. | Estender condição para incluir estados de movimento lento ou adicionar efeito visual consistente. |
| **Sistema de estoque de peixe confuso** | Baixa | `actor.gd:279-289` | `cargo` (item segurado) visibility depende de `not acting and not fishing_active and not swimming` - mas fishing_active pode ser verdadeiro enquanto fishing_biting é falso, criando estado inconsistente. | Revisar lógica de condição ou adicionar estado `fishing_pending`. |

---

## 5. Sobrevivência, Culinária, Construção, Fauna e Progressão

### Sistema de Crafting e Construção

#### TOOL_CRAFT_STEPS (survival.gd:22-26)
```gd
const TOOL_CRAFT_STEPS := [
    {"name": "Cuia amazônica", "unlocks": [1], "materials": {"Lenha": 1, "Argila": 1}},
    {"name": "Vara de pesca", "unlocks": [3], "materials": {"Lenha": 1, "Barbante vegetal": 1, "Pedra": 1}},
    {"name": "Arco indígena", "unlocks": [4], "materials": {"Lenha": 2, "Cipó": 1, "Pedra": 1}}
]
```

#### BUILD_COSTS (survival.gd:28) - **VAZIO**
Estrutura vazia - custos de construção não estão definidos no código fonte lido.

#### SHELTER_STAGES & SHELTER_COSTS (survival.gd:137-145)
```gd
const SHELTER_STAGES := [
    "Casa em ruínas", "Estrutura escorada", "Telhado remendado",
    "Paredes rebocadas", "Casa caiada", "Lar restaurado da floresta"
]
const SHELTER_COSTS := [4, 10, 16, 24, 34]
```

### Sistema Culinário

#### MEAL_VALUES (survival.gd:96-115)
Dicionário extensivo com 50+ pratos, cada um com `[nutrition, hunger_recovery, thirst_recovery]`.

#### BLENDS (survival.gd:130-135)
```gd
const BLENDS := {
    "Açaí|Farinha d'água": "Tigela de açaí",
    "Jambu|Tucupi fervido": "Base de tacacá",
    "Pimenta-de-cheiro|Tambaqui": "Peixe temperado",
    "Andiroba|Copaíba": "Ervas de cura"
}
```

#### COOK_XP_LEVELS (survival.gd:353)
```gd
const COOK_XP_LEVELS := [0, 3, 8, 15, 25]
```

### Sistema de Fauna e Caça

#### SPAWNS (wildlife.gd:18-50)
Mais de 50 entidades de fauna definidas com:
- espécie, animação, altura, posição inicial, raio, velocidade
- HP variando de 1 a 4
- Alguns com `hostile: true` (predadores)
- `VENOMOUS_SPECIES` e `PREDATOR_SPECIES` constanates

#### Sistema de Caça (wildlife.gd:724-779)
- `shoot_arrow()` - valida arco (`has_tool(4)`), custo de stamina
- `_arrow_intersection()` - geometria de interseção de raio-ângulo
- `_leave_meat()` - drops de carne variando por espécie

### Problemas de Sobrevivência, Culinária e Progressão

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **BUILD_COSTS vazio** | Alta | `survival.gd:28` | `const BUILD_COSTS := {}` - nenhum custo definido para construção de estações. Crafting funcionará sem consumir materiais ou precisa de validação em `land.can_place_world_object`. | Preencher dicionário com custos por tipo de estação ou implementar validação alternativa. |
| **Cálculo de nutrição inconsistente** | Média | `survival.gd:96-115` | `MEAL_VALUES` tem 50+ entradas mas `MEAL_BUFF_SPECS` apenas 3 tipos (vigor, fortitude, agilidade). Alguns pratos podem não dar nenhum buff ou buff errado. | Mapear cada prato do `MEAL_VALUES` para um buff correspondente ou remover buffs não mapeados. |
| **Interdependência Grove/Wood intervals** | Baixa | `survival.gd:40-62` | `GROVE_INTERVAL` (24-32 dias) e `WOOD_INTERVAL` (22.0) operam em "dias de jogo" mas podem não estar sincronizados com o ciclo de tempo do `weather.gd`. | Auditar consistência temporal entre sistemas de recursos e clima. |
| **Progressão de ferramentas desbalanceada** | Média | `survival.gd:22-26` | A serra (`Cuia amazônica`) desbloqueia slot 1, mas requer Argila que pode ser difícil de encontrar cedo jogo. Ordem `TOOL_CRAFT_STEPS` pode não seguir curva de aprendizado ideal. | Reorganizar ordem de unlock ou adicionar tutoriais graduais. |
| **Mecânica de compostagem** | Baixa | `survival.gd:509` | `COMPOST_TIME := 8.0` - tempo fixo mas não aparente ser usado em lugar algum no código lido. | Verificar se sistema de composto está conectado ou remover se não implementado. |

---

## 6. Multiplayer, Sincronização e Persistência

### Arquitetura Multiplayer

O jogo utiliza **ENetMultiplayerPeer** para até 4 jogadores:
- `PORT := 31842`, `MAX_PLAYERS := 4`
- Server-authoritative para estado crítico
- RPCs confiáveis (`reliable`) para ações do jogador

#### Fluxo de Conexão (village.gd:543-589)
1. `host_game()` - cria servidor ENet
2. `join_game(address)` - conecta cliente
3. `joined()` - autenticação e sync inicial
4. `leave_game()` - limpeza e disparo de `release(id)`

#### RPCs Implementados
- `request_drink()`, `request_consume()`, `request_select_inventory_slot`
- `request_hunt()`, `request_place_station()`, `request_craft_utensil`
- `request_shelter_apply()`, `request_zone_travel()`

### Sistema de Saves

#### Save System (save.gd - não lido completamente)
- `Save.recover(farm.state)` - recupera estado salvo
- `Save.write(farm)` - grava estado atual
- `Save.erase_save()` - apaga save
- `Save.active_slot` - slot selecionado
- `Save.SLOT_COUNT` - número de slots

### Problemas de Multiplayer e Persistência

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **RPCs sem validação de autoridade** | Alta | `village.gd` múltiplos | Muitos RPCs como `request_place_station` não verificam `if multiplayer.is_authority()` antes de modificar estado. Qualquer cliente pode colocar estações ilegalmente. | Adicionar verificações `multiplayer.is_server()` ou `multiplayer.get_unique_id() == 1` em todos os RPCs que modificam estado. |
| **Sincronização de estado incompleta** | Alta | `survival.gd` + `village.gd` | `state` dictionary é sincronizada manualmente via `dirty = true` flags. Nenhum mecanismo de reconciliation automática se clientes divergirem. Implementar sistema de últimos-sync com hashes de estado. |
| **ID de entidade não estável** | Média | `wildlife.gd:850-857` | `serialize_net()` usa índices de array `entities[i]` que podem mudar se entidades são adicionadas/removidas entre sessões. `serialize_net_packed` tenta compactar mas depende de índices consistentes. | Usar IDs de entidade nomeados ou geradores de IDs monotonically increasing. |
| **Estado de inventário não sincronizado** | Alta | `survival.gd:626-705` | Métodos `ensure_inventory`, `assign_item_to_usable` modificam inventário local mas a sincronização depende de `dirty = true` sendo propagado via RPC. Pode haver itens "fantasma" entre clientes. | Implementar RPCs de sincronização de inventário após modificações críticas. |
| **Persistência de progressão incompleta** | Média | `village.gd:661-687` | `start_new_game()` erases save mas `farm.state.avatar` é setado depois. Ordem de operações pode perder configurações locais se não for salva corretamente. | Garantir que `Save.write()` seja chamado após todas as state modifications. |

---

## 7. Áudio, Iluminação, Clima e Efeitos Visuais

### Sistema Climático

`weather.gd` fornece funções estáticas completas:
- `is_night(time)` - noite das 18h30 (1110 min) às 05h30 (330 min)
- `season_index(time)` - 0 = Cheia, 1 = Vazante
- `climate_kind(time)` - retorna tipo atual (temporal, chuva, noite, etc.)
- `rain_window(day)` - janelas específicas por dia

### Efeitos Visuais

- **Partículas de chuva** - `weather.gd` extendido de `CPUParticles2D`
- **Beams de luz solar** - `village.gd:214-218` - `sunbeams.gdshader`
- **Trauma camera** - `village.gd:78` - `cam_trauma` afeta smooth do camera
- **Partículas de poeira** - `village.gd:1299-1318` - `foot_dust` ao caminhar

### Áudio
- `systems/sound.gd` - não lido completamente, mas referenciado em `village.gd`
- Audio Listener anexado à camera
- `AudioServer.set_bus_volume_db()` para mistura de buses
- Efeitos: "confirm", "bow", "wood", "tool", "discover"

### Problemas de Áudio, Iluminação e Efeitos Visuais

| Problema | Gravidade | Arquivos Envolvidos | Descrição |
|----------|-----------|---------------------|-----------|
| **Trauma camera acumulativo** | Média | `village.gd:78` | `cam_trauma` aumenta `add_trauma(0.14)` a cada tiro mas não tem decay/timer de dissipação. Sessões longas podem causar camera "presa" em estado de trauma. | Implementar timer de decaimento: `cam_trauma = max(0, cam_trauma - dt * decay_rate)`. |
| **Ciclo dia/noite dependente de tempo real** | Baixa | `weather.gd:94-96` | `is_night()` baseado em `minute_of_day(time)` mas `time` vem de `survival.state.time` que pode não ser atualizado consistentemente entre frames ou em multiplayer. | Auditar fluxo de `survival.state.time` incrementation. |
| **Partículas de chuva podem ficar presas em estado** | Baixa | `weather.gd:24` | `emitting = false` no _ready - chuva só é ativada quando `weather.raining(now)` é chamado. Se `time` parar ou derrubada ser desativada abruptamente, partículas podem ficar visíveis indevidamente. | Adicionar `emit_stop()` ou state tracking mais robusto. |
| **Iluminação inconsistente entre estações** | Baixa | `weather.gd:98-105` | `climate_kind()` tem lógica condicional que pode retornar strings inesperadas se `raining()` e `rain_coming()` ambos retornarem true em mesma frame. | Simplificar lógica ou adicionar ordem de prioridade explícita. |
| **Shaders de pós-processamento não documentados** | Baixa | `village.gd:215` | `sunbeams.gdshader` referenciado mas não lido neste análise. Efeitos de Godot podem ter comportamentos inesperados em diferentes hardwares. | Documentar parâmetros de shader ou testar em target hardware. |

---

## 8. Bugs, Segurança, Testes e Documentação

### Bugs Encontrados

| Bug | Gravidade | Arquivo | Descrição |
|-----|-----------|---------|-----------|
| **Crouch pode ser negativo** | Alta | `actor.gd:178-186` | Se `reach > 0.19` em actions pick/seed/harvest/fertilize, `crouch -= 0.19 * reach` resulta em valor negativo → `figure.scale.y` negativa → renderização quebrada. | Adicionar `clamp(crouch, 0.0, 1.0)` após cálculo. |
| **RPCs permitem actions não-authoritative** | Crítica | `village.gd` todos RPCs | Nenhuma verificação `multiplayer.is_server()` em múltiplos RPCs permite clientes modificarem estado global (colocar estações, consumir itens, crafting). | Adicionar verificações de autoridade em todos os RPCs que modificam state. |
| **Division por zero em shadow scaling** | Média | `art.gd:91` | `shade.scale = Vector2(width * 1.38, depth * 0.88) / shade.texture.get_size()` - se `shade.texture` for nulo ou carregado errado, crash. | Adicionar validação `if shade.texture` antes de scaling. |
| **Inventário pode exceder INV_SLOTS** | Média | `survival.gd:834-837` | `add_item` append 4 slots extras e depois `sync_hand_from_slot` - pode deixar inventário com "buracos" ou contagem inconsistente. | Garantir resize/consistência após adição dinâmica. |
| **Coordenadas de spawn pode ficar fora de mapa** | Baixa | `wildlife.gd:68-71` | `SAFE_ZONES` apenas 2 zonas definidas mas `clamp_to_zone` tem lógica complexa baseada em `home.x`. Entidades spawnadas muito próximas podem ficar presas fora das zonas seguras. | Testar spawns em bordas de mapa e adicionar zona de segurança adicional. |

### Avaliação de Segurança

| Aspecto | Status | Comentário |
|---------|--------|------------|
| **Validação de input** | Ruim | Input rebinding não verifica conflitos; RPCs sem autorização; coords de mouse usadas sem bounds checking em alguns caminhos. |
| **Tratamento de erros** | Médio | Muitos `if .is_empty()` checks mas alguns retornos vazios podem ser interpretados como "sucesso" pelo caller. |
| **Sanitização de dicionários** | Médio | `state` dictionary acessado diretamente em muitos lugares sem `has()` checks, pode causar crashes se chave faltando. |
| **Persistência de dados** | Médio | Formato de save não versionado explicitamente (somente `state["version"] := 16`). Mudanças em estrutura podem quebra saves existentes. |

### Testes e Documentação

| Aspecto | Status | Observação |
|---------|--------|------------|
| **Testes unitários** | Limitado | Arquivos em `tests/`:` reconnect.gd, hunt.gd, audit_play.gd, network.gd, percurso.gd, visual.gd, rules.gd` - parecen testes de gameplay específicos mas não cobertura abrangente. |
| **Documentação inline** | Boa | Constants bem documentados em todos os arquivos (`const` statements com comentários). |
| **Documentação de sistema** | Limitada | Nenhum README detalhado sobre fluxos de dados, arquitetura ou APIs entre sistemas. Apenas código fonte como documentação. |
| **Cobertura de código** | Baixa | Sem evidência de cobertura de testes (coverage.py, godot test runner, etc.). |
| **Comments no código** | Variado | Alguns arquivos bem comentados (survival.gd, wildlife.gd) mas outros (art.gd, weather.gd) são mais funcionalmente orientados. |

---

## Recomendações Finais (Arquiteto)

### Prioridade Alta (Corrigir Imediatamente)
1. **Validar autoridade em RPCs** - CRÍTICO para multiplayer não trapaceável
2. **Fixar crouch negativo em actor.gd** - Impede crashes de renderização
3. **Implementar sincronização de inventário via RPC** - Previne desync entre clientes
4. **Adicionar checks de validação em input rebinding** - Evita controles quebrados

### Prioridade Média (Próximas Sprints)
1. **Preencher BUILD_COSTS** - Permitir que crafting consuma materiais
2. **Implementar decaimento de cam_trauma** - Melhorar longevity de sessões
3. **Refatorar sistema de estado Survival** - Encapsular com métodos controlados
4. **Implementar zone spatial partitioning** - Melhorar performance de Wildlife.tick

### Prioridade Baixa (Backlog)
1. **Auditar e completar sistema de save versionamento** - Garantir compatibilidade future
2. **Documentar APIs entre sistemas** - Facilitar manutenção future
3. **Implementar cobertura de testes mínima** - Garantir regressions não introduzidas
4. **Refatorar keys de animação para enum/constant** - Evitar bugs de string formatting

---

*Fim do Relatório de Arquitetura*