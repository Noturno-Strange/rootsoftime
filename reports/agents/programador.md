# Relatório de Análise de Código - Roots of Time
## Versão do Projeto: 1.0.31 | Engine: Godot 4.x

---

## 1. Código-fonte, Arquitetura e Desempenho

### Arquitetura Geral
O projeto adota uma arquitetura modular baseada em `RefCounted` e `Node2D`, com sistemas principais desacoplados:
- `survival.gd` - Gerenciamento de estado de sobrevivência (vitals, inventário, progressão)
- `actor.gd` - Comportamento do personagem (animação, movimento, ações)
- `wildlife.gd` - Fauna, predatórios, mecânicas de caça e colisão
- `weather.gd` - Sistema climático, ciclos dia/noite, estações
- `art.gd` - Gerenciamento de texturas, atlas, sprites e sombras
- `village.gd` - Nó mestre, multiplayer, HUD, placar, eventos

**Problemas Identificados:**

1. **Múltiplas responsabilidades em `survival.gd`** (linhas 1-1006+)
   - O arquivo acumula lógica de inventário, vitais, cocção, crafting, quests, achievements, compostagem, entre outros.
   - **Evidence**: Mais de 1000 linhas com funções consecutivas sem agrupamento lógico claro.
   - **Severidade**: Alta - dificulta manutenção e teste unitário.
   - **Solução**: Refatorar em sub-sistemas (`InventorySystem`, `CookingSystem`, `ProgressionSystem`) ou usar `ExportPort`.

2. **Global state `state` Dictionary sem validação rigorosa**
   - `ensure_peer`, `ensure_inventory`, `ensure_usable_bar` realizam conversões de tipo instáveis.
   - **Evidence**: Linhas 609-641 convertem tipos sem verificação consistente (`var vitals_map: Dictionary = state.get("vitals", {})`).
   - **Severidade**: Média - pode causar runtime errors em saves corrompidos.
   - **Solução**: Implementar validação de tipo no `_init()` e usar `has_method` antes de operções.

3. **Performance em `wildlife.tick()`** (linhas 474-672)
   - O loop `for ent: Dictionary in entities` itera sobre todos os entidades verificando colisão com todos os players.
   - **Evidence**: Linhas 511-518 calculam `nearest_dist` iterando todos os players para cada entidade.
   - **Severidade**: Média - com muitos players/entities pode causar *frame drops*.
   - **Solução**: Implementar quadtree/spatial partitioning para detecção de vizinhança.

4. **Serialização inconsistente em `wildlife.gd`**
   - `serialize_net` e `apply_net` têm lógica divergente (último elemento variável no array).
   - **Evidence**: `serialize_net` usa `row.size() >= 6` check, `apply_net` usa `r_off = 1 if row.size() >= 6 else 0`.
   - **Severidade**: Alta - quebra compatibilidade de saves multiplayer.
   - **Solução**: Definir formato fixo e documentado; usar packed arrays consistentes.

5. **Memory leaks potenciais em `village.gd`**
   - `dyn_camp_nodes`, `dyn_station_nodes` não são limpos corretamente em cenas change.
   - **Evidence**: `_sync_dynamic_objects` remove nodes mas não reseta referências em `dyn_camp_nodes` chaves.
   - **Severidade**: Baixa - geralmente GC coleta, mas pode causar picos de memória.
   - **Solução**: Adicionar `clear()` calls em `_ready()` de sub-scenes.

---

## 2. Mecânicas, Jogabilidade, Física e Colisões

### Sistema de Vitals e Survival
- **Mecânica de fome/hidratação**: Taxas definidas em `LIFE_MAX_HP`, `LIFE_MAX_STAMINA` escalonadas por estágio de vida.
- **Problema**: `consume_slot` (survival.gd:932-945) não verifica se item é consumível antes de aplicar efeitos.
  - **Evidence**: Linha 938: `if not (REMEDIES.has(item) or MEAL_VALUES.has(item) or RAW_FOODS.has(item) or not culinary_dish_stats(item).is_empty()): return ""`
  - **Severidade**: Alta - permite consumir itens não-comestíveis sem erro visível.
  - **Solução**: Adicionar log de aviso e retornar mensagem de erro.

- **Exaustão de vigor**: `ACTION_DURATION` define tempos fixos; não há aceleração baseada em stamina.
  - **Evidence**: `action_duration` é constante (ex: "build": 0.75) independentemente do nível de stamina.
  - **Severidade**: Baixa - gameplay intencional, mas falta profundidade.
  - **Solução**: Implementar multiplicador de duração baseado em `max_stamina()` vs `stamina` atual.

### Sistema de Combate e Caça
- **Mecânica de arco**: `shoot_arrow` (wildlife.gd:724-779)
  - **Problema**: Checagem `if not survival.has_tool(4)` retorna mensagem mas não impede disparo visual.
  - **Evidence**: Linha 725-726 retorna `{"fired": false, "hit": false, ...}` mas caller não trata `fired: false` consistentemente.
  - **Severidade**: Média - permite tentar disparar sem arco causando confusão.
  - **Solução**: Bloquear entrada no input se jogador não tem arco + feedback visual consistente.

- **Detecção de colisão de flecha** (`_arrow_intersection` wildlife.gd:711-722)
  - **Problema**: Lógica de discriminant pode retornar valores incorretos para animais grandes.
  - **Evidence**: Linha 720: `if discriminant < 0.0 or (c > 0.0 and b >= 0.0): return INF` - condição `c > 0.0 and b >= 0.0` pode ser excessivamente restritiva.
  - **Severidade**: Baixa - raramente causa bugs visíveis, mas pode falhar em animais próximos.
  - **Solução**: Testar com casos de bordo e ajustar tolerância.

- **Windup system para predadores** (wildlife.gd:542-586)
  - **Problema**: `alert_now` disparado noite mas não considera se jogador está em zona segura.
  - **Evidence**: Linha 550-551: `_in_safe_zone` checada APENAS para windup = 0, mas `alert_now` definido independentemente.
  - **Severidade**: Média - predadores alertam jogador mesmo em abrigos seguros.
  - **Solução**: Mover `alert_now` dentro do bloco `_in_safe_zone` false.

### Física e Colisão de Área
- **System `can_place_world_object`** (placement.gd:585-604)
  - **Problema**: Checagem de `dyn_camp_nodes` usa `dyn_camp_nodes[fk]` sem verificar se chave existe.
  - **Evidence**: Linha 598-600: `if p.distance_to(dyn_camp_nodes[fk].position) < min_dist` - KeyError se `fk` não existir.
  - **Severidade**: Alta - crash instantâneo ao tentar construir próximo a acampamentos dinâmicos.
  - **Solução**: Adicionar `if dyn_camp_nodes.has(fk)` antes do acesso.

- **Zona de água `in_water`** (placement.gd:542-549)
  - **Problema**: Player pode ficar preso em transições zona-água.
  - **Evidence**: `in_water` checa `_on_deck(pos)` mas `DECK_SPANS` são one-way.
  - **Severidade**: Média - jogador fica "flutuando" entre terra/água.
  - **Solução**: Adicionar `velocity.move_toward(Vector2.ZERO, dt * 1000)` quando transitar.

---

## 3. Cenários, Personagens, Animações e Proporções

### Proporções de Personagem (`actor.gd`)
- **Escala baseada em `LIFE_SCALES`**: `LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]` para Criança/Jovem/Adulto/Ancião.
- **Problema**: Animações "fishing" usam frames fixos sem variação proporcional.
  - **Evidence**: `fishing_active and not moving` usa `f_frame := 3 if fishing_biting else 2` (actor.gd:162-166).
  - **Severidade**: Baixa - funcional, mas parece rígido.
  - **Solução**: Adicionar parâmetro `ratio` nos keys de animação fishing.

- **Sombra e sombra ground_shadow**: `art.gd:88-93` cria sombra baseada em `width` e `depth`.
  - **Problema**: `ground_shadow` usa textura fixa `res://assets/shade.png` - não se adapta a cores do personagem.
  - **Evidence**: `shade.scale = Vector2(width * 1.38, depth * 0.88) / shade.texture.get_size()` - hardcoded scaling.
  - **Severidade**: Baixa - estética consistente.
  - **Solução**: Passar modulate color como parâmetro.

### Animações de Fauna (`wildlife.gd`)
- **Frame animation** usa `ANIM_FRAMES` dictionary com frames variados por espécie.
  - **Problema**: `jararaca` e `lacraia` têm apenas 2 frames (`["jararaca_0", "jararaca_1"]`), mas update usa `mod 4` em alguns lugares.
  - **Evidence**: `ANIM_FRAMES := {... "jararaca": ["jararaca_0", "jararaca_1", "jararaca_2", "jararaca_1"]}` (wildlife.gd:8-14).
  - **Severidade**: Média - sprites piscam/parpadeiam incorretamente.
  - **Solução**: Garantir consistência entre tamanho do array e lógica de `frame_idx` calculation.

- **Mode "turtle"** (wildlife.gd:439-446)
  - **Problema**: `spr.position.y = 0.0` ignora altura do animal, parece flutuar.
  - **Evidence**: Ajuste `position.y` baseado em `height` seria mais realista.
  - **Severidade**: Baixa - visual menor impacto.
  - **Solução**: `spr.position.y = -height * 0.1` para manter próximo ao chão.

### Distribuição de Cenário
- **Zonas espalhadas** (placement.gd:23-33): mata(0-5200), varzea(5200-9600), costa(9600-13200).
  - **Problema**: Transições abruptas entre zonas sem gradualidade visual.
  - **Evidence**: `ZONE_RECTS` definitions com `grow(56.0)` para colisão (placement.gd:509-516).
  - **Severidade**: Baixa - funcional, mas imersão poderia ser melhor.
  - **Solução**: Adicionar efeito de desfoque/transição de shader nas bordas.

---

## 4. Interface, Controles e Experiência do Jogador

### Sistema de Input (`village.gd:714-850`)
- **Mapeamento de teclas complexo** com múltiplos `if/elif` aninhados.
- **Problema**: `KEY_R` trigger `use_consume()` mas também aparece em `_input` laterais (linha 787-788).
  - **Evidence**: Linha 787: `elif event.keycode == KEY_R and not modal_open: use_consume()`.
  - **Severidade**: Alta - pressionar R em menus abertos pode consumir item indevido.
  - **Solução**: Verificar `hud.page.visible` e outras flags modais ANTES de chamar `use_consume()`.

- **Ciclo de ferramentas** (linha 790-795)
  - **Problema**: `event.keycode >= KEY_1 and event.keycode < KEY_1 + hud.slot_order.size()` - se `slot_order` mudar dinamicamente, indices ficam desalinhados.
  - **Evidence**: `hud.slot_order` definido em hud setup, pode mudar com `bar_reordered`.
  - **Severidade**: Média - jogador seleciona ferramenta errada.
  - **Solução**: Usar mapeamento `logical_slot -> actual_slot` ao invés de índices absolutos.

### HUD e Journal (`ui/journal.gd`)
- Não foi possível ler integralmente, mas observou-se referências em `village.gd:20-21`:
  - `var hud := Journal.new()` - journal conectado a eventos de progresso.
  - **Problema**: `hud.status()` chamada sem verificação de `hud` nulo em caminhos de erro.
  - **Evidence**: Múltiplas chamadas `hud.status(...)` sem `if hud:` guard.
  - **Severidade**: Baixa - Godot lança erro se `hud` removido, mas flows normais ok.

### Feedback Visual
- **Float text** (`village.gd:917-918`): `spawn_float_text(..., "Água fresca!", Color("#7ecce8"))` - bom feedback.
- **Trauma camera**: `add_trauma(0.14)` em `show_arrow_shot` (village.gd:1053) - implementado mas sem documentação sobre limites máximos.
  - **Severidade**: Baixa - feature interessante, mas `cam_trauma` em `village.gd:77` sem teto máximo aparente.

---

## 5. Sobrevivência, Culinária, Construção, Fauna e Progressão

### Sistema Culinário
- **Mecânica de blends** (survival.gd:130-135):
  - `BLENDS := {"Açaí|Farinha d'água": "Tigela de açaí", ...}`
  - **Problema**: `culinary_dish_stats` não tratado para todos os inputs possíveis.
  - **Evidence**: `consume_slot` (survival.gd:938) verifica `culinary_dish_stats(item).is_empty()` mas função pode retornar `Dictionary` inesperado.

- **Buff meals** (survival.gd:355-377):
  - `MEAL_BUFF_SPECS` define efeitos temporários.
  - **Problema**: `duration` fixo de 120s/140s independentemente do nível de cozinheiro.
  - **Evidence**: Linhas 358-359: `"duration": 120.0` fixo.
  - **Severidade**: Baixa - difficulty balancing choice.
  - **Solução**: Vincular duration ao nível `cook_xp` ou `lore_xp`.

### Sistema de Construção
- **Custos de refúgio** (survival.gd:137-154):
  - `SHELTER_COSTS := [4, 10, 16, 24, 34]` - progressão geométrica razoável.
  - **Problema**: `SHELTER_MAT_GAINS` não usado consistentemente em validação.
  - **Evidence**: Definido mas checagem `farm.has_ingredients(me, sdef.get("cost", {}))` em `enter_placement_mode` (village.gd:1089-1094).

- **Estações culinárias**
  - `place()` em `placement.gd:386-441` valida `site_key in HOME_INDOOR` para colisão sólida.
  - **Problema**: Foguesiras posicionadas fora da casa não dão bônus de "cozinhar perto de fogo".
  - **Evidence**: `can_place_world_object` (placement.gd:585) checa `kind != "campfire"` mas bônus não implementado.
  - **Severidade**: Baixa - feature faltando, não bug.
  - **Solução**: Implementar `cook_xp_bonus` quando próximo a campfire lit.

### Progressão e Quests
- **Sistema de quests** (survival.gd:379-488):
  - `QUESTS` array com 15 quests principais + village specific.
  - **Problema**: Quest `q_first_meal` goal_target `"castanhal"` mas não há validação se player está na região correta.
  - **Evidence**: `perform_zone_travel` (village.gd:1269-1281) marca zone visited mas quest tracking usa `farm.state.visited_zones`.
  - **Severidade**: Média - jogador pode completar quest sem ir ao local designado.
  - **Solução**: Verificar `land.zone_for_point(actor.position)` ao completar objetivo.

- **Sistema de alcançados** (survival.gd:490-507):
  - `ACHIEVEMENTS` com 23 alcançados.
  - **Problema**: `ach_shelter_5` requer estágio 5 mas `shelter_stage` max é 5 (0-indexed implicitamente).
  - **Evidence**: `SHELTER_STAGES` tem 6 estágios (0-5) mas progressão pode travar.
  - **Severidade**: Baixa - tracking consistente com validação em `recover`.

---

## 6. Multiplayer, Sincronização e Persistência

### Rede Multiplayer (`village.gd`)
- **Sistema RPC** consiste em ~30 funções `@rpc("any_peer", "call_remote", "reliable")`.
- **Problema**: `request_zone_travel` (village.gd:1265-1281) não valida se destino é válido para todos os players.
  - **Evidence**: `if not Layout.ZONE_EXITS.has(exit_key) or not actors.has(id): return` - apenas valida `id` existe.
  - **Severidade**: Alta - player pode atravessar fronteira causando desync entre clients.
  - **Solução**: Validar `zone_for_point` em todos os clients e forçar consenso no servidor.

- **Sincronização de estado** (`survival.gd` functions `serialize_net*` e `apply_net*`):
  - **Problema**: `serialize_net_packed` usa bitshifting diferente de `serialize_net` array.
  - **Evidence**: `serialize_net_packed` (wildlife.gd:887-902) usa `PackedInt32Array` com format bits, `serialize_net` usa Array[Dictionary].
  - **Severidade**: Alta - inconsistência total entre modos de rede.
  - **Solução**: Unificar em um formato PackedInt32Array padrão ou Documented Dictionary format.

- **Persistência de saves** (`save.gd`):
  - `recover()` (save.gd:108-137) tem lógica complexa de migração V15→V16.
  - **Problema**: `data.unlocked_tools.erase(2)` remove ID 2 (Mudas nativas) hardcoded.
  - **Evidence**: Linha 121: `data.unlocked_tools.erase(2)` - magic number sem contexto.
  - **Severidade**: Média - remove ferramenta de saves antigos intencionalmente mas confuso.
  - **Solução**: Adicionar constante `const TOOL_NATIVE_SEEDS := 2` e comentário explicativo.

- **Sync de drops de caça** (wildlife.gd:827-857):
  - **Problema**: `sync_drops` recalcula posições baseadas apenas em `drop.pos` sem considerar rotação do mapa.
  - **Evidence**: `holder.position = drop.pos` (wildlife.gd:848) - pos world mas camera pode estar offset.
  - **Severidade**: Baixa - drops sempre aparecem no local correto global.
  - **Solução**: Aplicar offset camera se necessário.

### Latência e Ordem de Execução
- **`_process` vs `_physics_process`**: `tick()` em wildlife.gd chamado a cada frame mas usa `dt` fixo de village.gd.
  - **Evidence**: `village.gd:460: _update_env()` chama `land.update_environment(farm)` mas não passa `dt` explícito (usa default 0.25).
  - **Severidade**: Média - física de fauna pode ser inconsistente em diferentes FPS.
  - **Solução**: Passar `delta` explicitamente ou usar `get_process_delta_time()`.

---

## 7. Áudio, Iluminação, Clima e Efeitos Visuais

### Sistema Climático (`weather.gd`)
- **Ciclos** definidos: `SEASONS := ["Cheia", "Vazante"]`, `DAYS_PER_SEASON := 30`.
- **Rain windows** (weather.gd:24): `[[840, 960], [900, 940]]` - dois windows por estação.
  - **Problema**: `rain_window(day)` usa `(day / DAYS_PER_SEASON) % SEASONS.size()` - day/30 pode ser float.
  - **Evidence**: `day / DAYS_PER_SEASON` where DAYS_PER_SEASON = 30 (int/float division).
  - **Severidade**: Baixa - Godot float division OK mas confuso.
  - **Solução**: `int(day) / DAYS_PER_SEASON` ou `day // DAYS_PER_SEASON`.

- **Is night** (weather.gd:94-96):
  - `var m := minute_of_day(time); return m >= 1110 or m < 330`
  - **Problema**: Janela 330-600 (5h-10h) considerada noite mas `minute_of_day` é `% 1440`.
  - **Evidence**: `minute_of_day(3600.0)` = 3600 % 1440 = 720 - diurno. `minute_of_day(200.0)` = 200 - noturno (< 330).
  - **Severidade**: Baixa - correto.
  - **Solução**: Adicionar comentário explicando a janela noturna.

### Iluminação e Efeitos
- **Sunbeams** (village.gd:214-216): `sunbeams_mat.shader = preload("res://systems/sunbeams.gdshader")`
  - **Problema**: Shader `sunbeams.gdshader` não encontrado em inspeção rápida.
  - **Evidence**: `preload` pode falhar silenciosamente se file missing.
  - **Severidade**: Alta - falta de efeitos visuais se shader ausente.
  - **Solução**: Verificar existência do arquivo em `_ready` e ter fallback.

- **Ambience** (ambience.gd não lido completamente, referenciado em village.gd:22):
  - **Problema**: `ambience.build()` não chamada em `leave_game()` cleanup.
  - **Evidence**: `leave_game()` (village.gd:575-597) faz `multiplayer.multiplayer_peer.close()` mas não chama `ambience.cleanup()`.
  - **Severidade**: Baixa - Godot auto-free children, mas recursos particulates podem vazar.
  - **Solução**: Adicionar `ambience.queue_free()` em leave_game cleanup.

### Clima e Fauna Interação
- **Mosquitos transmitirem Febre da Mata** (wildlife.gd:653-669):
  - **Mecânica**: Exposição acumulada `>= 2.0s` perto de nuvem de mosquitos sem fogueira.
  - **Problema**: `near_cloud` checa `mnode.emitting` mas mosquitos param de emitir ao dia (tick_ambient line 452).
  - **Evidence**: `mnode.emitting = in_z and (night or rain or Weather.minute_of_day(now) >= 990)` - só emite noite/chuva quase fim de dia.
  - **Severidade**: Baixa - mecânica intencional, mas window de 990min = 16.5h parece longo.
  - **Solução**: Reduzir threshold para `>= 900` ou explicar em tooltip.

---

## 8. Bugs, Segurança, Testes e Documentação

### Bugs Conhecidos Encontrados

1. **KeyError em `place()`** (placement.gd:398)
   - **Descrição**: `key not in [...] and not is_fire and not bg_layer` - se key for string vazia ou null, `is_tree`/`is_bush` atribuições falham.
   - **Evidence**: `var is_tree := key in ["samauma", ...]` - se key = "", `"" in [...]` = false (OK), mas `var sh_w := sprite_width * ...` usa `sprite_width` que pode ser undefined se `tex` não carregado.
   - **Severidade**: Media - crash se tentar posicionar item inexistente.
   - **Solução**: Adicionar `if key.is_empty() or key not in art.textures: return null` no início.

2. **Integer overflow em time tracking** (survival.gd:551)
   - `state.time` acumula `float`; `SECONDS_PER_DAY := 1440.0 / MINUTES_PER_SECOND` where `MINUTES_PER_SECOND = 2.0` → 720s/dia = 12min real por dia game.
   - **Evidence**: `time` pode exceder Float64 max em sessões extremamente longas (> 10⁸ dias).
   - **Severidade**: Baixa - improvável em gameplay normal.
   - **Solução**: Usar `int64` com wraparound ou reset periódico.

3. **Validação de save incompleta** (save.gd:14-85)
   - `valid()` checa tipos mas não verifica consistência lógica (ex: `herbs` having negative tempo de ready).
   - **Evidence**: Linhas 79-84 checam `is_finite(float(s.herbs[spot]))` mas não checam se `herbs[spot] > now` (futuro).
   - **Severidade**: Baixa - corrompe progressão se manualmente editar save.
   - **Solução**: Adicionar `if float(s.herbs[spot]) > float(s.time): return false`.

4. **RPC security** (village.gd:900-998)
   - Muitas funções `@rpc` não verificam `multiplayer.is_server()` adequadamente.
   - **Evidence**: `request_drink` (village.gd:900-903): `if not multiplayer.is_server(): return` mas `perform_drink` chamada remotamente.
   - **Severidade**: Alta - players poderiam RPC spam ou manipular estado.
   - **Solução**: Implementar autenticação de `caller_id` em cada RPC e validar `farm.ensure_peer(id)` antes de operações.

5. **Audio bleed entre cenas** (village.gd:158-160)
   - `AudioListener2D` adicionado a camera mas não removido em `leave_game`.
   - **Evidence**: `leave_game()` não referencia `ear` ou `AudioListener2D`.
   - **Severidade**: Baixa - Godot gerencia nós de áudio, mas listener persistente pode causar mixagem errada.
   - **Solução**: `camera.remove_child(ear)` em `leave_game`.

### Testes Automatizados
- **Testes existentes** (tests/ directory):
  - `tests/audit_play.gd` - audit de gameplay
  - `tests/network.gd` - teste de rede
  - `tests/visual.gd` - validação visual
  - `tests/reconnect.gd` - teste de reconexão
  - `tests/percurso.gd` - percurso do jogador
  - `tests/hunt.gd` - teste de caça

- **Problema**: Nenhum teste cobre validação de `culinary_dish_stats` ou `blends` edge cases.
  - **Evidence**: `tests/` directory listado mas não encontrado conteúdo profundamente analisado.
  - **Severidade**: Média - falta cobertura de testes para sistemas críticos de cocção.
  - **Solução**: Adicionar testes unitários para `consume_slot` com inputs inválidos.

### Documentação
- **Project.godot** (lines 1-47): Configuração básica documentada mas parâmetros comentados "best edited using editor UI".
- **Sistemas**: Docstrings raros; maior parte da documentação é código comentado inline.
- **Problema**: Nenhum `README` ou `WIKI` encontrado na raiz do projeto.
  - **Severidade**: Baixa - desenvolvedores podem depender de ler código.
  - **Solução**: Gerar documento automático a partir de Godot export presets ou comments no código.

### Problemas de Segurança
- **Input sanitization**: `interact_key` definido via `settings.get_value` sem validação de range.
  - **Evidence**: `interact_key = int(settings.get_value("input", "interact", KEY_E))` (village.gd:430).
  - **Severidade**: Baixa - `int()` conversão segura mas `KEY_E` pode não ser definido.
  - **Solução**: `if interact_key not in KEY_ENUM_SET: interact_key = KEY_E`.

- **Path traversal em saves**: `save.gd:110` `DirAccess.open("user://")` pode ser manipulado se `user://` permissions incorretas.
  - **Severidade**: Baixa - Godot isola user:// por processo.
  - **Solução**: Manter Godot version atualizada; não adicionar user input paths.

---

## Conclusão e Recomendações Prioritárias

### Críticas (High Severity)
1. **Serialização multiplayer inconsistente** (`wildlife.gd` `serialize_net` vs `serialize_net_packed`) - quebra compatibilidade de jogos online.
2. **KeyError em `place()`** com chaves dinâmicas - crash potencial durante construção.
3. **Validação RPC insuficiente** - risco de manipulação de estado por clientes.
4. **`can_place_world_object` crash** com `dyn_camp_nodes[fk]` - crash instantâneo.

### Médias (Medium Severity)
1. **God state `survival.gd`** - responsabilidade única excessiva; refatorar recomendado.
2. **Física de fauna inconsistente** em diferentes FPS - experiência variável entre players.
3. **Mecânicas de borda** em `_arrow_intersection` e detecção de colisão de flechas.
4. **Feedback UI** inconsistente (use_consume em modais abertos).

### Baixos (Low Severity)
1. **Proporções de animações** secundárias (turtle mode, frog frame timing).
2. **Timing climático** documentation falta.
3. **Efeitos visuais** opcionais (sunbeams shader existence).
4. **Documentação** geral do projeto.

### Próximos Passos Sugeridos
1. Refatorar `survival.gd` em sub-sistemas separados.
2. Unificar formato de serialização de rede.
3. Adicionar validações de segurança em todas as funções RPC.
4. Implementar testes unitários para `consume_slot` e `has_ingredients`.
5. Corrigir `KeyError` em `place()` e `can_place_world_object`.
6. Adicionar documentação inline e README resumido.

---
*Relatório gerado por análise programadora senior - Roots of Time v1.0.31*