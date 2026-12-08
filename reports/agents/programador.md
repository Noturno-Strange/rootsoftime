# Relatório do Programador - Roots of Time

**Projeto:** Roots of Time  
**Versão:** 1.0.31  
**Engine:** Godot 4.7.2 (GL Compatibility)  
**Gênero:** Jogo 2D side-scroller de sobrevivência amazônica, 1-4 jogadores P2P (UDP 31842)  
**Escopo da análise:** Código, lógica, implementação, bugs, qualidade, padrões, segurança e testes  
**Arquivos analisados:** project.godot, scenes/village.tscn, systems/*.gd (actor, survival, wildlife, placement, weather, art, save, village, sound, ambience, paths), ui/journal.gd, content/*.json (recipes, atlas, culinary, riverbanks), tests/*.gd, qa/reports/consolidado.md  
**Autor:** Agente Programador (subagente)  
**Data:** 08/12/2026

---

## 1. Sumário Executivo

A base de código de *Roots of Time* é coesa, bem estruturada e madura para uma versão 1.0.31. Os sistemas principais (sobrevivência, inventário empilhável ilimitado, clima/estações, artesanato, culinária, fauna, posicionamento livre, salvamento versionado v15/v16 com backup automático, rede P2P autoritativa via ENet, áudio procedural e UI) estão implementados com consistência. A suíte de testes (`tests/rules.gd`, `hunt.gd`, `network.gd`, `reconnect.gd`, `percurso.gd`, `visual.gd`, `audit_play.gd`) é abrangente e cobre desde regras de negócio até sincronização cooperativa.

Foram identificados **10 problemas confirmados** (sendo 2 de alta severidade) e **4 suspeitas/pontos de atenção**, além de observações de arquitetura, qualidade de código e segurança. Nenhum problema crítico (bloqueador de build) foi encontrado.

---

## 2. Metodologia e Escopo

A análise foi estática e baseada na leitura integral dos arquivos listados acima, cruzada com:
- O relatório de QA existente (`qa/reports/consolidado.md`, 35 achados, foco em UX/arte/texto);
- A suíte de testes automatizados (`tests/*.gd`);
- O `project.godot` (configuração da engine);
- O `README.md` (documentação de design).

Não houve execução dos testes nem modificação de qualquer arquivo, conforme regras. Problemas são classificados como **confirmados** (evidência direta no código) ou **suspeitas** (indícios sem prova conclusiva).

---

## 3. Problemas Confirmados

Cada item segue o modelo: ID, gravidade, sistema, arquivo/linha, descrição, comportamento atual vs esperado, evidência, passos para reprodução, causa raiz, solução proposta, impacto e teste de validação.

---

### PROG-001 — Inconsistência na escala do estágio de vida "Ancião"

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-001 |
| **Gravidade** | ALTA |
| **Sistema** | Sobrevivência / ciclo de vida / animação |
| **Arquivo/linha** | `systems/survival.gd:6` |
| **Descrição** | A constante `LIFE_SCALES[3]` (estágio Ancião) está definida como `102.0` no código, mas tanto o `README.md` quanto a suíte de testes esperam `88.0`. |
| **Atual vs esperado** | Código: `[70.0, 82.0, 92.0, 102.0]`. Documentação/README (linha 17): `70 px → 82 px → 92 px → 88 px`. Teste `tests/rules.gd:174`: `is_equal_approx(growth_test.life_scale(), 88.0)`. |
| **Evidência** | `systems/survival.gd:6`: `const LIFE_SCALES := [70.0, 82.0, 92.0, 102.0]`. <br> `README.md:17`: `amadurecimento físico pelos 4 estágios da vida (70 px → 82 px → 92 px → 88 px)`. <br> `tests/rules.gd:165-174`: o teste verifica Criança=70, Jovem=82, Adulto=92 e Ancião=88. |
| **Reprodução** | 1. Inicie uma instância de `Survival`. <br> 2. Chame `life_scale()` com `age_stage = 3`. <br> 3. Observe que retorna `102.0`, enquanto o teste de regras espera `88.0` (o teste falharia se executado neste estado). |
| **Causa raiz** | Constante desatualizada no código (ou documentação/teste desatualizados). Dado que duas fontes independentes (README e teste) apontam para 88, a constante `102.0` é provavelmente o erro. |
| **Solução** | Alinhar `LIFE_SCALES[3]` para `88.0` (ou atualizar README e teste para 102.0, mas o consenso aponta para 88). Revisar também `actor.gd` (linhas 77-79 e 179) que usam `LIFE_SCALES` para calcular `ratio` e escalas de sombra — a mudança afeta diretamente o tamanho visual do personagem idoso. |
| **Impacto** | O personagem idoso ficaria maior (102 px) do que o pretendido (88 px), quebrando a coerência visual do ciclo de vida e falhando no teste automatizado de regressão. |
| **Teste de validação** | Executar `tests/rules.gd` e confirmar a verificação "Fase 3: Ancião (88 px)". |

---

### PROG-002 — Cor inválida com canal acima de 1,0 (clamp silencioso)

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-002 |
| **Gravidade** | ALTA |
| **Sistema** | Posicionamento / arte / cenário |
| **Arquivo/linha** | `systems/placement.gd:706-709` |
| **Descrição** | `Color(0.86, 0.88, 8.80, 0.72)` utiliza o canal verde `8.80`, muito acima do intervalo válido `[0, 1]`. O Godot clampa silenciosamente, resultando em cor não intencional nos marcadores de ponto de construção da oficina. |
| **Atual vs esperado** | Atual: verde saturado/clampado em 1.0 nos dois marcadores de pedra dos pontos de estação. Esperado: verde suave próximo a `0.88`, consistente com a paleta dos demais marcadores. |
| **Evidência** | `systems/placement.gd:706`: `stone_l.modulate = Color(0.86, 0.88, 8.80, 0.72)` <br> `systems/placement.gd:709`: `stone_r.modulate = Color(0.86, 0.88, 8.80, 0.72)` |
| **Reprodução** | 1. Abra o modo Oficina e posicione uma estação em um ponto fixo (`spot_varzea_1` etc.). <br> 2. Observe os dois marcadores de pedra (esquerda/direita): terão tom verde anormal (clampado) em vez do tom sutil esperado. |
| **Causa raiz** | Erro de digitação (`8.80` ao invés de `0.88`), possivelmente copiado de outro valor. |
| **Solução** | Substituir `8.80` por `0.88` em ambas as linhas (706 e 709). |
| **Impacto** | Marcadores de ponto de construção exibem cor errada; impacto visual localizado, mas indica falta de validação de cores em outras partes. |
| **Teste de validação** | Inspecionar visualmente os marcadores `stone_l`/`stone_r` após abrir Oficina em um ponto fixo; confirmar que `modulate` está dentro de `[0,1]`. |

---

### PROG-003 — `recipes` é variável de instância e recarrega JSON a cada `Survival.new()`

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-003 |
| **Gravidade** | MÉDIA |
| **Sistema** | Sobrevivência / conteúdo / desempenho |
| **Arquivo/linha** | `systems/survival.gd:510-513` |
| **Descrição** | `var recipes` (não `static`) é inicializado com `FileAccess.get_file_as_string("res://content/recipes.json")` no momento da criação de cada instância. Enquanto `culinary_data` é `static` (carregado uma vez), `recipes` é lido do disco a cada `Survival.new()`. |
| **Atual vs esperado** | Atual: leitura de disco + parsing JSON por instância de `Survival`. Esperado: carregamento único (estático), consistente com `culinary_data` e `item_icons`. |
| **Evidência** | `systems/survival.gd:510`: `var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))` <br> `systems/survival.gd:511`: `static var culinary_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/culinary.json"))` |
| **Reprodução** | 1. Crie múltiplas instâncias de `Survival.new()`. <br> 2. Cada uma executará `FileAccess.get_file_as_string` + `JSON.parse_string` para `recipes.json`. |
| **Causa raiz** | Inconsistência entre a declaração de `recipes` (instância) e `culinary_data` (static). |
| **Solução** | Alterar `var recipes` para `static var recipes` (ou carregar via `culinary_data` se houver sobreposição). Garantir que o carregamento ocorra uma única vez no `_init` ou no bloco `static`. |
| **Impacto** | Leitura de disco desnecessária e consumo de memória duplicado cada vez que um novo objeto `Survival` é instanciado (ex.: testes criam dezenas de instâncias). |
| **Teste de validação** | Instrumentar contagem de leituras de `recipes.json` ou simplesmente confirmar que `static var recipes` não dispara `FileAccess` por instância. |

---

### PROG-004 — Divisão de ponto flutuante usada como índice de array em `rain_window`

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-004 |
| **Gravidade** | MÉDIA (suspeita confirmada por inspeção) |
| **Sistema** | Clima / tempo |
| **Arquivo/linha** | `systems/weather.gd:39` |
| **Descrição** | `RAIN_WINDOWS[(day / DAYS_PER_SEASON) % SEASONS.size()]` usa o resultado de uma divisão `day / DAYS_PER_SEASON` (que em GDScript 4 é divisão de ponto flutuante entre inteiros) como índice de array. |
| **Atual vs esperado** | Atual: índice possivelmente float (`0.033...` para `day=1`) passado como índice de `RAIN_WINDOWS`. Esperado: índice inteiro via divisão inteira `day / DAYS_PER_SEASON` ou conversão explícita `int()`. |
| **Evidência** | `systems/weather.gd:39`: `return RAIN_WINDOWS[(day / DAYS_PER_SEASON) % SEASONS.size()]` onde `day` e `DAYS_PER_SEASON` são inteiros. |
| **Reprodução** | 1. Chame `Weather.rain_window(1)` (dia 1). <br> 2. O índice seria `(1/30) % 2 = 0.0333... % 2`, um float, usado para indexar o array. |
| **Causa raiz** | Falta de conversão explícita para inteiro antes de indexar array. |
| **Solução** | Alterar para `RAIN_WINDOWS[int(day / DAYS_PER_SEASON) % SEASONS.size()]` ou usar divisão inteira conforme a versão do GDScript. |
| **Impacto** | Pode causar erro de execução ("Invalid index") ou comportamento imprevisível em dias específicos. A função é chamada por `seconds_until_rain` e `raining`, afetando a lógica de chuva e avisos ao jogador. |
| **Teste de validação** | Chamar `Weather.rain_window(d)` para `d` em `[0, 1, 30, 31, 60]` e confirmar que retorna um array válido sem erro. |

---

### PROG-005 — Salvamento multijogador persiste apenas o peer 1 (anfitrião)

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-005 |
| **Gravidade** | MÉDIA |
| **Sistema** | Salvamento / rede cooperativa |
| **Arquivo/linha** | `systems/save.gd:173-197` |
| **Descrição** | `Save.write()` descarta dados de todos os peers exceto o peer 1 (anfitrião): vitais, inventários, `usable_bar`, `active_usable` e `selected_slot` de peers `!= 1` são apagados antes de gravar. |
| **Atual vs esperado** | Atual: apenas o progresso do anfitrião é persistido; jogadores visitantes perdem inventário e estado ao sair da sessão. Esperado: em modo cooperativo, salvar o estado de todos os participantes (ou documentar claramente que apenas o anfitrião persiste). |
| **Evidência** | `systems/save.gd:173-175`: `for peer: Variant in saved.vitals.keys(): if int(peer) != 1: saved.vitals.erase(peer)` <br> `systems/save.gd:178-185`: loop sobre `invs.keys()` apaga peers `!= 1`. <br> `systems/save.gd:192-197`: mesma limpeza para `usable_bar` e `active_usable`. |
| **Reprodução** | 1. Inicie uma sessão cooperativa com 2+ jogadores. <br> 2. Faça um jogador visitante coletar itens. <br> 3. Salve e recarregue: os itens do visitante não estarão presentes. |
| **Causa raiz** | Design de salvamento focado em jogador único; a limpeza de peers secundários foi intencional mas não documentada como limitação cooperativa. |
| **Solução** | Persistir vitais/inventários de todos os peers no save (manter chaves inteiras como IDs de peer) ou adicionar aviso/documentação de que saves cooperativos preservam apenas o anfitrião. |
| **Impacto** | Perda de progresso de jogadores visitantes em sessões P2P; quebra da expectativa de cooperatividade "1 a 4 jogadores". |
| **Teste de validação** | Simular sessão com 2 peers, adicionar item ao peer 2, salvar, recarregar e conferir se o item do peer 2 persiste. |

---

### PROG-006 — Carregamento de texturas por nomes de arquivo datados e hardcoded

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-006 |
| **Gravidade** | MÉDIA |
| **Sistema** | Arte / carregamento de assets |
| **Arquivo/linha** | `systems/art.gd:50-53` |
| **Descrição** | Texturas de fauna (cobra-coral, surucucu) são carregadas por caminhos com data fixa (`flux-20261208-*.jpg`), fora do atlas padrão (`atlas.json`). |
| **Atual vs esperado** | Atual: `load("res://flux-images/flux-20261208-023540.jpg")` etc. Esperado: inclusão no `atlas.json` ou uso de nomes estáveis/versionados independentemente da data de geração. |
| **Evidência** | `systems/art.gd:50-53`: quatro chamadas `load()` com caminhos contendo `20261208`. |
| **Reprodução** | 1. Renomeie ou remova um dos arquivos `flux-images/flux-20261208-*.jpg`. <br> 2. Inicie o jogo: `art.gd` falhará ao carregar a textura e `wildlife.gd` não conseguirá renderizar `cobra_coral`/`surucucu`. |
| **Causa raiz** | Assets adicionados via FLUX fora do pipeline de atlas, com nomes dependentes de data de geração. |
| **Solução** | Mover essas texturas para dentro do `atlas.json` (como demais sprites de fauna) ou carregar por chave estável com fallback. |
| **Impacto** | Quebra de build se os arquivos datados não estiverem presentes no ambiente de build/export; dificulta CI/reprodutibilidade. |
| **Teste de validação** | Verificar que `art.textures` contém `cobra_coral_0/1` e `surucucu_0/1` após `art.gd._init()` em ambiente limpo. |

---

### PROG-007 — Sincronização de estado completo (`farm.state`) via RPC a cada ~0,75s

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-007 |
| **Gravidade** | MÉDIA |
| **Sistema** | Rede cooperativa / desempenho |
| **Arquivo/linha** | `systems/village.gd:1977-1981` |
| **Descrição** | Quando `dirty` ou `state_timer > 0.75`, o servidor envia `receive_world.rpc(farm.state, farm.hands)` — o dicionário de estado inteiro — para todos os clientes. |
| **Atual vs esperado** | Atual: transmissão do dicionário de estado completo periodicamente. Esperado: delta de estado ou transmissão apenas de campos alterados para economizar largura de banda. |
| **Evidência** | `systems/village.gd:1977-1981`: `receive.rpc(positions, styles, wildlife.serialize_net_packed(active_zones), farm.state.time)` seguido de `receive_world.rpc(farm.state, farm.hands)` quando `dirty or state_timer > 0.75`. |
| **Reprodução** | 1. Inicie sessão cooperativa. <br> 2. Monitore tráfego de rede: o estado completo é reenviado a cada ~0,75s ou a cada mudança. |
| **Causa raiz** | Escolha de simplicidade (estado completo) em vez de otimização de delta; aceitável para 4 jogadores, mas não escala. |
| **Solução** | Implementar serialização parcial/delta de `farm.state`, enviando apenas chaves modificadas desde a última sincronização. |
| **Impacto** | Consumo de banda desnecessário; em conexões de upload limitada do anfitrião, pode causar lag ou desconexões. |
| **Teste de validação** | Medir bytes enviados por segundo em sessão cooperativa ociosa vs ativa; confirmar que não há retransmissão total desnecessária quando nada mudou. |

---

### PROG-008 — `has_space_for()` sempre retorna `true` (API enganosa)

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-008 |
| **Gravidade** | BAIXA |
| **Sistema** | Inventário |
| **Arquivo/linha** | `systems/survival.gd:804-805` |
| **Descrição** | `has_space_for()` ignora parâmetros e retorna sempre `not item.is_empty()`, ou seja, sempre `true` para itens válidos. O inventário é ilimitado por design, mas a função sugere verificação de capacidade. |
| **Atual vs esperado** | Atual: sempre `true`. Esperado: ou renomear para refletir que não há limite, ou implementar verificação real se houver limite futuro. |
| **Evidência** | `systems/survival.gd:804-805`: `func has_space_for(_id: int, item: String, _special: bool = false) -> bool: return not item.is_empty()` |
| **Reprodução** | Chame `has_space_for(1, "QualquerItem", false)` com inventário cheio: retorna `true`. |
| **Causa raiz** | Design de inventário ilimitado ("Mochila da Floresta sem limite de espaço") mantendo uma função de verificação de espaço vestigial. |
| **Solução** | Renomear para `can_accept_item()` ou similar, e/ou adicionar documentação de que o inventário é ilimitado. |
| **Impacto** | Baixo; pode induzir desenvolvedores a acreditar que há validação de capacidade onde não existe. |
| **Teste de validação** | Confirmar que `has_space_for` retorna `true` independentemente do estado do inventário (comportamento intencional documentado). |

---

### PROG-009 — Parsing frágil de string de `ent.id` em `mud_wait`

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-009 |
| **Gravidade** | BAIXA |
| **Sistema** | Fauna / javali |
| **Arquivo/linha** | `systems/wildlife.gd:155` |
| **Descrição** | `ent["mud_wait"] = float(str(ent.id).get_slice("_", 1).to_int()) * 1.4` extrai o número do ID da entidade por manipulação de string (ex.: `"javali_1"` → `"1"`). |
| **Atual vs esperado** | Atual: parsing de string para derivar tempo de espera. Esperado: usar um campo explícito no dicionário de configuração da entidade. |
| **Evidência** | `systems/wildlife.gd:155`: `ent["mud_wait"] = float(str(ent.id).get_slice("_", 1).to_int()) * 1.4` |
| **Reprodução** | Altere o formato de `ent.id` para algo sem `_` (ex.: `"boar_a"`) e observe que `.to_int()` retorna `0`, zerando o `mud_wait`. |
| **Causa raiz** | Reutilização do identificador como fonte de dados numéricos, acoplando formato de ID à lógica de jogo. |
| **Solução** | Adicionar campo `mud_wait` ou `index` diretamente no dicionário `SPAWNS` e referenciá-lo em vez de fazer `get_slice` no `id`. |
| **Impacto** | Quebra silenciosa se os IDs dos spawns forem renomeados; baixo porque os IDs atuais são estáveis. |
| **Teste de validação** | Verificar que `mud_wait` de cada javali é derivado corretamente do índice numérico esperado. |

---

### PROG-010 — (Suspeita de qualidade de arte/renderização) Personagem oculto atrás de copas de árvores

| Campo | Detalhe |
|-------|---------|
| **ID** | PROG-010 |
| **Gravidade** | MÉDIA (suspeita) |
| **Sistema** | Arte / renderização / cenário |
| **Fonte** | QA-002 (relatório de QA existente) |
| **Descrição** | Durante ataque de onça-parda, o sprite do protagonista fica completamente oculto atrás de copas de árvores densas, sem silhueta nem transparência. |
| **Atual vs esperado** | Atual: personagem pode ficar invisível atrás de folhagem. Esperado: fade de opacidade da copa ou silhueta de contorno do personagem quando está atrás de árvores. |
| **Evidência** | Relatório QA `qa/reports/consolidado.md`, achado QA-002 (alta): shots em `mata_densa_norte` e `scenery_04.jpg`. Não há código de fade/silhueta em `placement.gd` ou `actor.gd` para esse caso (os shaders existentes são `wind_sway`, `painterly_grounding`, `silhouette_shadow` — este último apenas para sombra de animais, não fade de copa). |
| **Reprodução** | Posicione o jogador atrás de uma copa densa de árvore na mata e verifique se ele permanece visível. |
| **Causa raiz** | Ausência de máscara de oclusão ou fade dinâmico para folhagem à frente do personagem. |
| **Solução** | Implementar fade de opacidade da copa quando o jogador está atrás (via shader ou ajuste de `modulate` na árvore), ou renderizar silhueta de contorno do personagem acima da folhagem. |
| **Impacto** | Jogador pode ficar "invisível" durante combate/fuga, prejudicando jogabilidade e acessibilidade. |
| **Teste de validação** | Caminhar atrás de árvores densas e confirmar visibilidade do personagem (fade ou silhueta). |

---

## 4. Suspeitas e Pontos de Atenção (não confirmados por código)

| ID | Suspeita | Sistema | Base | Recomendação |
|----|----------|---------|------|--------------|
| PROG-S01 | `weather.gd:39` índice float em array (detalhado como PROG-004, mas sem execução para confirmar erro de runtime). | Clima | Inspeção estática | Confirmar comportamento em GDScript 4.7; se houver truncamento implícito, não é bug. |
| PROG-S02 | `village.gd:1896` clampa `avatar.position` aos limites de zona a cada frame, incluindo dentro de casa; pode causar micro-saltos na transição porta-porche. | Movimento / física | Inspeção estática | Verificar se `clamp_box.position/end` não entra em conflito com `_cross_cabin_door`. |
| PROG-S03 | `survival.gd:trigger_faint()` chama `tick()` recursivamente com `allow_faint=false` para avançar o tempo até o amanhecer; complexo e de difícil teste unitário. | Sobrevivência / desmaio | Inspeção estática | Adicionar teste que force desmaio por fome/veneno e confirme recuperação ao amanhecer sem loop infinito. |
| PROG-S04 | `art.gd:59`: `texture.atlas = PNG_SHEETS[sheet] if PNG_SHEETS.has(sheet) else load("res://assets/%s.webp" % sheet)` — se a chave não existir em nenhum dos dois, `atlas` fica null e o Sprite pode renderizar em branco. | Arte / atlas | Inspeção estática | Adicionar `assert` ou fallback para textura ausente, evitar `null` silencioso. |

---

## 5. Análise de Qualidade de Código

### Pontos fortes

1. **Organização modular**: sistemas separados por responsabilidade (`survival`, `wildlife`, `placement`, `weather`, `art`, `save`, `sound`, `ambience`, `paths`), cada um com propósito claro.
2. **Constantes bem nomeadas**: `LIFE_STAGES`, `LIFE_SCALES`, `LIFE_MAX_HP`, `TOOL_NAMES`, `MEAL_VALUES`, `REMEDIES`, `COMPENDIUM`, `QUESTS`, `ACHIEVEMENTS` — dados de jogo separados da lógica.
3. **Salvamento robusto**: versionamento v15/v16 (`save.gd`), rotação automática de backup `.bak`, gravação atômica via `.tmp`, migração de saves legados (`Save.recover`), validação estrita de tipos (`Save.valid`).
4. **Áudio procedural sem arquivos externos**: `sound.gd` e `ambience.gd` geram sons e música por síntese, eliminando problemas de assets de áudio ausentes.
5. **Suíte de testes abrangente**: `tests/rules.gd` (1417 linhas), `hunt.gd`, `network.gd`, `reconnect.gd` — cobertura de regras, caça, rede P2P e reconexão.
6. **Tipagem GDScript consistente**: uso de `-> void`, `-> bool`, `-> Dictionary`, `-> Array`, `-> float`, `-> int`, `: Dictionary`, `: String` etc. na maior parte dos arquivos.
7. **P2P autoritativo com autenticação**: `SceneMultiplayer`, `server_relay = false`, `auth_callback`, `room_secret` baseado em PIN, RPCs com modos `any_peer`/`authority` e `reliable`/`unreliable_ordered` apropriados.

### Pontos de atenção / padrões inconsistentes

1. **Mistura de `static` e instância**: `culinary_data` é `static`, mas `recipes` não (PROG-003). `state` é instância; várias funções são `static` (`item_icon`, `next_tool_stage`, `time_at`, `raining`, etc.).
2. **Uso de `preload` em nível de classe**: `art.gd` pré-carrega 36 spritesheets no topo; aceitável, mas aumenta o tempo de carregamento inicial.
3. **Funções longas**: `village.gd._physics_process` (~300 linhas), `survival.gd.act` (~200+ linhas), `wildlife.gd.tick` (~200 linhas) seriam mais fáceis de manter se decompostas.
4. **Acoplamento circular implícito**: `village.gd` pré-carrega e instancia quase todos os sistemas (`Survival`, `Layout`, `Actor`, `Save`, `Journal`, `Weather`, `Wildlife`, `Sound`, `Ambience`, `Paths`); `survival.gd` pré-carrega `weather.gd`; `wildlife.gd` pré-carrega `survival` e `weather`. É aceitável para Godot, mas dificulta testes de unidade isolados.
5. **Strings mágicas para chaves de estado**: `"camp_", "st_", "shore_", "hunt_", "engeno_"` usadas como prefixos sem enumeração centralizada.

---

## 6. Análise de Arquitetura e Lógica

### Rede P2P (arquitetura central)

- **Modelo**: servidor autoritativo (`SceneMultiplayer`, `server_relay = false`). Clientes enviam `input_intent` (direção) via RPC `unreliable_ordered`; servidor simula física, fauna, sobrevivência e envia estado de volta via `receive` (posições/estilos/fauna) e `receive_world` (estado completo).
- **Sincronização de fauna**: `wildlife.serialize_net_packed()` usa `PackedInt32Array` com bit-packing (posição, velocidade, respawn, alerta, fase de animação) — otimizado para rede. `apply_net_packed` interpola remotamente (javali tem predição `lerp` com `exp`).
- **Limite**: 4 jogadores (porta UDP 31842); quinta conexão é recusada (`network.gd` testa isso).

### Ciclo de vida e envelhecimento

- 4 estágios: Criança (70), Jovem (82), Adulto (92), Ancião (102 no código / 88 na documentação — veja PROG-001).
- Transição automática por dias + abrigo + saberes (`_check_growth_milestone`), com toast de notificação.
- HP e stamina são recalculados ao mudar de estágio.

### Sobrevivência

- Fome ~0.12/s (criança) / 0.15/s (outros), sede ~0.16/s, veneno/febre/ferimento drenam HP.
- Desmaio ao zerar HP ou fome: transporta para o abrigo ao amanhecer, cura parcialmente, remove item da mão.
- Buffs de refeição (vigor, fortitude, agilidade) com duração e efeito especial se "no ponto ★".

### Inventário

- Empilhamento ilimitado (`MAX_STACK = 999999` mas `has_space_for` sempre true; slots se expandem automaticamente de 12).
- Pilhas podem ser "especiais" (★) com contagem de estrelas; mistura de comum/especial na mesma slot.
- Barra de 8 slots (5 ferramentas + 4 itens usáveis), carrossel de 5 ícones acima da cabeça.

---

## 7. Análise de Segurança

1. **Autenticação P2P fraca**: `room_secret = "RootsOfTime:3:" + pin` — o PIN é compartilhado via UI e enviado no handshake (`begin_auth`/`authenticate`). Não há criptografia de transporte além do ENet padrão; adequado para coop local/LAN, não para internet aberta.
2. **Save em `user://`**: arquivos `.save`/`save.bak`/`save.tmp` em `user://floresta_slotN.save`. Não há criptografia nem assinatura; um usuário local pode editar o save (trapaça). Aceitável para jogo singleplayer/coop local.
3. **RPC sem validação de remetente em alguns casos**: `input_intent` (`any_peer`) verifica `multiplayer.is_server()` antes de aplicar, mas qualquer pares pode enviar. `receive_world` (`authority`) só é executado pelo servidor. Adequado.
4. **Não há exposição de execução remota de código arbitrário** além do padrão Godot RPC (tipado).

---

## 8. Análise de Testes

A suíte `tests/*.gd` é um dos pontos fortes do projeto:

- `rules.gd` (1417 linhas): 26 blocos de verificações cobrindo início, ciclo de vida, clima, fogueira, nutrição, veneno, Pajé, abrigo, artesanato, culinária (20 receitas brasileiras), pesca, caça, inventário ilimitado, save v15/v16/migração, missões, conquistas, UI, HUD, fauna, biodiversidade (49 espécies).
- `hunt.gd`: balística de flecha, interseção elipsoidal, mira inválida, consumo de stamina, drops de carne, coleta, comportamento de javali, rede de snapshot.
- `network.gd`: host/cliente P2P (2 e 4 jogadores), quinta conexão recusada, coleta cooperativa, reforma cooperativa, registro remoto de rastros, aparência remota, pesca independente por jogador, caça remota.
- `reconnect.gd`: teste de reconexão host/cliente.
- `run.sh`: orquestra todos os testes headless.

**Recomendação**: adicionar teste específico para `LIFE_SCALES[3] == 88` (PROG-001) já existe (rules.gd:174) — se o código não for corrigido, este teste falha. Adicionar teste de `Color` válido para marcadores (PROG-002) e teste de índice inteiro em `rain_window` (PROG-004).

---

## 9. Conclusão e Recomendações

*Roots of Time* apresenta código de boa qualidade para sua versão, com sistemas bem planejados (salvamento versionado, áudio procedural, P2P autoritativo, inventário ilimitado, ciclo de vida, ecologia sazonal). Os problemas encontrados são, em sua maioria, de baixa a média severidade, com dois de alta severidade que devem ser corrigidos antes do lançamento:

**Prioridade imediata (alta):**
1. Corrigir `LIFE_SCALES[3]` de `102.0` para `88.0` (alinhar com README e teste) — PROG-001.
2. Corrigir `Color(0.86, 0.88, 8.80, 0.72)` para `0.88` nos marcadores de estação — PROG-002.

**Curto prazo (média):**
3. Tornar `recipes` estático em `survival.gd` — PROG-003.
4. Corrigir índice float em `weather.gd:39` — PROG-004.
5. Persistir dados de todos os peers no save cooperativo ou documentar limitação — PROG-005.
6. Estabilizar carregamento de texturas fauna (remover dependência de nomes datados) — PROG-006.

**Longo prazo (baixa / refatoração):**
7. Otimizar sincronização de rede (delta de estado em vez de estado completo) — PROG-007.
8. Documentar `has_space_for` como inventário ilimitado — PROG-008.
9. Substituir parsing de string de `ent.id` por campo explícito — PROG-009.
10. Implementar fade/silhueta de personagem atrás de folhagem (PROG-010, suspensa).

---

## Anexo — Mapeamento rápido dos arquivos analisados

| Arquivo | Responsabilidade | Linhas aproximadas |
|---------|------------------|-------------------|
| `project.godot` | Configuração engine 4.7.2, GL Compatibility, janela 1280x720 | 47 |
| `scenes/village.tscn` | Cena principal (Node2D com village.gd) | 6 |
| `systems/actor.gd` | Animação, pose, nado, pesca, arco, sombra, nadando | 318 |
| `systems/survival.gd` | Estado do jogo, inventário, fome/sede, craft, culinária, abrigos, missões, conquistas, save | 2342 |
| `systems/wildlife.gd` | Fauna, caça, flecha, ambiente, peixes, mosquitos, rede de fauna | 1032 |
| `systems/placement.gd` | Construção do mundo, zonas, água, plataformas, coleta, estações, fogueiras dinâmicas | 1229 |
| `systems/weather.gd` | Tempo, estações, chuva, dia/noite, calendário | 105 |
| `systems/art.gd` | Carregamento de atlas e texturas | 98 |
| `systems/save.gd` | Salvamento v15/v16, backup, migração, validação | 217 |
| `systems/village.gd` | Nó principal, rede P2P, física, input, câmera, HUD, zona transitions | 2341 |
| `systems/sound.gd | Síntese procedural de efeitos sonoros | 83 |
| `systems/ambience.gd` | Música e ambiente procedural | 192 |
| `systems/paths.gd` | Pathfinding A*Grid por zona | 103 |
| `ui/journal.gd` | UI/HUD, Livro da Floresta, inventário, oficina, título, diálogos | 2433 |
| `content/recipes.json` | Receitas de fogueira e forno | 86 |
| `content/atlas.json` | Mapeamento de sprites no atlas | 2000+ |
| `content/culinary.json` | Ícones, estações, utensílios, receitas de processamento e pratos | ~600+ |
| `tests/*.gd` | Suíte de testes automatizados | ~4000 total |

---

**Fim do relatório.** Este documento reflete exclusivamente a análise estática do código-fonte e não contém modificações ao projeto, conforme as regras estabelecidas.