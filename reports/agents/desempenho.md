# Relatório de Desempenho - Roots of Time

**Projeto**: Roots of Time — Jogo 2D side-scroller de sobrevivência com tema amazônico brasileiro  
**Engine**: Godot 4.7.2 (`config_version=5`, `config/version="1.0.31"`)  
**Versão**: 1.0.31  
**Data da análise**: 2026-12-08  
**Agente**: Agente de Desempenho (CPU, GPU, MEMÓRIA, CARREGAMENTO E OTIMIZAÇÃO)  
**Escopo**: TODOS os aspectos do projeto (mesmo os listados na especialidade prioritária)  
**Arquivo de saída**: `reports/agents/desempenho.md`  
**Regra respeitada**: Nenhum código ou recurso foi modificado. Análise estática de leitura completa.

---

## 1. Resumo Executivo

O projeto Roots of Time v1.0.31 é um jogo 2D side-scroller em Godot 4.7.2 com renderer **GL Compatibility**, janela base 1280×720, modo de estiramento `canvas_items`/`expand`, e pool de workers limitado a **2 threads** (`project.godot:45-47`). A análise estática completa de scripts, cenas, shaders, assets, importações, conteúdo JSON e configuração revelou:

- **CPU**: pontos quentes confirmados em `wildlife.tick()` (busca de vizinho por força bruta O(E×P)), `actor.pose()` (re-pintura de sprite + `queue_redraw()` a cada frame), `wildlife.sync_visuals()` (re-pintura por entidade movimentada), `hud.refresh()` a cada physics frame, salvamento automático a cada 14 s na thread principal com cópia profunda do estado, e sincronização de rede que envia o dicionário `farm.state` completo periodicamente.
- **GPU**: shaders de fragmento relativamente pesados executados em superfícies grandes (`terrain_blend` com múltiplas leituras `texture()`/`textureLod()`, `silhouette_shadow` com 5 amostras por pixel, `sunbeams` em ColorRect fullscreen), além de `CanvasModulate` fullscreen a cada frame. Não há evidência de culling/offscreen: todos os sprites do mundo permanecem na árvore independentemente da câmera.
- **Memória/RAM e VRAM**: todas as ~52 planilhas de textura (~38 MB no disco) são **pré-carregadas no boot** (`art.gd:6-44`), sem compressão de textura (`compress/mode=0` nos `.import`) e com `vram_texture=false`. Áudio procedural gerado em RAM no `_init` (`sound.gd`, `ambience.gd`). Dicionário de estado `state` cresce com o tempo de jogo (inventário expansível além de `INV_SLOTS`, `storage` ilimitado, `hunting_drops`, `placed_stations`, `cooked_dishes`, `book`).
- **Carregamento/inicialização**: carregamento upfront agressivo sem streaming assíncrono; `FileAccess` de JSON no nível da classe em `survival.gd:510-511`.
- **Estabilidade de frame time**: churn de nós por ação (partículas one-shot, Labels de texto flutuante, Tweens, Line2D/Sprite2D de tiro de arco) gera pressão de alocação/GC ao longo de sessões prolongadas.
- **Multiplayer**: ENet P2P, até 4 jogadores (`MAX_PLAYERS := 4`), sincronização baseada em flags `dirty`, envio de estado completo sem delta-compressão, sem validação de autoridade em vários RPCs (segurança, não estritamente desempenho, mas impacta consistência e largura de banda).
- **Não há evidência de vazamento de memória clássico por referências circulares**, mas há **crescimento não delimitado de estruturas de dados** (`state.storage`, inventário expansível) que se comporta como vazamento lógico em sessões longas.

A seguir, os problemas detalhados, divididos em **confirmados** (evidência direta em código) e **suspeitas** (indícios fortes de análise estática, sem execução/profilador disponível — este ambiente não possui binário Godot 4.7.2 para medições de FPS, frame time, profiler ou memory debugger; cf. limitações dos relatórios dos colegas).

---

## 2. Metodologia e Escopo

- Leitura estática completa de: `project.godot`, `scenes/village.tscn`, todos os scripts em `systems/` (38 arquivos .gd), `ui/journal.gd`, `content/*.json`, todos os `.gdshader`, amostras de `.import` de assets, relatórios dos colegas (arquiteto, programador, visual, revisor) e `RELATORIO_PRINCIPAL.md`.
- Não foi executado o Godot Engine; não há medições de FPS, frame time, uso de GPU ou memoria em tempo de execução. Todas as afirmações de "confirmado" derivam de leitura direta do código-fonte e configurações. Afirmações de "suspeita" são derivadas de padrões de código sem validação de runtime.
- Não houve modificação de código ou recursos, conforme regra obrigatória.

---

## 3. Configuração de Runtime Relevante (`project.godot`)

| Parâmetro | Valor | Implicação de desempenho |
|---|---|---|
| `renderer/rendering_method` | `gl_compatibility` (linha 31) | Renderer Forward compatível; não é o mais rápido para 2D massivo, mas adequado. Sem MSAA configurado. |
| `window/size` | 1280×720 (linhas 24-25) | Resolução base modesta. |
| `window/stretch/mode` | `canvas_items` (linha 26) | Escalonamento de itens de canvas; custo de transformação por item. |
| `window/stretch/aspect` | `expand` (linha 27) | Pode renderizar áreas fora da visão base dependendo da janela. |
| `worker_pool/max_threads` | 2 (linhas 45-47) | Baixo paralelismo; lógica de jogo é essencialmente single-thread na main thread. |
| `shader_globals` | `forest_sunlight`, `flood_level` (linhas 36-43) | Parâmetros globais de shader atualizados a cada frame em `village.gd`. |
| `config/features` | `"4.7", "GL Compatibility"` (linha 20) | Sem features de Vulkan/Forward+; pipeline 2D simples. |
| Ausente | `vsync` / `viewport/vsync` | Não configurado → comportamento depende do driver/SO; risco de GPU rodar sem limite de quadros. |

---

## 4. Inventário de Recursos (evidência de base)

- **assets/**: 164 arquivos, ~38 MB no disco (`du -sh assets/`). Principais: `amazon_elders.webp` (2,5 MB), `amazon_actions.png` (2,3 MB), `brazilian_culinary.png` (1,7 MB), `amazon_scenery.png` (1,6 MB), `cabin_stages.png` (1,5 MB).
- **flux-images/**: 4 JPEGs gerados via FLUX.3 (512×512 cada, total ~190 KB) usados como frames de `cobra_coral`/`surucucu` (`art.gd:50-53`).
- **content/**: `atlas.json` (56 KB, **677 chaves** em 52 planilhas/sheets), `culinary.json` (36 KB), `recipes.json` (1,2 KB), `riverbanks.json` (4 KB).
- **Audio**: `terreiro.ogg` (música, pré-carregado em `ambience.gd:142`); 34 SFX gerados proceduralmente em RAM em `sound.gd:_init()`; 5 loops ambientes gerados proceduralmente em `ambience.gd` (WAV de 2,5–4 s a 22050 Hz mono).

**Importação de textura (amostra confirmada)**: `.import` de `amazon_survivors.png`, `aldeia.webp`, `amazon_elders.webp` mostram `compress/mode=0`, `compress/high_quality=false`, `mipmaps/generate=false` (ou true para `aldeia`), `vram_texture=false`. Isso indica **texturas sem compressão de formato de bloco**, armazenadas descompactadas em memória, com upload sob demanda (não residentes persistentes em VRAM).

---

## 5. Problemas Confirmados de Desempenho

### PERF-001 | Crítica | CPU | vida selvagem | systems/wildlife.gd:476-521 (especialmente 511-518)

**Descrição**: `wildlife.tick()` itera sobre todas as entidades (`entities`, 31 spawns em `SPAWNS`) e, para cada entidade, itera sobre todos os atores (`actors`) para encontrar o mais próximo (detecção de vizinhança por força bruta). Além disso, a detecção de observação do Livro (linhas 526-535) itera novamente sobre todos os atores para cada entidade. Complexidade O(E × P) por frame, onde E = entidades de fauna e P = jogadores/atores. Não há partição espacial (o grid A* em `paths.gd` existe mas não é usado para consultas de proximidade da fauna).

**Comportamento atual vs esperado**: Atual: loops aninhados sobre entidades e atores a cada physics frame. Esperado: consultas de vizinhança limitadas por zona/grade espacial, reduzindo para O(E + P) ou O(E log P).

**Evidência**: `wildlife.gd:511-518`:
```
for pid: int in actors:
    var ppos: Vector2 = actors[pid].position
    if indoor_check.call("home", ppos): continue
    var d := pos.distance_to(ppos)
    if d < nearest_dist: ...
```
e `wildlife.gd:526-535` (loop `for peer: int in actors` dentro do loop de entidades).

**Passos para reprodução**: Iniciar o jogo, andar pelo mundo e observar custo de CPU do `tick()` da fauna; adicionar mais entidades/atores fará o custo crescer quadraticamente. Não pôde ser medido (sem binário Godot), mas confirmado por leitura de código.

**Causa raiz**: Detecção de proximidade por força bruta sem estrutura espacial.

**Solução proposta**: Usar o grid A* existente (`paths.gd`) ou um grid/quadtree de buckets espaciais para consultas de proximidade, processando apenas entidades nas zonas ativas dos jogadores.

**Impacto**: Reduz consumo de CPU, especialmente com mais jogadores e fauna; melhora estabilidade do frame time.

**Teste para validação**: Benchmark de `wildlife.tick()` com 4 jogadores e 30+ entidades medindo tempo de execução por frame (ms) antes e depois.

---

### PERF-002 | Alta | CPU | personagem/animação | systems/actor.gd:172-173 e 292

**Descrição**: `actor.pose()` chama `art.paint(figure, key, target_h)` toda vez que o quadro/frame ou a escala mudam (linha 172-173), o que acontece a cada frame enquanto o personagem se move/anima. `art.paint` reassocia textura, escala e offset do Sprite2D. Além disso, `queue_redraw()` é chamado ao final de **cada** execução de `pose()` (linha 292), forçando redraw do nó do personagem a cada frame, para o jogador local e para todos os atores remotos (iterados em `village.gd:_physics_process`, linhas 1793-1900).

**Comportamento atual vs esperado**: Atual: re-pintura e redraw do sprite do personagem a cada frame. Esperado: atualizar textura/escala apenas quando o frame realmente mudar e evitar `queue_redraw()` desnecessário quando nada mudou.

**Evidência**: `actor.gd:172-173`:
```
if figure.centered or facing_key != key or not is_equal_approx(...):
    art.paint(figure, key, target_h)
```
e `actor.gd:292`: `queue_redraw()` incondicional no final de `pose()`. `village.gd:1803` e `1899` chamam `avatar.pose(...)` para cada peer a cada frame.

**Passos para reprodução**: Mover o personagem; `pose()` roda a cada physics frame com `queue_redraw()`.

**Causa raiz**: Atualização visual a cada frame sem detecção de mudança mínima; `queue_redraw()` fora de condição de mudança.

**Solução proposta**: Guardar `key` e `target_h` anteriores e chamar `art.paint`/`queue_redraw()` apenas quando houver mudança real; agrupar atualizações de atores remotos.

**Impacto**: Reduz chamadas de CanvasItem e redraws por frame; relevante com 4 jogadores remotos.

**Teste para validação**: Contar chamadas a `art.paint` e `queue_redraw` por segundo durante movimento; devem ocorrer apenas em mudança de frame.

---

### PERF-003 | Alta | CPU | vida selvagem | systems/wildlife.gd:950-1032 (especialmente 973-986)

**Descrição**: `wildlife.sync_visuals()` é chamado a cada frame (via `village.gd:1806` no modo conectado e `village.gd:1914` no modo individual) e, para cada entidade em movimento cujos frames mudam, chama `art_ref.paint(spr, desired_key, height)` (linha 983) e também repinta a sombra de silhueta (linha 985). Isso reconfigura Sprite2D e escala por entidade, a cada frame de movimentação.

**Comportamento atual vs esperado**: Atual: repintura de sprite e sombra por entidade animada a cada frame. Esperado: repintar apenas quando o frame de animação mudar.

**Evidência**: `wildlife.gd:977-986` — `if ent.get("frame_key", "") != desired_key and art_ref != null: art_ref.paint(...)`; a condição protege, mas `sync_visuals` roda a cada frame e `ent.anim_phase` avança a cada frame (linhas 618-619, 975), fazendo a troca de frame ocorrer frequentemente. `village.gd:1806` e `1914` chamam `sync_visuals` a cada physics frame.

**Passos para reprodução**: Fauna se movendo na tela; `sync_visuals` executa a cada frame.

**Causa raiz**: Atualização visual vinculada ao loop de tick sem throttling por mudança de frame.

**Solução proposta**: Executar `sync_visuals` apenas quando `anim_phase` mudar de frame inteiro, ou limitar a taxa de atualização visual da fauna (ex: a cada 2-3 frames).

**Impacto**: Reduz operações de CanvasItem por frame, especialmente com muitas entidades na tela.

**Teste para validação**: Medir chamadas a `art.paint` dentro de `sync_visuals` por segundo com fauna em movimento.

---

### PERF-004 | Alta | RAM/VRAM | texturas | assets/*.import (todos)

**Descrição**: As texturas são importadas sem compressão de formato de bloco (`compress/mode=0`) e com `vram_texture=false`. Com ~38 MB de assets no disco (PNG/WebP), a representação descompactada (RGBA8) na memória pode ser várias vezes maior. Como todos são pré-carregados no boot (veja PERF-005), ocupam RAM constantemente. Texturas ativamente renderizadas são enviadas para a GPU (VRAM) mesmo com `vram_texture=false`, que apenas evita residência persistente — não elimina o custo de upload e uso.

**Comportamento atual vs esperado**: Atual: texturas descompactadas em RAM e enviadas à GPU conforme usadas. Esperado: usar compressão de textura (ETC2/S3TC/ASTC conforme alvo) e mipmaps para reduzir VRAM e largura de banda de memória, especialmente em planilhas grandes.

**Evidência**: `assets/amazon_survivors.png.import:18-26` (`compress/mode=0`, `mipmaps/generate=false`), `assets/aldeia.webp.import:18-27`; `metadata={ "vram_texture": false }` em todos os amostrados.

**Passos para reprodução**: Inspecionar qualquer `.import` de textura; observar ausência de compressão e mipmaps.

**Causa raiz**: Presets de importação padrão sem compressão, aplicados a todos os assets.

**Solução proposta**: Ativar compressão de textura adequada à plataforma alvo e gerar mipmaps para planilhas grandes; revisar `vram_texture` para texturas estáticas de UI/fundo.

**Impacto**: Reduz consumo de RAM e VRAM e largura de banda de memória da GPU.

**Teste para validação**: Comparar uso de memória de texturas (Godot debugger/monitor) antes e depois da compressão.

---

### PERF-005 | Alta | Carregamento/inicialização | CPU, RAM | systems/art.gd:6-53, systems/survival.gd:510-511, systems/village.gd:3-23

**Descrição**: Carregamento upfront agressivo no boot:
- `art.gd:_init()` faz `preload()` de **52 planilhas de textura PNG** (`PNG_SHEETS`, linhas 6-44) + carrega 4 JPEGs do flux-images + parseia `content/atlas.json` (56 KB, 677 chaves) via `FileAccess` (linha 54).
- `survival.gd` executa `FileAccess.get_file_as_string` + `JSON.parse_string` de `recipes.json` e `culinary.json` no **nível da classe** (linhas 510-511), ou seja, no primeiro carregamento do script.
- `village.gd` pré-carrega todos os subsistemas (`survival`, `placement`, `actor`, `save`, `ui/journal`, `weather`, `wildlife`) nas linhas 3-9.

Não há carregamento assíncrono (`load_threaded_request`/`ResourceLoader`) nem descarregamento de zonas não ativas.

**Comportamento atual vs esperado**: Atual: tudo carregado no boot antes da primeira cena. Esperado: carregamento assíncrono/streaming de assets por zona, com tela de carregamento e descarregamento do não usado.

**Evidência**: `art.gd:6-44` (52 `preload`), `art.gd:54` (`FileAccess.get_file_as_string("res://content/atlas.json")`), `survival.gd:510-511` (JSON no nível da classe), `village.gd:3-23` (todos os preloads).

**Passos para reprodução**: Iniciar o jogo; todo o conjunto de assets e scripts é carregado antes de `village.tscn` ficar pronto.

**Causa raiz**: Design de carregamento upfront sem streaming.

**Solução proposta**: Migrar para carregamento assíncrono por zona/necessidade, mantendo apenas assets iniciais no boot; usar `ResourceLoader.load_threaded_request` com tela de carregamento.

**Impacto**: Reduz tempo de inicialização e pico de RAM no boot.

**Teste para validação**: Medir tempo desde o lançamento até a cena pronta (time-to-ready) e pico de RAM no boot.

---

### PERF-006 | Alta | CPU (main thread) | salvamento/persistência | systems/village.gd:1958-1961, systems/save.gd:167-217 (especialmente 171)

**Descrição**: Salvamento automático a cada 14 segundos (`save_timer >= 14.0`, `village.gd:1958`) executado na **thread principal** via `Save.write(farm)`. `Save.write` faz uma **cópia profunda** de todo o dicionário `state` (`survival.state.duplicate(true)`, `save.gd:171`), limpa jobs de pesca, move inventários de outros peers para `storage`, e grava arquivo via `FileAccess` (`.tmp`, `flush`, `close`, `rename`) — tudo síncrono na main thread.

**Comportamento atual vs esperado**: Atual: I/O de arquivo síncrono e cópia profunda do estado a cada 14 s, podendo causar hitches (espichos de frame time). Esperado: salvamento assíncrono em thread/worker, com delta de estado ou cópia fora da main thread.

**Evidência**: `village.gd:1958-1961`:
```
if save_timer >= 14.0:
    save_timer = 0.0
    if not test_mode and not Save.write(farm): ...
```
`save.gd:171`: `var saved: Dictionary = survival.state.duplicate(true)` e `save.gd:205-212` (abrir `.tmp`, `store_var`, `flush`, `close`, `rename`).

**Passos para reprodução**: Jogar por mais de 14 s; observar hitch periódico a cada 14 s (não mensurável sem profiler, mas confirmado por código).

**Causa raiz**: Salvamento síncrono e completo na thread principal.

**Solução proposta**: Executar `Save.write` em `WorkerThreadPool` (Godot 4) ou `Thread`, com cópia do estado fora da main thread; considerar salvamento incremental/delta.

**Impacto**: Elimina hitches periódicos de frame time; importante para sessões longas e multiplayer.

**Teste para validação**: Medir tempo de execução de `Save.write` e observar ausência de hitch de frame a cada 14 s.

---

### PERF-007 | Alta | CPU/Rede | multiplayer/sincronização | systems/village.gd:1786-1787, 1962-1981, systems/wildlife.gd:852-934

**Descrição**: Sincronização de rede a cada ~0,085 s (`net_timer >= 0.085`, `village.gd:1786`). Quando há peers, envia `receive.rpc(positions, styles, wildlife.serialize_net_packed(active_zones), farm.state.time)` a cada transmissão, e `receive_world.rpc(farm.state, farm.hands)` quando `dirty` ou `state_timer > 0.75` — ou seja, o **dicionário `farm.state` completo** é serializado e enviado pela rede periodicamente (village.gd:1978-1981). `serialize_net_packed` itera **todas** as entidades (31) mesmo que filtre por zonas ativas (wildlife.gd:889-904). Não há delta-compressão nem checksum de reconciliação.

**Comportamento atual vs esperado**: Atual: serialização e envio do estado completo (dicionário grande e aninhado) na rede a intervalos fixos. Esperado: delta-compressão, envio apenas do modificado, e taxa de envio adaptativa.

**Evidência**: `village.gd:1968-1981` (montagem de `positions`, `styles`, `receive.rpc`, `receive_world.rpc(farm.state, ...)`), `village.gd:1786` (transmissão a cada 0.085 s), `wildlife.gd:889-904` (`serialize_net_packed` itera `entities.size()`).

**Passos para reprodução**: Sessão cooperativa com 2-4 jogadores; observar tráfego de rede contínuo mesmo sem ações dos jogadores (estado completo reenviado).

**Causa raiz**: Sincronização por estado completo (snapshot) sem delta.

**Solução proposta**: Enviar apenas campos alterados (delta), aumentar o intervalo quando ocioso, e usar IDs de entidade estáveis em vez de índices de array.

**Impacto**: Reduz largura de banda, CPU de serialização/desserialização e risco de desincronização em multiplayer.

**Teste para validação**: Medir bytes/segundo de rede em sessão ociosa e com 4 jogadores; deve ser substancialmente menor com delta.

---

### PERF-008 | Média | CPU/memória (churn) | partículas/efeitos por ação | systems/village.gd:1299-1319 (_spawn_foot_dust), 1561-1593 (spawn_float_text), 1636-1639 (feedback Tween), 1056-1077 (show_arrow_shot)

**Descrição**: Cada ação do jogador cria nós temporários: `CPUParticles2D` one-shot para poeira de passo (`_spawn_foot_dust`, linha 1301), `Label` + `Tween` para texto flutuante (`spawn_float_text`, linha 1569), `Tween` de quique em props (`feedback`, linhas 1637-1639), e `Line2D` + `Sprite2D` + `Tween` para tiro de arco (`show_arrow_shot`, linhas 1056-1077). Todos usam `queue_free()` ao terminar (sinais `finished`). Passos geram poeira a cada ~43 px de caminhada (`village.gd:1988-1995`), criando churn constante de nós.

**Comportamento atual vs esperado**: Atual: criação e destruição de nós por ação/frame de movimento. Esperado: reutilizar objetos (pool) ou limitar taxa de criação de partículas/texto.

**Evidência**: `village.gd:1301` (`CPUParticles2D.new()` por passo), `village.gd:1569` (`Label.new()` por texto flutuante), `village.gd:1056-1077` (nós + Tween por tiro de arco).

**Passos para reprodução**: Caminhar continuamente (poeira a cada ~43 px) e usar ações que geram texto flutuante/Tween; observar criação de nós na árvore.

**Causa raiz**: Sem object pooling para efeitos transitórios.

**Solução proposta**: Implementar pool de `CPUParticles2D` e Labels reutilizáveis; limitar textos flutuantes simultâneos.

**Impacto**: Reduz alocação/GC e picos de frame time em sessões longas, especialmente com muitos jogadores/actions.

**Teste para validação**: Contar nós criados/destruídos por minuto de jogo ativo; deve ser limitado após o pool.

---

### PERF-009 | Média | CPU | vida selvagem ambiental | systems/wildlife.gd:353-460 (`tick_ambient`)

**Descrição**: `tick_ambient()` itera sobre **toda** a fauna ambiental (`ambient_fauna`, dezenas de criaturas: macacos, araras, botos, peixes, sapos, borboletas, abelhas, besouros, cupins, formigas, nuvens de mosquitos) a cada frame, atualizando posições visuais via senos/cossenos (`now * spd`, `sin`, `cos`). Além disso, `ambient_motes` (6 emissores de partículas CPU) e `mosquito_clouds` (3 emissores CPU) são atualizados a cada frame.

**Comportamento atual vs esperado**: Atual: atualização de posição de toda a fauna ambiental a cada frame, independentemente de estar na tela. Esperado: atualizar apenas entidades nas zonas ativas/visíveis e reduzir taxa quando offscreen.

**Evidência**: `wildlife.gd:369-448` (loop `for af: Dictionary in ambient_fauna` com matemática de posição a cada frame), `wildlife.gd:357-367` (loop `ambient_motes`), `wildlife.gd:450-454` (mosquito clouds). Há tentativa de culling por zona (linhas 372-374) mas a iteração é sobre todos.

**Passos para reprodução**: Observar `tick_ambient` executando para fauna fora da visão da câmera.

**Causa raiz**: Atualização visual de fauna ambiental sem culling por visibilidade/zonas.

**Solução proposta**: Atualizar fauna ambiental apenas quando na zona ativa ou visível, e reduzir frequência de atualização visual (ex: a cada N frames) para entidades offscreen.

**Impacto**: Reduz CPU em áreas com muita fauna ambiental.

**Teste para validação**: Medir tempo de `tick_ambient` com e sem fauna fora da zona ativa.

---

### PERF-010 | Média | RAM (sessões longas) | persistência/estado | systems/save.gd:1825-1848, systems/survival.gd:815-839

**Descrição**: Dois fatores de crescimento não delimitado da memória:
1. `Save.release()` (`save.gd:1825-1848`) desloca todo o inventário de um jogador desconectado para `state.storage` sem limite de tamanho; `storage` cresce indefinidamente em sessões longas/multiplayer com muitas entradas/saídas.
2. `Survival.add_item()` expande o inventário além de `INV_SLOTS (12)` adicionando 4 slots extras quando cheio (`survival.gd:834-837`), e `has_space_for()` sempre retorna `true` (`survival.gd:804-805`).

**Comportamento atual vs esperado**: Atual: `storage` sem limite e inventário expansível dinamicamente. Esperado: limite rígido de `INV_SLOTS` e `storage` com teto ou limpeza periódica.

**Evidência**: `save.gd:1825-1848` (loop `for _c in range(cnt): state.storage.append(nm)`), `survival.gd:834-837` (`inv.append(...)` 4 vezes), `survival.gd:804-805` (`has_space_for` retorna `not item.is_empty()`).

**Passos para reprodução**: Jogar sessão longa com múltiplos jogadores entrando/saindo; `storage` cresce sem parar.

**Causa raiz**: Ausência de limite de capacidade em estruturas de acumulação.

**Solução proposta**: Aplicar `INV_SLOTS` rigorosamente em `add_item`; impor teto em `state.storage` (ex: descartar ou compactar o mais antigo).

**Impacto**: Evita crescimento de RAM sem limite em sessões prolongadas.

**Teste para validação**: Medir tamanho de `state.storage` e `inventories` ao longo de uma sessão longa simulada.

---

### PERF-011 | Média | CPU | construção/placeamento | systems/placement.gd:1140-1221 (`_sync_dynamic_objects`)

**Descrição**: `_sync_dynamic_objects()` reconstrói nós de fogueiras e estações sempre que `campfires.size()` ou `placed_stations.size()` muda, fazendo `queue_free()` em nós mortos (`placement.gd:1146`, `1152`) e `place()` para novos (`1162`). Não há reutilização de nós (object pooling), gerando alocação/desalocação de nós a cada construção/destruição.

**Comportamento atual vs esperado**: Atual: criar/destruir nós por mudança de construção. Esperado: pool de nós reutilizáveis ou atualização in-place.

**Evidência**: `placement.gd:1140-1221` (loop `dead_camps` com `queue_free` e criação de novos nós via `place`).

**Passos para reprodução**: Construir e destruir várias fogueiras/estações rapidamente; observar churn de nós.

**Causa raiz**: Implementação simples sem pool de objetos.

**Solução proposta**: Pool de nós para campfires e estações, atualizando propriedades in-place quando possível.

**Impacto**: Reduz picos de alocação e pressão do GC durante construção/remoção frequente.

**Teste para validação**: Medir alocações de nós ao construir/destruir 50 fogueiras em sequência.

---

### PERF-012 | Média | GPU | shaders de fragmento | systems/terrain_blend.gdshader, systems/silhouette_shadow.gdshader

**Descrição**: Shaders relativamente pesados executados por fragmento:
- `terrain_blend.gdshader`: múltiplas chamadas `texture()` e `textureLod()` (`linhas 23, 48, 61, 76, 79, 91`), operações de ruído/seno/cosseno, mistura de camadas (grama/água/solo), usado para pintar o chão.
- `silhouette_shadow.gdshader`: 5 amostras de textura por fragmento para penumbra suavizada (`linhas 25-29`), aplicado a sombras de cada árvore/arbusto/entidade.

**Comportamento atual vs esperado**: Atual: shaders de fragmento com várias leituras de textura executados em superfícies grandes do cenário. Esperado: simplificar ou fazer bake de partes do custo (ex: sombreamento pré-calculado), reduzir amostras.

**Evidência**: `systems/terrain_blend.gdshader:23, 48, 61-79, 91` (múltiplas `texture`/`textureLod` e `sin`/`cos`), `systems/silhouette_shadow.gdshader:25-29` (5 `texture()` amostras).

**Passos para reprodução**: Inspecionar shaders; observar que cada pixel do chão e cada sombra faz múltiplas leituras de textura.

**Causa raiz**: Shaders de fragmento complexos para efeitos visuais em 2D.

**Solução proposta**: Reduzir amostras de textura no `silhouette_shadow` (ex: 3 em vez de 5) e limitar `textureLod` no `terrain_blend`; considerar atlas combinado para reduzir trocas de textura.

**Impacto**: Reduz carga de GPU (fragment shader), importante em dispositivos de baixo alcance.

**Teste para validação**: Medir tempo de GPU/fragmento com profiler do Godot (quando disponível) antes e depois.

---

### PERF-013 | Média | GPU | shader fullscreen | systems/village.gd:2177-2193, systems/sunbeams.gdshader

**Descrição**: `sunbeams_rect` é um `ColorRect` com `PRESET_FULL_RECT` (`village.gd:212-213`) coberto por um shader de fragmento (`sunbeams.gdshader`) que calcula `sin`, `smoothstep`, `pow` por pixel (`systems/sunbeams.gdshader:13-22`). Quando os feixes estão visíveis (`show_beams`, linha 2178), este shader fullscreen roda a cada frame com atualização de parâmetros (`intensity`, `beam_color`, `cam_center`, `view_world_size`, linhas 2190-2193).

**Comportamento atual vs esperado**: Atual: shader fullscreen executado a cada frame durante feixes solares. Esperado: ativar apenas quando necessário e/ou reduzir resolução do alvo.

**Evidência**: `village.gd:212-213` (ColorRect fullscreen), `village.gd:2177-2193` (parâmetros atualizados a cada frame quando visível), `systems/sunbeams.gdshader` (cálculo por pixel).

**Passos para reprodução**: Jogar de dia com feixes solares ativos; o shader fullscreen roda continuamente.

**Causa raiz**: Efeito de feixe sol em ColorRect fullscreen sem limitação de resolução/ativação.

**Solução proposta**: Reduzir resolução do `sunbeams_rect` ou ativar o shader apenas em janelas de tempo do dia; desativar quando `intensity <= 0.001` já existe (linha 10 do shader) mas o nó ainda está no pipeline.

**Impacto**: Reduz carga de fragmento de GPU em cenas diurnas.

**Teste para validação**: Medir custo de fragmento do shader sunbeams com profiler.

---

### PERF-014 | Baixa | CPU | UI/HUD | systems/village.gd:2126, ui/journal.gd:1608-1757

**Descrição**: `hud.refresh(farm, id, target, ...)` é chamado a cada physics frame (`village.gd:2126`). `Journal.refresh` atualiza textos de labels, barras de vitalidade, ícones da hotbar, tooltips e condições — itera a ordem de slots da hotbar (`slot_order`) a cada chamada. Embora não reconstitua controles (criados uma vez), é trabalho por frame que escala com o número de slots e itens.

**Comportamento atual vs esperado**: Atual: atualização de HUD a cada physics frame. Esperado: atualizar apenas quando os dados relevantes mudarem (dirty-flag no HUD).

**Evidência**: `village.gd:2126` (`hud.refresh(...)` no final de `_physics_process`), `ui/journal.gd:1608-1757` (iteração sobre `slot_order` e atualização de texturas/textos a cada chamada).

**Passos para reprodução**: O jogo ocioso ainda chama `hud.refresh` a cada frame (~60-600 vezes por segundo dependendo do physics tick).

**Causa raiz**: Atualização de UI acoplada ao loop de física sem detecção de mudança.

**Solução proposta**: Acionar `hud.refresh` apenas quando `dirty`, vitais, inventário ou alvo mudarem.

**Impacto**: Pequena economia de CPU por frame, cumulativa em sessões longas.

**Teste para validação**: Confirmar que `hud.refresh` não é chamado quando nada mudou (adiricionar dirty-flag).

---

### PERF-015 | Baixa | GPU | pós-processamento fullscreen | systems/village.gd:35, 2199

**Descrição**: `tint` é um `CanvasModulate` (`village.gd:35`) aplicado a toda a canvas, com cor recalculada a cada frame (`village.gd:2199`: `tint.color = day_tint.lerp(night_tint, ...)`). É um passe fullscreen de modulação de cor executado continuamente.

**Comportamento atual vs esperado**: Atual: CanvasModulate fullscreen a cada frame. Esperado: aceitável para transição dia/noite, mas é um passe de GPU contínuo.

**Evidência**: `village.gd:35` (`var tint := CanvasModulate.new()`), `village.gd:106` (`add_child(tint)`), `village.gd:2199` (atribuição de cor a cada frame).

**Passos para reprodução**: O nó `tint` está sempre ativo na árvore modulando a tela.

**Causa raiz**: Efeito de coloração global contínuo.

**Solução proposta**: Manter (baixo custo), mas evitar atualizações de cor quando não há mudança de iluminação noturna/dia.

**Impacto**: Baixo, mas contínuo.

**Teste para validação**: Verificar que a cor do `tint` não muda quando o ciclo dia/noite está estável.

---

## 6. Problemas Suspeitos de Desempenho (não confirmados por runtime)

### PERF-016 | Alta | GPU/CPU | culling/offscreen | scenes/village.tscn, systems/placement.gd (toda a árvore)

**Suspeita**: Não há evidência de culling por visibilidade ou offscreen: todos os sprites de cenário, fauna, estruturas, partículas ambientais e decorações são nós `Node2D`/`Sprite2D` em uma única árvore sob `land.display`, independentemente de estarem na visão da câmera. O mundo é grande (ZONES até x≈14800, `placement.gd:20` WORLD_SIZE 5200 mas zonas vão além). Godot faz culling básico de CanvasItem fora do viewport, mas a presença de centenas de nós na árvore aumenta o custo de travessia de cena e atualização de transformações.

**Evidência indireta**: `placement.gd` cria centenas de nós (segmentos de chão, folhagens, estruturas, `dyn_camp_nodes`, `dyn_station_nodes`, `ambient_fauna`, `visuals`) todos adicionados a `display`; não há código de `set_visible(false)` baseado na câmera nem uso de `Viewport`-culling customizado.

**Passos para reprodução**: Andar para longe de um grupo de estruturas; os nós continuam na árvore e sendo processados.

**Causa raiz**: Cenário construído como árvore plana de nós sem culling por zona/visibilidade.

**Solução proposta**: Agrupar cenário por zona e ativar/desativar (`visible` ou `set_process`) nós fora do viewport/câmera, ou usar `VisibilityNotifier2D`.

**Impacto**: Pode reduzir significativamente CPU de travessia de cena e GPU de draw calls fora da tela.

**Teste para validação**: Contar nós ativos na árvore com e sem culling por zona; medir tempo de process de cena.

---

### PERF-017 | Média | GPU | VSync/taxa de quadros | project.godot (ausente)

**Suspeita**: Não há configuração de `vsync` (`window/vsync`/`viewport/vsync` ausente em `project.godot`). Em alguns drivers/SO o jogo pode rodar sem limite de quadros, fazendo a GPU trabalhar desnecessariamente e aumentando consumo de energia/calefação, além de tornar o frame time mais variável.

**Evidência indireta**: Ausência de parâmetros de vsync em `project.godot:22-47`.

**Passos para reprodução**: Iniciar o jogo e observar se o FPS excede a taxa de refresh do monitor (sem profiler não é confirmável).

**Causa raiz**: Configuração de sincronização de quadros não definida.

**Solução proposta**: Definir vsync adaptativo ou limiter de FPS alvo (ex: 60) no `project.godot`.

**Impacto**: Estabiliza frame time e reduz consumo de GPU/energia.

**Teste para validação**: Medir FPS estável e consistência de frame time.

---

### PERF-018 | Média | CPU (threading) | engine | project.godot:45-47

**Suspeita/Confirmada (config)**: `worker_pool/max_threads=2` limita paralelismo do engine. A lógica de jogo (física, fauna, inventário, rede) roda single-thread na main thread; apenas renderização/áudio podem usar as threads disponíveis. Em dispositivos com mais núcleos, parte do potencial fica ociosa.

**Evidência**: `project.godot:45-47` (`worker_pool/max_threads=2`).

**Passos para reprodução**: Configuração estática.

**Causa raiz**: Pool de workers dimensionado baixo.

**Solução proposta**: Aumentar `worker_pool/max_threads` para o número de núcleos alvo (ou deixar padrão do engine).

**Impacto**: Melhor uso de múltiplos núcleos para tarefas do engine.

**Teste para validação**: Monitorar uso de CPU por núcleo durante o jogo.

---

### PERF-019 | Baixa | CPU/Rede | serialização de fauna | systems/wildlife.gd:889-934

**Suspeita**: `serialize_net_packed` usa `packed.size() - 6` (magic number, linha 907) e itera todas as entidades para construir o pacote a cada transmissão (0.085 s). Embora o pacote seja compacto (7 ints por entidade), a iteração sobre todas as 31 entidades e o uso de índice de array instável (`i`) são suscetíveis a erros se entidades forem adicionadas/removidas, e não escala bem.

**Evidência**: `wildlife.gd:907` (`var count := packed.size() - 6`), `wildlife.gd:891-904` (loop `for i in range(entities.size())`).

**Passos para reprodução**: Inspecionar código de serialização de rede da fauna.

**Causa raiz**: Formato de rede compacto mas baseado em índice posicional e iteração completa.

**Solução proposta**: Usar IDs de entidade estáveis e enviar apenas entidades nas zonas ativas dos peers conectados.

**Impacto**: Largura de banda e CPU de rede; confiabilidade multiplayer.

**Teste para validação**: Sessão multiplayer longa verificando sincronização de fauna.

---

### PERF-020 | Baixa | CPU/Áudio | criação de nós de áudio por som | systems/sound.gd:72-83

**Suspeita**: `sound.play()` cria um novo `AudioStreamPlayer2D` por chamada de som (`sound.gd:74`), conecta `finished` para `queue_free` e reproduz. Passos de caminhada (`_spawn_foot_dust` + som de passo a cada ~43 px, `village.gd:1988-1995`), sons de ambiente (pássaros a cada 6,5-13 s, `village.gd:2201-2205`, crepitação de fogueira a cada 2,2-3,8 s, `village.gd:2207-2211`) geram criação de nós de áudio frequente.

**Evidência**: `sound.gd:72-83` (novo `AudioStreamPlayer2D` por chamada), `village.gd:1991` (`sound.play(..., "step", ...)` a cada passo).

**Passos para reprodução**: Caminhar continuamente; novos nós de áudio são criados a cada passo.

**Causa raiz**: Sem pool de fontes de áudio.

**Solução proposta**: Reutilizar `AudioStreamPlayer2D` ou limitar sons de passo por tempo/distância.

**Impacto**: Pequeno churn de nós de áudio; relevante em sessões longas.

**Teste para validação**: Contar nós `AudioStreamPlayer2D` criados por minuto de caminhada.

---

### PERF-021 | Baixa | RAM | áudio procedural em RAM | systems/sound.gd:7-70, systems/ambience.gd:12-134

**Suspeita**: Todos os 34 clipes de SFX e 5 loops ambientes são gerados proceduralmente como `PackedByteArray` WAV em RAM no `_init` (`sound.gd:7-70`, `ambience.gd:23-134`). Custo pequeno (~0.5-1 MB estimado), mas desnecessário para sons que poderiam ser assets de disco.

**Evidência**: `sound.gd:9-70` (construção de `PackedByteArray` por chave), `ambience.gd:23-134` (5 loops WAV gerados).

**Passos para reprodução**: Inspecionar `_init` de `sound.gd` e `ambience.gd`.

**Causa raiz**: Áudio procedural gerado em memória em vez de assets carregados.

**Impacto**: Baixo consumo de RAM, elimina I/O de disco de áudio.

**Teste para validação**: Medir RAM usada por áudio procedural (estima-se < 1 MB).

---

## 7. Análise por Subsistema

### 7.1 CPU

**Confirmado como pontos quentes**:
1. `wildlife.tick()` — O(E×P) busca de vizinho (PERF-001).
2. `actor.pose()` — `art.paint` + `queue_redraw` a cada frame por ator (PERF-002).
3. `wildlife.sync_visuals()` — re-pintura de fauna a cada frame (PERF-003).
4. `Save.write` a cada 14 s na main thread com cópia profunda (PERF-006).
5. Serialização de estado completo na rede (PERF-007).
6. `tick_ambient()` — atualização de toda fauna ambiental a cada frame (PERF-009).
7. Churn de nós por ação (poeira, texto flutuante, Tweens, tiro de arco) (PERF-008).
8. `hud.refresh()` a cada physics frame (PERF-014).

**Não há** loops `for` sem limites óbvios além dos listados; não há `await` bloqueante longo exceto transições de zona (`play_zone_transition`, `village.gd:1321-1331`) e sono (`play_hammock_sleep`, `village.gd:1440-1456`), que usam `await` de timers/fade — aceitável.

### 7.2 GPU

**Confirmado**:
- `terrain_blend.gdshader` (múltiplas `texture`/`textureLod` por fragmento) no chão (PERF-012).
- `silhouette_shadow.gdshader` (5 amostras de textura por fragmento) nas sombras (PERF-012).
- `sunbeams.gdshader` fullscreen ColorRect (PERF-013).
- `CanvasModulate` fullscreen (PERF-015).
- Muitos `Sprite2D` individuais (sem batching automático garantido; cada `art.paint` troca textura potencialmente).

**Suspeito**:
- Ausência de culling/offscreen (PERF-016).
- VSync não configurado (PERF-017).

### 7.3 Memória RAM

**Confirmado**:
- Pré-carregamento de ~38 MB de assets (descompactados, muito maior em RAM) (PERF-004, PERF-005).
- Dicionário `state` cresce: inventário expansível além de 12 slots (PERF-011), `storage` ilimitado (PERF-010), `hunting_drops`, `placed_stations`, `cooked_dishes`, `book`.
- Cópia profunda do estado a cada salvamento (`save.gd:171`) — pico temporário de RAM.

**Estimativa (não mensurada)**: se todas as 52 planilhas (~38 MB disco, PNG/WebP) forem descompactadas como RGBA8, podem ocupar dezenas a ~200+ MB em RAM dependendo das dimensões reais; sem profiler não é possível confirmar. Texturas com `vram_texture=false` residem em RAM e são uploadadas à GPU ao usar.

### 7.4 VRAM

**Confirmado (indireto)**: `compress/mode=0` e `vram_texture=false` nos `.import` (PERF-004). Texturas não comprimidas ocupam mais VRAM quando enviadas à GPU; não há mipmaps na maioria (`mipmaps/generate=false`), o que pode gerar aliasing e uso ineficiente de largura de banda de textura em distâncias variadas.

**Suspeito**: Sem compressão de textura ativa, o consumo de VRAM está acima do necessário para o alvo 2D.

### 7.5 Carregamento e tempo de inicialização

**Confirmado**: Carregamento upfront de todos os scripts, sistemas e 52 planilhas de textura no boot; parse de JSON no nível da classe (`survival.gd:510-511`); `preload` de todos os subsistemas em `village.gd:3-23`. Não há `load_threaded_request` nem tela de carregamento assíncrono. Tempo de inicialização provavelmente proporcional ao tamanho total dos assets; não mensurável sem binário Godot.

### 7.6 Frame time e estabilidade

**Confirmado (indireto)**:
- Salvamento síncrono a cada 14 s → hitch periódico (PERF-006).
- Churn de nós por ação → variabilidade de frame time em momentos de intensa interação (PERF-008).
- `wildlife.tick()` O(E×P) → queda de FPS proporcional a entidades×jogadores (PERF-001).

**Suspeito**: Sem VSync → frame rate ilimitado/variável (PERF-017).

### 7.7 Sessões prolongadas

**Confirmado**: `state.storage` cresce sem limite (PERF-010), inventário expansível (PERF-011), `pending_toasts` acumulam (`survival.gd:517`, processados em `village.gd:2114-2119` e `evaluate_progression`), chat_history limitada a 3 (`village.gd:1765`) — OK. Estruturas sem teto causam crescimento de RAM ao longo de horas de jogo.

### 7.8 Multiplayer (até 4 jogadores, ENet P2P)

**Confirmado**:
- `MAX_PLAYERS := 4`, `PORT := 31842` (`village.gd:11-12`), `server_relay = false` (`village.gd:97`).
- Sincronização de posição a cada 0.085 s; estado completo reenviado periodicamente (PERF-007).
- `wildlife.tick()` processa todos os atores para todas as entidades — custo cresce com P (PERF-001).
- `Save.write` exclui vitais/inventário de peers ≠ 1 (`save.gd:173-197`) — bom, mas ainda copia todo `state`.
- RPCs sem validação completa de negócio/autoridade (problema de segurança, não puramente desempenho, mas permite clientes forçarem estado e gerar tráfego/processamento desnecessário).
- Não há delta-compressão, reconciliation com checksum, nem taxa de envio adaptativa.

**Suspeito**: Com 4 jogadores, o envio de `farm.state` completo (dicionário grande e aninhado) a cada ~0.75 s ou quando `dirty` consome largura de banda e CPU de serialização em todos os clientes.

---

## 8. Estimativas de Consumo (baseadas em análise estática, não mensuradas)

| Recurso | Estimativa | Base |
|---|---|---|
| Assets no disco | ~38 MB | `du -sh assets/` |
| Texturas descompactadas em RAM (estimativa alta) | Dezenas a ~200+ MB | 52 planilhas PNG/WebP, sem compressão |
| Áudio procedural (sound.gd) | ~0,5 MB | 34 clipes × média 0,36 s × 22050 Hz × 2 bytes |
| Loops de ambience | ~0,5 MB | 5 WAVs × 2,5-4 s × 22050 Hz × 2 bytes |
| Dicionário `state` | Cresce com o tempo | sem teto em `storage` e inventário |
| VRAM (texturas ativas) | acima do necessário | sem compressão, sem mipmaps na maioria |

**Observação**: esses números são estimativas derivadas de tamanhos de arquivo e parâmetros de importação; não há medição real de RAM/VRAM pois não há binário Godot 4.7.2 neste ambiente.

---

## 9. Matriz de Prioridades para Correção

| ID | Gravidade | Sistema | Esforço estimado | Ganho de desempenho |
|---|---|---|---|---|
| PERF-001 | Crítica | CPU (fauna) | Médio | Alto (O(E×P) → O(E+P)) |
| PERF-006 | Alta | CPU/salvamento | Médio | Alto (elimina hitch de 14 s) |
| PERF-007 | Alta | Rede/CPU | Médio-Alto | Alto (largura de banda + serialização) |
| PERF-004 | Alta | RAM/VRAM | Médio | Alto (texturas comprimidas) |
| PERF-005 | Alta | Inicialização | Médio | Alto (tempo de boot) |
| PERF-002 | Alta | CPU (ator) | Médio | Médio |
| PERF-003 | Alta | CPU (fauna visual) | Médio | Médio |
| PERF-010 | Média | RAM (longo prazo) | Baixo | Médio (sessões longas) |
| PERF-011 | Média | CPU/RAM | Baixo | Médio |
| PERF-008 | Média | CPU churn | Médio | Médio |
| PERF-009 | Média | CPU (ambiente) | Médio | Médio |
| PERF-012 | Média | GPU | Médio | Médio |
| PERF-013 | Média | GPU | Baixo-Médio | Médio |
| PERF-016 | Alta (suspeita) | GPU/CPU culling | Médio-Alto | Alto (potencial) |
| PERF-017 | Média (suspeita) | GPU/frame rate | Baixo | Médio |
| PERF-018 | Média (suspeita) | CPU threading | Baixo | Médio |
| PERF-014 | Baixa | CPU UI | Baixo | Baixo |
| PERF-015 | Baixa | GPU | Baixo | Baixo |
| PERF-019 | Baixa | Rede | Baixo | Baixo |
| PERF-020 | Baixa | CPU áudio | Baixo | Baixo |
| PERF-021 | Baixa | RAM áudio | Baixo | Baixo |

---

## 10. Recomendações Consolidadas

1. **Implementar partição espacial para fauna** (PERF-001): usar `paths.gd` (grid A*) ou buckets por zona para consultas de proximidade em `wildlife.tick()`.
2. **Salvamento assíncrono** (PERF-006): mover `Save.write` para `WorkerThreadPool`/`Thread` com cópia do estado fora da main thread; considerar intervalo maior que 14 s quando ocioso.
3. **Delta-compressão de rede** (PERF-007): enviar apenas campos alterados do estado; aumentar intervalo de envio quando ocioso; IDs de entidade estáveis na fauna.
4. **Compressão de textura e mipmaps** (PERF-004): ativar compressão adequada à plataforma e mipmaps para planilhas grandes; revisar `vram_texture`.
5. **Carregamento assíncrono por zona** (PERF-005): `ResourceLoader.load_threaded_request` com tela de carregamento; descarregar assets de zonas não ativas.
6. **Evitar `art.paint`/`queue_redraw` desnecessários** (PERF-002, PERF-003): atualizar apenas na mudança de frame/escala real.
7. **Limites de inventário e storage** (PERF-010, PERF-011): aplicar `INV_SLOTS` rigorosamente; teto em `state.storage`.
8. **Object pooling para efeitos transitórios** (PERF-008): pool de `CPUParticles2D`, Labels de texto flutuante e Tweens.
9. **Culling por zona/visibilidade** (PERF-016, suspeita): ativar/desativar nós fora do viewport da câmera.
10. **Configurar VSync/limite de FPS** (PERF-017, suspeita) e revisar `worker_pool/max_threads` (PERF-018).

---

## 11. Limitações

- Não há binário do Godot 4.7.2 neste ambiente; não foi possível executar o jogo, rodar o profiler, medir FPS, frame time, uso de GPU, RAM ou VRAM em tempo de execução.
- Não foi possível executar a suíte de testes em `tests/` (erros de compilação pré-existentes relatados em `RELATORIO_PRINCIPAL.md:297-306`).
- Todas as afirmações marcadas como **confirmadas** derivam de leitura direta do código-fonte e arquivos de configuração/importação. Afirmações marcadas como **suspeitas** são indícios de análise estática que requerem validação com o engine em execução.
- Nenhum código ou recurso foi modificado, conforme regra obrigatória.

---

## 12. Conclusão

Roots of Time v1.0.31 tem uma base funcional de jogo 2D side-scroller, mas apresenta **pontos quentes de CPU confirmados** (`wildlife.tick()` O(E×P), `actor.pose()` + `queue_redraw()` por frame, `sync_visuals()` por frame, salvamento síncrono de 14 s, sincronização de estado completo na rede) e **questões de memória/VRAM** (texturas não comprimidas, pré-carregamento upfront de ~38 MB, crescimento não delimitado de `state.storage` e inventário). Os problemas mais impactantes para o desempenho são **PERF-001, PERF-006, PERF-007, PERF-004 e PERF-005**. A correção desses itens, juntamente com culling e VSync (suspeitos), deve proporcionar ganhos mensuráveis de FPS, estabilidade de frame time e redução de consumo de RAM/VRAM, especialmente em sessões prolongadas e sessões multijogador (até 4 jogadores).

---

*Fim do Relatório de Desempenho — Agente de Desempenho, Roots of Time v1.0.31.*
