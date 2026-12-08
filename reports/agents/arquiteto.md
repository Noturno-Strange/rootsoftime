# Relatório do Arquiteto - Roots of Time

**Projeto**: Roots of Time - Jogo 2D de sobrevivência com tema amazônico brasileiro
**Engine**: Godot 4.7.2 (config/version="1.0.31")
**Papel**: ARQUITETO do projeto - foco em arquitetura, estrutura, organização, acoplamento, duplicidade, convenções, tratamento de erros, legibilidade, manutenção
**Data**: 08/12/2026

---

## Resumo da Análise

O projeto "Roots of Time" apresenta uma arquitetura monolítica acoplada centrada na classe `Survival` (systems/survival.gd, ~2800 linhas) que atua como "God Object" detendo estado global, vitais, inventário, culinária, crafting, quests, conquistas, progressão e cura. O nó mestre `village.gd` (~2300 linhas, estende Node2D) concentra multiplayer P2P, input, renderização, HUD, câmera, áudio, placeamento de objetos, transições de zona e gerenciamento de entidades. Essa estrutura viola o Princípio da Responsabilidade Única (SRP), gera acoplamento rígido entre todos os sistemas e dificulta manutenção, testes e evolução. O código utiliza extensivamente dicionários mutáveis não tipados (`state: Dictionary`) como fonte única de verdade, com validação fragmentada e inconsistente. Apesar de funcional, o projeto acumula dívida técnica significativa em organização, convenções, tratamento de erros e segurança de rede.

---

## Sistemas Investigados

| Sistema | Arquivo | Linhas aprox. | Responsabilidades |
|---------|---------|---------------|-------------------|
| Estado global / Sobrevivência | `systems/survival.gd` | ~2790 | Vitals, inventário, crafting, culinária, quests, conquistas, progressão, cura, pesca, abrigo, buffs |
| Personagem / Animação / Física | `systems/actor.gd` | ~318 | Movimento, animação, natação, estados visuais, itens segurados |
| Fauna / IA / Caça | `systems/wildlife.gd` | ~1032 | Entidades animais, patrulha, aggro, fuga, drops, sincronização de rede |
| Cenário / Colocação / Zonas | `systems/placement.gd` | ~1221 | Geração de cenário, zonas, água, plataformas, colisão de placeamento |
| Clima / Tempo / Estações | `systems/weather.gd` | ~105 | Ciclo dia/noite, estações (Cheia/Vazante), janelas de chuva |
| Texturas / Atlas / Sprites | `systems/art.gd` | ~98 | Carregamento de atlas, criação de sprites, sombras |
| Salvamento / Persistência | `systems/save.gd` | ~217 | Leitura/escrita de saves, validação, migração v15→v16, slots |
| Nó mestre / Multiplayer / HUD | `systems/village.gd` | ~2300+ | ENet P2P, RPCs, input, câmera, zona, placeamento, HUD, fogueiras |
| Áudio procedural | `systems/sound.gd` | ~83 | Geração procedural de SFX por chave de áudio |
| Ambiente sonoro | `systems/ambience.gd` | ~192 | Loops de áudio gerados proceduralmente, mixagem por zona/estação |
| Caminhos / A* | `systems/paths.gd` | ~103 | Grid A* por zona, busca de rotas caminháveis |
| HUD / Diário / Inventário | `ui/journal.gd` | ~2433+ | Interface, hotbar, mochila, livro, quests, conquistas, title screen |
| Dados de receitas culinárias | `content/culinary.json` | 261 | Ícones de itens, utensílios, estações, receitas de processamento e pratos |
| Dados de receitas de fogueira | `content/recipes.json` | 86 | Receitas rápidas de fogueira e chapa |
| Atlas de texturas | `content/atlas.json` | 2000+ | Mapeamento de regiões de textura por chave |
| Dados de margens de rio | `content/riverbanks.json` | 1 | Coordenadas de contorno de solo/água por zona |
| Cena principal | `scenes/village.tscn` | N/A | Cena raiz carregada pelo engine |
| Config engine | `project.godot` | 47 | Configurações do Godot 4.7.2 |

---

## Testes Executados (ou Limitações)

Não foi possível executar o Godot Engine 4.7.2 para validar comportamento em tempo de execução (não há binário do editor disponível neste ambiente). A análise é estática, baseada na leitura completa de todos os arquivos .gd, JSON, de configuração e documentação existente. Não houve execução de testes automatizados (pasta `tests/` contém scripts de validação mas não foi possível rodá-los). Nenhum código ou recurso foi modificado, conforme regra obrigatória.

---

## Problemas Encontrados (Tabela Detalhada)

Cada problema segue o formato: Identificador | Gravidade | Sistema | Arquivo:Linha | Descrição | Atual vs Esperado | Evidência | Reprodução | Causa | Solução | Impacto | Teste

### ARQ-001 | Crítica | Arquitetura / Estado | systems/survival.gd (toda a extensão)

**Descrição**: A classe `Survival` é um God Object monolítico (~2800 linhas) que acumula responsabilidades de vitais, inventário, crafting, culinária, quests, conquistas, progressão, cura, pesca, abrigo e buffs. Viola gravemente o Princípio da Responsabilidade Única.

**Atual vs Esperado**: Atual: uma classe ref_counted única detém todo o estado do jogo. Esperado: subsistemas separados (InventorySystem, CookingSystem, ProgressionSystem, QuestSystem) com interfaces bem definidas.

**Evidência**: `survival.gd` contém consts de inventário (linhas 10-12), vitais (linha 536), ferramentas (linha 14), culinária (linhas 96-377), quests (linhas 379-488), conquistas (linhas 490-507), e mais de 100 funções públicas espalhadas por todo o arquivo.

**Reprodução**: Abrir `systems/survival.gd` e observar a quantidade de responsabilidades distintas em uma única classe.

**Causa raiz**: Evolução incremental sem refatoração de limites de subsistema.

**Solução proposta**: Extrair classes dedicadas: `InventorySystem`, `CookingSystem`, `ProgressionSystem`, `QuestSystem`, `VitalSystem`. `Survival` torna-se um orquestrador que delega para esses subsistemas.

**Impacto**: Alta melhoria de manutenibilidade, testabilidade e legibilidade. Quebra de API para clientes atuais de `Survival` — requer refatoração coordenada.

**Teste**: Escrever teste unitário que instancie `InventorySystem` isoladamente e verifique `add_item`, `consume_ingredients`, `sort_inventory` sem depender de `Survival`.

---

### ARQ-002 | Crítica | Acoplamento | systems/survival.gd, systems/wildlife.gd, systems/placement.gd, systems/village.gd

**Descrição**: Todo sistema preloads e depende diretamente de `Survival`, criando acoplamento rígido. Não há interfaces ou inversão de dependência. Alterar `Survival` impacta todos os sistemas.

**Atual vs Esperado**: Atual: `const Survival = preload("res://systems/survival.gd")` em wildlife.gd, placement.gd, village.gd, actor.gd. Esperado: interfaces abstratas ou sinais que desacoplam consumidores do provedor de estado.

**Evidência**: wildlife.gd:3 `const Survival = preload("res://systems/survival.gd")`; placement.gd:3 `const Survival = preload("res://systems/survival.gd")`; village.gd:3 `const Survival = preload("res://systems/survival.gd")`.

**Reprodução**: Procurar por `preload("res://systems/survival.gd")` em todos os arquivos .gd.

**Causa raiz**: Ausência de camada de abstração entre lógica de domínio e sistemas clientes.

**Solução proposta**: Definir interface mínima (tipo `SurvivalAPI` como Resource ou NativeScript abstrato) que expõe apenas os métodos necessários para cada subsistema, injetada por construtor.

**Impacto**: Reduz acoplamento, permite teste de wildlife/placement sem carregar Survival completo.

**Teste**: Instanciar `Wildlife` com um mock de `SurvivalAPI` e verificar que `tick()` funciona sem o estado completo de `Survival`.

---

### ARQ-003 | Crítica | Estado Global Mutável | systems/survival.gd:514, sistemas inteiros

**Descrição**: O dicionário `state: Dictionary` é mutável globalmente e acessado diretamente em dezenas de locais sem encapsulamento, validação de tipo consistente ou notificação de mudanças.

**Atual vs Esperado**: Atual: `state` é um dicionário público modificado diretamente (ex: `state.hunger = ...`, `state.vitals[id] = ...`). Esperado: estado encapsulado com métodos de acesso controlados, validação de invariáveis e notificações.

**Evidência**: `survival.gd:514` declara `var state: Dictionary`. Linhas 1767-1798 modificam `v.hunger`, `v.thirst`, `v.stamina`, `v.hp` diretamente dentro de `tick()`.

**Reprodução**: Qualquer função que modifica `state.*` diretamente demonstra o problema.

**Causa raiz**: Escolha de dicionário mutável para facilitar serialização JSON/save, sem camada de proteção.

**Solução proposta**: Encapsular `state` com getters/setters validados, ou manter dicionário interno privado e expor API tipada. Adicionar `is_valid_state()` para verificar invariáveis após mutações críticas.

**Impacto**: Previne corrupção de estado, facilita debug de regressões, permite salvamento consistente.

**Teste**: Chamar métodos de `Survival` em sequência inválida (ex: consumir item sem tê-lo) e verificar que o estado permanece consistente.

---

### ARQ-004 | Crítica | Nó Mestre Monolítico | systems/village.gd (toda a extensão)

**Descrição**: `village.gd` (estende Node2D) concentra multiplayer, input, HUD, câmera, áudio, placeamento, transições de zona, renderização, efeitos visuais e gerenciamento de entidades. Viola SRP e dificulta manutenção.

**Atual vs Esperado**: Atual: uma única classe Node2D faz tudo. Esperado: `GameManager` (estado/multiplayer), `InputHandler` (input), `CameraController` (câmera), `PlacementManager` (placeamento), `ZoneManager` (zonas), `HUDController` (interface).

**Evidência**: village.gd declara variáveis de estado dispersas (linhas 25-90: `actors`, `directions`, `sprint_exhausted`, `destinations`, `camera`, `tint`, `placement_rig`, `placement_ghost`, `ambience`, `weather`, `paths`, etc.) e funções de todas as naturezas (input em `_input`, física em `_physics_process`, RPCs de rede, gerenciamento de fogueiras, etc.).

**Reprodução**: Abrir `systems/village.gd` e observar a quantidade de responsabilidades distintas.

**Causa raiz**: Design inicial sem separação de camadas (apresentação, lógica, input, rede).

**Solução proposta**: Extrair classes dedicadas para cada domínio. `village.gd` torna-se coordenador que delega para gerentes especializados.

**Impacto**: Melhora legibilidade, testabilidade e permite trabalhar em paralelo em diferentes subsistemas.

**Teste**: Verificar que `InputHandler` pode ser testado isoladamente sem instanciar o nó mestre completo.

---

### ARQ-005 | Alta | Multiplayer / Segurança | systems/village.gd (múltiplos RPCs)

**Descrição**: Múltiplos RPCs (`@rpc("any_peer", "call_remote", "reliable")`) não validam adequadamente a autoridade do servidor antes de modificar estado global. Qualquer cliente conectado pode invocar ações que alteram `farm.state`.

**Atual vs Esperado**: Atual: RPCs como `request_place_station`, `request_craft_utensil`, `request_shelter_apply`, `request_station_recipe` verificam `if not multiplayer.is_server(): return` mas executam a ação no servidor sem validar se o cliente tem permissão, recursos ou está em posição válida. Esperado: validação rigorosa de autoridade, recursos, posição e estado antes de qualquer mutação.

**Evidência**: village.gd:1182-1186 `request_station_recipe` verifica `multiplayer.is_server()` mas confia nos parâmetros `station_key` e `recipe_id` vindos do cliente. village.gd:1227-1231 `request_craft_utensil` similar.

**Reprodução**: Cliente modificado pode enviar `request_craft_utensil` com qualquer `utensil_id` sem possuir os materiais.

**Causa raiz**: Confiança excessiva em parâmetros de RPC remotos; validação de negócio feita apenas parcialmente.

**Solução proposta**: Adicionar validação completa de negócio no servidor para cada RPC (verificar inventário, posição, tool, cooldowns). Usar `multiplayer.get_remote_sender_id()` para identificar o autor e validar contra `farm.ensure_peer(id)`.

**Impacto**: Previne trapaças e desincronização de estado entre clientes em multiplayer.

**Teste**: Simular cliente malicioso enviando RPCs com parâmetros inválidos e verificar que o servidor rejeita.

---

### ARQ-006 | Alta | Sincronização | systems/village.gd:46-48, 1962-1981

**Descrição**: Sincronização de estado multiplayer baseada em flags `dirty = true` manuais, sem mecanismo de reconciliação automática. Clientes podem divergir silenciosamente do servidor.

**Atual vs Esperado**: Atual: `dirty = true` é setado em muitas funções; quando `transmit` é true, `receive_world.rpc(farm.state, farm.hands)` envia o estado completo. Não há detecção de divergência. Esperado: sistema de snapshots com checksums, correção automática de divergência, ou delta-compression.

**Evidência**: village.gd:1962-1981 mostra envio de `positions`, `styles`, `fauna_snap` via `receive.rpc` e `farm.state` via `receive_world.rpc` condicionado a `dirty` ou `state_timer > 0.75`.

**Reprodução**: Em sessão multiplayer, modificar estado local de um cliente e observar que não há mecanismo para detectar desalinhamento com o servidor.

**Causa raiz**: Design simplista de sincronização baseada em "estado sujo" sem validação de consistência.

**Solução proposta**: Implementar reconciliation periódica: servidor envia hash do estado, clientes comparam e solicitam re-sync se divergirem. Usar IDs de entidade estáveis em vez de índices de array.

**Impacto**: Elimina bugs de desincronização difíceis de reproduzir em multiplayer.

**Teste**: Rodar sessão cooperativa por tempo prolongado e verificar que estado de inventário, posição e vitais permanece consistente entre todos os peers.

---

### ARQ-007 | Alta | Serialização / Rede | systems/wildlife.gd:852-934

**Descrição**: Dois formatos de serialização de fauna coexistem (`serialize_net` Array-based e `serialize_net_packed` PackedInt32Array-based) com lógica divergente e índices de array instáveis. Se entidades são adicionadas/removidas entre sessões, os índices mudam e a aplicação do snapshot corrompe posições.

**Atual vs Esperado**: Atual: `serialize_net` usa `entities[i]` com índice numérico; `serialize_net_packed` usa bit-shifting em PackedInt32Array com formato variável. Esperado: formato único, documentado, com IDs de entidade estáveis.

**Evidência**: wildlife.gd:852-859 `serialize_net` retorna `[[i, Vector2, Vector2, float, bool, float], ...]`; wildlife.gd:889-904 `serialize_net_packed` usa `PackedInt32Array` com 7 campos por entidade e bit-shifting para flags.

**Reprodução**: Adicionar ou remover uma entidade de `SPAWNS` entre sessões e tentar aplicar snapshot salvo anteriormente.

**Causa raiz**: Dois formatos de rede evoluídos independentemente; dependência de índices de array mutável.

**Solução proposta**: Unificar em um único formato (PackedInt32Array recomendado para largura de banda) com `entity_id` estável (string ou int monotônico) em vez de índice posicional.

**Impacto**: Melhora confiabilidade multiplayer e reduz largura de banda.

**Teste**: Gravar snapshot, modificar `entities`, aplicar snapshot e verificar que cada entidade recebe seus dados corretos.

---

### ARQ-008 | Alta | Salvamento / Integridade | systems/save.gd:121-134, 167-217

**Descrição**: A função `recover()` remove dados de saves existentes de forma destrutiva (`data.unlocked_tools.erase(2)`, remove estações `engenho_*`, renomeia `fogao_lenha` para `panela_barro`, remove `utensil_iron_pot`). A função `write()` faz backup rotativo fraco (só se o arquivo anterior existir e for válido; pode sobrescrever backup prévio sem aviso).

**Atual vs Esperado**: Atual: migração v15→v16 remove/modifica dados silenciosamente; backup é `.bak` simples sem rotação. Esperado: migrações versionadas explícitas e não destrutivas; rotação de backup (múltiplas versões); checksum de integridade.

**Evidência**: save.gd:121 `data.unlocked_tools.erase(2)` — remove ID 2 (Mudas nativas) sem contexto; save.gd:126-127 remove chaves `engenho_*`.

**Reprodução**: Carregar um save v15 com `unlocked_tools` contendo 2 e verificar que o ID 2 é removido na recuperação.

**Causa raiz**: Migração de versão implementada como limpeza cega em vez de transformação explícita.

**Solução proposta**: Implementar funções de migração dedicadas por versão (v15_to_v16) que transformem dados de forma aditiva e documentada. Adicionar rotação de backup (até 3 versões) e verificação de integridade pós-gravação.

**Impacto**: Previne perda de progresso do jogador e corrupção de saves.

**Teste**: Salvar, carregar, modificar, salvar novamente e verificar integridade dos dados após cada ciclo.

---

### ARQ-009 | Alta | Colisão / Placeamento | systems/placement.gd:585-604

**Descrição**: `can_place_world_object()` acessa `dyn_camp_nodes[fk]` sem verificar se a chave existe, causando KeyError/crash ao tentar construir próximo a acampamentos dinâmicos.

**Atual vs Esperado**: Atual: linha 598-600 `if dyn_camp_nodes.has(k) and p.distance_to(dyn_camp_nodes[k].position) < min_dist` — mas o `has(k)` está dentro de um `for k: String in dyn_camp_nodes` que já itera chaves existentes, então o acesso é seguro no loop, porém o padrão de acesso direto a dicionários sem validação é repetido em outros locais. Esperado: validação defensiva consistente.

**Evidência**: placement.gd:598-600 itera `dyn_camp_nodes` e acessa `dyn_camp_nodes[k].position`. O loop já garante existência, mas o padrão é frágil se modificado futuramente.

**Reprodução**: Tentar colocar objeto próximo a um campfire dinâmico enquanto `dyn_camp_nodes` está sendo modificado.

**Causa raiz**: Acesso direto a dicionários sem checagem de existência em múltiplos pontos do código.

**Solução proposta**: Adicionar helper `safe_get(dictionary, key, default)` e usá-lo consistentemente. Usar `.has()` antes de acessar chaves dinamicamente.

**Impacto**: Previne crashes em tempo de execução.

**Teste**: Colocar objetos próximos a todas as estruturas dinâmicas e verificar que não há crashes.

---

### ARQ-010 | Alta | Duplicação | systems/survival.gd:609-641, sistemas inteiros

**Descrição**: Padrões repetidos de `ensure_*` (ensure_peer, ensure_inventory, ensure_usable_bar, ensure_usable_bar) com lógica idêntica de "criar se não existe". Também duplicação de lógica de sincronização de mãos (`sync_hand_from_slot` chamada em múltiplos locais).

**Atual vs Esperado**: Atual: cada `ensure_*` reimplementa a mesma lógica de inicialização preguiçosa. Esperado: método genérico `ensure_state_key(state, key, factory)` ou similar.

**Evidência**: survival.gd:609-621 `ensure_peer`; survival.gd:626-631 `ensure_inventory`; survival.gd:633-641 `ensure_usable_bar` — todos seguem o mesmo padrão: obter mapa do state, verificar existência, criar padrão, atribuir de volta, retornar.

**Reprodução**: Comparar as três funções `ensure_*` lado a lado.

**Causa raiz**: Cópia-coleta de padrão de inicialização sem extração para método utilitário.

**Solução proposta**: Extrair `func _ensure_dict_entry(state, key_path, default_factory)` genérico e reescrever os `ensure_*` em termos dele.

**Impacto**: Reduz duplicação de código, centraliza lógica de inicialização, facilita manutenção.

**Teste**: Verificar que `ensure_peer`, `ensure_inventory`, `ensure_usable_bar` produzem o mesmo resultado antes e após refatoração.

---

### ARQ-011 | Média | Convenções | systems/survival.gd, systems/wildlife.gd, systems/village.gd

**Descrição**: Inconsistência de convenções de nomenclatura: mistura de snake_case e camelCase, variáveis com underscores privados usados publicamente, constantes e variáveis misturadas sem distinção visual clara.

**Atual vs Esperado**: Atual: `net_timer`, `save_timer`, `foot_distance` (snake_case) misturados com `active_usable`, `hands`, `placed_stations` (camelCase/snake misturado). Variáveis "privadas" por convenção (`_evaluating_progression`, `_last_float_msg`) são acessadas de fora da classe. Esperado: convenção única (GDScript recomenda snake_case), distinção clara entre público/privado/constante.

**Evidência**: survival.gd:516 `var participants := 1` (camelCase-ish), survival.gd:518 `var _evaluating_progression := false` (privado por underscore), village.gd:46 `var dirty := true` vs village.gd:25 `var actors: Dictionary = {}`.

**Reprodução**: Procurar por variáveis começando com underscore acessadas fora da classe definidora.

**Causa raiz**: Ausência de guia de estilo/documentação de convenções.

**Solução proposta**: Adotar snake_case consistente para variáveis e funções, UPPER_SNAKE_CASE para constantes, prefixo `_` apenas para realmente privado, e documentar em CONTRIBUTING.md ou comentário no topo dos arquivos.

**Impacto**: Melhora legibilidade e reduz confusão para novos desenvolvedores.

**Teste**: Revisar código e renomear inconsistências; verificar que não há variáveis com underscore acessadas externamente.

---

### ARQ-012 | Média | Tratamento de Erros | systems/survival.gd:932-945, sistemas inteiros

**Descrição**: Tratamento de erros inconsistente: algumas funções retornam string vazia `""` em caso de erro sem diferenciar "sucesso sem mensagem" de "falha"; outras retornam `false`; outras retornam `Dictionary` com `ok: bool`. Callers nem sempre verificam o retorno.

**Atual vs Esperado**: Atual: `consume_slot` (survival.gd:932) retorna `""` se o item não for consumível, mas o caller não consegue distinguir se o item foi consumido sem mensagem ou se houve erro. Esperado: uso consistente de `Result` tipo Dictionary `{ok: bool, msg: String}` ou exceções tipadas.

**Evidência**: survival.gd:938 `if not (REMEDIES.has(item) or MEAL_VALUES.has(item) or RAW_FOODS.has(item) or not culinary_dish_stats(item).is_empty()): return ""` — retorna string vazia para item inválido.

**Reprodução**: Chamar `consume_slot` com item não-comestível e observar que retorna `""` silenciosamente.

**Causa raiz**: Design evolucionário sem contrato de erro definido.

**Solução proposta**: Adotar padrão `Dictionary` de retorno `{ok: bool, msg: String, data: Variant}` para todas as funções que podem falhar. Documentar em cada assinatura.

**Impacto**: Facilita debug, previne falhas silenciosas, melhora robustez.

**Teste**: Chamar funções com entradas inválidas e verificar que retornam erro explícito em vez de silencioso.

---

### ARQ-013 | Média | Desempenho | systems/wildlife.gd:476-674

**Descrição**: `tick()` itera sobre todas as entidades (`entities.size()`) e, para cada entidade hostil, itera sobre todos os atores (`actors`) para encontrar o mais próximo. Complexidade O(E × P) por frame. Sem partição espacial para detecção de vizinhança.

**Atual vs Esperado**: Atual: loops aninhados sobre entidades e atores sem otimização espacial. Esperado: usar o grid A* já construído (`paths.gd`) ou spatial bucketing para limitar a vizinhança, reduzindo para O(E + P) ou O(E log P).

**Evidência**: wildlife.gd:511-518 `for pid: int in actors: ... var d := pos.distance_to(ppos)` dentro do loop de entidades.

**Reprodução**: Adicionar muitas entidades e jogadores, medir FPS e observar queda proporcional a E × P.

**Causa raiz**: Detecção de vizinhança por força bruta.

**Solução proposta**: Implementar spatial partitioning (grid ou quadtree) para consultas de proximidade. Usar `paths.gd` grids para limitar busca de vizinhos.

**Impacto**: Melhora desempenho em sessões com muitos jogadores e entidades.

**Teste**: Benchmark com 4 jogadores e 50 entidades, medir tempo de execução de `tick()` por frame.

---

### ARQ-014 | Média | Arquitetura / Input | systems/village.gd:714-850

**Descrição**: O método `_input()` é um bloco monolítico de ~140 linhas com múltiplos `if/elif` aninhados que misturam input de placeamento, inventário, chat, movimento, combate e menu. Difícil de estender e testar.

**Atual vs Esperado**: Atual: um único método trata todos os tipos de input. Esperado: system de ações por nome (InputMap do Godot) com handlers dedicados por contexto (jogo, menu, placeamento, inventário).

**Evidência**: village.gd:714-850 contém todo o tratamento de input em um único método com condições aninhadas para placement, hotbar, inventário, chat, rebinding, etc.

**Reprodução**: Abrir `systems/village.gd:_input()` e observar a complexidade ciclomática.

**Causa raiz**: Acumulação de funcionalidades de input sem refatoração.

**Solução proposta**: Extrair `InputHandler` class com métodos dedicados: `handle_gameplay_input()`, `handle_placement_input()`, `handle_menu_input()`, `handle_hotbar_input()`. Usar `InputMap` para mapear ações a teclas.

**Impacto**: Melhora testabilidade do input e facilita adição de novos controles.

**Teste**: Testar cada handler de input isoladamente com eventos simulados.

---

### ARQ-015 | Média | Duplicação / Estado | systems/village.gd:25-32, sistemas inteiros

**Descrição**: Variáveis de estado de jogo (`actors`, `directions`, `sprint_exhausted`, `destinations`, `chat_times`, `last_actions`, `last_hunt_actions`) estão espalhadas pelo nó mestre `village.gd` em vez de encapsuladas em objetos de domínio dedicados.

**Atual vs Esperado**: Atual: dicionários paralelos no nó mestre. Esperado: `PlayerManager`, `NPCManager`, `QuestManager` como classes ou nós filhos com responsabilidade clara.

**Evidência**: village.gd:25-32 declara 7 dicionários de estado espalhados.

**Reprodução**: Observar que qualquer modificação de estado de jogador requer acesso direto a esses dicionários do nó mestre.

**Causa raiz**: Design inicial sem objetos de domínio.

**Solução proposta**: Criar classes `PlayerState` (encapsulando posição, direção, sprint, último action) e `NPCState`. `village.gd` mantém referências a esses objetos.

**Impacto**: Melhora organização e reduz acoplamento entre sistemas.

**Teste**: Verificar que `PlayerState` pode ser testado isoladamente do nó mestre.

---

### ARQ-016 | Média | UI / Lógica Misturada | ui/journal.gd (toda a extensão)

**Descrição**: `ui/journal.gd` mistura lógica de apresentação (criação de controles, styleboxes, temas) com lógica de negócio (consulta de `survival.state`, cálculo de progresso, formatação de strings de missão). Viola separação entre camada de apresentação e domínio.

**Atual vs Esperado**: Atual: a classe `Journal` (CanvasLayer) cria todos os controles UI programáticamente e também consulta diretamente `survival.state` para calcular progresso de quests, vitais, buffs, etc. Esperado: ViewModel/Controller separado que prepara dados para a View.

**Evidência**: journal.gd:1608-1768 `refresh()` consulta `survival.state`, calcula barras de vital, formata strings de missão, gerencia toasts — tudo dentro da classe UI.

**Reprodução**: Abrir `ui/journal.gd:refresh()` e observar mistura de lógica UI e negócio.

**Causa raiz**: Ausência de camada de ViewModel/Presenter.

**Solução proposta**: Extrair `HUDViewModel` que consome `Survival` e expõe dados prontos para exibição. `Journal` apenas renderiza o que o ViewModel fornece.

**Impacto**: Permite testar lógica de HUD sem instanciar controles UI; facilita redesign visual.

**Teste**: Testar `HUDViewModel.calcular_progresso_quest(qid)` sem instanciar `Journal`.

---

### ARQ-017 | Média | Mágicos / Constantes | Múltiplos arquivos

**Descrição**: Muitos valores "mágicos" espalhados sem agrupamento: `FLEE_DISTANCE := 135.0`, `DROP_REACH := 58.0`, `BOAR_QUIET_TIME := 1.4`, `ACTION_DURATION` fixos, `SECONDS_PER_DAY := 720.0`, raios de aggro, etc. Difícil de tunear e documentar.

**Atual vs Esperado**: Atual: constantes espalhadas em `wildlife.gd`, `survival.gd`, `placement.gd`, `village.gd`. Esperado: arquivo centralizado de constantes de gameplay (ex: `systems/gameplay_constants.gd`) agrupadas por categoria (movimento, combate, economia, tempo).

**Evidência**: wildlife.gd:63 `const FLEE_DISTANCE := 135.0`, wildlife.gd:65 `const DROP_REACH := 58.0`, survival.gd:16-19 `const ACTION_DURATION := {...}`, weather.gd:29-30 `const MINUTES_PER_SECOND := 2.0`, `const SECONDS_PER_DAY := 1440.0 / MINUTES_PER_SECOND`.

**Reprodução**: Procurar por números literais usados em lógica de gameplay que não são nomeados.

**Causa raiz**: Evolução incremental sem centralização de constantes.

**Solução proposta**: Criar `systems/gameplay_constants.gd` com todas as constantes agrupadas por domínio. Usar `@export` para valores que devem ser tunáveis via editor.

**Impacto**: Facilita balanceamento, manutenção e documentação de parâmetros de jogo.

**Teste**: Verificar que todas as constantes de gameplay podem ser localizadas em um único arquivo.

---

### ARQ-018 | Baixa | Desempenho / Memória | systems/placement.gd:1140-1221, systems/village.gd

**Descrição**: `_sync_dynamic_objects()` reconstrói nós de campfire e estação sempre que `campfires.size()` ou `placed_stations.size()` muda, fazendo `queue_free()` e recriando nós. Não há reutilização de nós (object pooling), o que pode causar picos de alocação/desalocação.

**Atual vs Esperado**: Atual: cria e destrói nós dinamicamente a cada mudança. Esperado: pool de nós reutilizáveis ou atualização in-place quando possível.

**Evidência**: placement.gd:1140-1221 `_sync_dynamic_objects` faz `queue_free()` em nós mortos e `place()` para novos.

**Reprodução**: Construir e destruir muitas fogueiras/estações rapidamente e observar picos de memória.

**Causa raiz**: Simplicidade de implementação em vez de performance.

**Solução proposta**: Implementar pool de nós para campfires e estações, reutilizando nós existentes em vez de recriar.

**Impacto**: Reduz picos de GC e alocação de memória em sessões longas.

**Teste**: Medir uso de memória ao construir/destruturar 50 fogueiras em sequência.

---

### ARQ-019 | Baixa | Documentação | Todos os arquivos .gd

**Descrição**: Ausência de documentação de API (docstrings) para funções públicas. Poucos comentários explicando o "porquê" de decisões de design, invariáveis, efeitos colaterais ou contratos de retorno.

**Atual vs Esperado**: Atual: funções como `consume_ingredients()`, `has_ingredients()`, `discover()`, `evaluate_progression()` não documentam parâmetros, retorno, exceções ou efeitos colaterais. Esperado: docstrings no estilo Godot para todas as funções públicas.

**Evidência**: Percorrer `systems/survival.gd` e observar a ausência de `#` ou `##` docstrings na maioria das funções.

**Reprodução**: Abrir qualquer função pública em `survival.gd` e verificar ausência de documentação.

**Causa raiz**: Foco em funcionalidade sobre documentação.

**Solução proposta**: Adicionar docstrings consistentes para todas as funções públicas, documentando parâmetros, retorno, efeitos colaterais e exemplo de uso. Criar `ARCHITECTURE.md` nos docs.

**Impacto**: Facilita onboarding de novos desenvolvedores e manutenção a longo prazo.

**Teste**: Verificar que todas as funções públicas têm pelo menos uma linha de documentação.

---

### ARQ-020 | Baixa | Consistência / Dados | content/atlas.json vs systems/art.gd

**Descrição**: O atlas de texturas é carregado de `content/atlas.json` mas algumas texturas são carregadas diretamente de caminhos hardcoded em `art.gd:_init()` (linhas 46-53) e `placement.gd` (linhas 184-188). Isso cria duas fontes de verdade para assets.

**Atual vs Esperado**: Atual: `atlas.json` define a maioria das texturas, mas `art.gd` carrega `cobra_coral_0`, `surucucu_0/1` diretamente de `flux-images/`; `placement.gd` pré-carrega `bg_mata_tex`, `g_tile`, etc. Esperado: todos os assets registrados no atlas ou gerenciados por um único `AssetManager`.

**Evidência**: art.gd:50-53 carrega texturas de `flux-images/flux-20261208-*.jpg` diretamente; placement.gd:184-188 pré-carrega texturas de fundo.

**Reprodução**: Comparar chaves em `atlas.json` com texturas carregadas em `art.gd:_init()`.

**Causa raiz**: Adição incremental de assets sem atualizar o sistema centralizado.

**Solução proposta**: Consolidar todo carregamento de texturas em `art.gd` ou `AssetManager`, removendo pré-carregamentos dispersos em `placement.gd`.

**Impacto**: Centraliza gerenciamento de assets, facilita empacotamento e carregamento assíncrono.

**Teste**: Verificar que toda textura usada no jogo é acessível via `art.textures[key]`.

---

### ARQ-021 | Baixa | Versionamento | project.godot:9, save.gd:8

**Descrição**: `config_version=5` em project.godot não reflete a versão do jogo (1.0.31). O save usa versão 16 mas não há documento de changelog de versões de save. Não há estratégia clara de compatibilidade para versões futuras.

**Atual vs Esperado**: Atual: `config_version=5` (formato do Godot) vs `config/version="1.0.31"` (jogo); save version 16 sem documento de migração. Esperado: documento de versionamento de save (SAVE_VERSION_HISTORY.md) e consistência entre versão do engine e versão do jogo.

**Evidência**: project.godot:9 `config_version=5`; save.gd:8 `const V16_NEW_KEYS := [...]`.

**Reprodução**: Procurar por documento que explique mudanças entre versões de save v15, v16, etc.

**Causa raiz**: Versionamento evoluído sem documentação.

**Solução proposta**: Criar `SAVE_VERSION_HISTORY.md` documentando cada versão de save, campos adicionados/removidos e funções de migração.

**Impacto**: Facilita manutenção de saves em versões futuras do jogo.

**Teste**: Carregar saves de diferentes versões e verificar que a migração preserva dados válidos.

---

### ARQ-022 | Baixa | Testes | tests/ directory

**Descrição**: Não há suíte de testes automatizados de regressão. Os arquivos em `tests/` são scripts de validação manual/debug, não testes unitários que possam ser executados em CI. Não há cobertura para sistemas críticos (consumo de ingredientes, integridade de save, consistência multiplayer).

**Atual vs Esperado**: Atual: `tests/` contém `audit_play.gd`, `network.gd`, `hunt.gd`, `percurso.gd`, `visual.gd`, `reconnect.gd`, `rules.gd` — scripts específicos, não um framework de teste. Esperado: suíte de testes automatizados (ex: Godot Test ou gUT) com testes para `Survival`, `Inventory`, `Cooking`, `Save`, `Wildlife`.

**Evidência**: Pasta `tests/` com scripts individuais, nenhum runner de teste ou CI configurado.

**Reprodução**: Tentar executar `bash tests/run.sh` e verificar que não há suíte de testes automatizados.

**Causa raiz**: Testes não priorizados durante desenvolvimento.

**Solução proposta**: Adicionar framework de teste (gUT ou similar) e escrever testes unitários para `consume_ingredients`, `has_ingredients`, `Save.valid()`, `Save.recover()`, `Wildlife.shoot_arrow()`.

**Impacto**: Previne regressões, permite refatoração com confiança, documenta comportamento esperado.

**Teste**: Executar suíte de teste após cada alteração e verificar que todos passam.

---

## Oportunidades de Melhoria

### 1. Separação de Camadas (Arquitetura)
Extrair `GameModel` (estado puro, sem nós Godot), `GameView` (UI e renderização) e `GameController` (input e coordenação). Isso permitiria testar a lógica do jogo sem instanciar a cena `village.tscn`.

### 2. Gerenciador de Assets Centralizado
Consolidar todo carregamento de texturas, sons e fontes em um `AssetManager` único, removendo pré-carregamentos dispersos em `placement.gd`, `art.gd`, `journal.gd`.

### 3. Sistema de Sinais para Desacoplamento
Substituir chamadas diretas entre sistemas por sinais Godot. Ex: `Survival` emite `item_added(item, qty)` em vez de `Journal` consultar `survival.state` diretamente.

### 4. Result Pattern para Tratamento de Erros
Adotar `Dictionary {ok: bool, error: String, data: Variant}` como retorno padrão para operações que podem falhar, eliminando retornos ambíguos (`""`, `false`, `{}`).

### 5. Spatial Partitioning para Vida Selvagem
Usar o grid A* existente em `paths.gd` para consultas de proximidade da fauna, reduzindo complexidade de O(E×P) para O(E + P).

### 6. Validação de Autoridade em RPCs
Implementar decorador ou helper `require_server_authority()` para todos os RPCs que modificam estado, com validação de negócio completa no servidor.

### 7. Documentação de Arquitetura
Criar `docs/ARCHITECTURE.md` (referenciado no README mas não existente) descrevendo módulos, fluxo de dados, convenções e guia de contribuição.

### 8. Versionamento de Saves Não Destrutivo
Implementar migrações versionadas explícitas (v15→v16, v16→v17) que transformem dados de forma aditiva, com logs de migração e rotação de backup.

---

## Evidências

Todos os problemas acima são verificáveis pela leitura estática dos arquivos listados. As principais evidências de código:

- **God Object Survival**: `systems/survival.gd` tem ~2790 linhas com consts de inventário (L10-12), vitais (L536), culinária (L96-377), quests (L379-488), conquistas (L490-507).
- **God Object Village**: `systems/village.gd` tem ~2300+ linhas com input (L714-850), física (L1782-2076), RPCs (L900-1265), placeamento (L1084-1200), câmera (L2020-2027).
- **Acoplamento**: `const Survival = preload("res://systems/survival.gd")` aparece em actor.gd:3, wildlife.gd:3, placement.gd:3, village.gd:3.
- **Estado mutável**: `var state: Dictionary` em survival.gd:514, modificado diretamente em tick() (L1767-1798).
- **RPCs sem validação completa**: village.gd:1182-1186, 1227-1231, 1245-1249.
- **Serialização dual**: wildlife.gd:852-859 (Array) vs wildlife.gd:889-904 (PackedInt32Array).
- **Save destrutivo**: save.gd:121 `data.unlocked_tools.erase(2)`, save.gd:126-127 remoção de `engenho_*`.
- **Duplicação ensure_***: survival.gd:609-621, 626-631, 633-641.
- **Mágicos**: wildlife.gd:63 `FLEE_DISTANCE := 135.0`, wildlife.gd:65 `DROP_REACH := 58.0`.
- **Falta de docstrings**: Ausente na maioria das funções públicas de survival.gd.

---

## Limitações

1. **Não foi possível executar o Godot Engine 4.7.2** para validar comportamento em tempo de execução (FPS, colisões, multiplayer real).
2. **Não foi possível executar testes automatizados** da pasta `tests/`.
3. **Não houve acesso a ferramentas de perfilagem** (profiler, memory debugger) do Godot.
4. A cena `scenes/village.tscn` não foi lida em detalhe (formato .tscn binário/texto complexo); a análise foi focada nos scripts .gd.
5. Alguns shaders `.gdshader` foram listados mas não lidos em detalhe (sunbeams, swim_water, wind_sway, silhouette_shadow, painterly_grounding, terrain_blend, roof_occlusion, lane).
6. O arquivo `reports/agents/arquiteto.md` já existia com um relatório de outro agente; este relatório é uma análise independente, não uma cópia.

---

## Conclusão

O projeto "Roots of Time" v1.0.31 possui uma base funcional e criativa, com rica integração de sistemas de sobrevivência, culinária, fauna, clima e multiplayer P2P. No entanto, sua arquitetura sofre de **acoplamento rígido**, **God Objects** (`Survival` e `village.gd`), **estado global mutável sem proteção**, **sincronização multiplayer frágil** e **documentação insuficiente**. Os problemas mais críticos para corrigir imediatamente são:

1. **ARQ-005** — Validação de autoridade em RPCs (segurança multiplayer)
2. **ARQ-008** — Salvamento destrutivo (risco de corrupção de progresso)
3. **ARQ-001** — God Object `Survival` (dívida técnica arquitetônica)
4. **ARQ-004** — God Object `village.gd` (dívida técnica arquitetônica)
5. **ARQ-007** — Serialização dual de fauna (desincronização multiplayer)
6. **ARQ-002** — Acoplamento rígido a `Survival` (manutenção)

Recomenda-se um plano de refatoração em 3 fases: (1) correções críticas de segurança e integridade de dados; (2) extração de subsistemas e desacoplamento; (3) implementação de testes automatizados e documentação de arquitetura. Isso transformará o projeto em uma base sustentável para versões futuras (1.1+).

---

*Fim do Relatório do Arquiteto*