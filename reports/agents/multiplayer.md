# Relatório de Multiplayer - Roots of Time

**Agente:** Multiplayer (Rede, Sincronização, Persistência e Segurança)
**Projeto:** Roots of Time — Godot 4.7.2, jogo 2D side-scroller de sobrevivência amazônica
**Versão:** 1.0.31 (conforme project.godot)
**Escopo:** Análise completa de rede, P2P, partidas 1–4 jogadores, sincronização, autoridade do anfitrião, validação de dados, desconexão/reconexão, condições de corrida, duplicação de itens, integridade, salvamento, compatibilidade de saves, entradas inválidas e explorações de mecânicas.

---

## 1. Resumo Executivo

O projeto implementa multijogador cooperativo local em rede (LAN/UDP) utilizando o modelo integrado do Godot (`SceneMultiplayer` + `ENetMultiplayerPeer`) com **autoridade centralizada no anfitrião (host)**. O host é o servidor; clientes enviam intenções de entrada e ações via RPC, e o host re-transmite o estado completo do mundo (`farm.state`) e posições dos atores.

**Estado geral:** funcional para cenários básicos de 2–4 jogadores (coberto pelos testes `network.gd` e `reconnect.gd`), mas apresenta **falhas críticas de integridade de estado, salvamento em multijogador, autenticação fraca e ausência total de mecanismo de reconexão**. Não há validação cruzada de dados recebidos pelo cliente, não há rate-limiting global de RPCs, e o salvamento automático durante a sessão cooperativa descarta inventários de jogadores não-host.

A seguir, os problemas são divididos em **confirmados** (evidência direta no código) e **suspeitas** (necessitam de validação prática ou estão parcialmente mitigadas).

---

## 2. Arquitetura de Rede Descoberta

### 2.1 Topologia e transporte
- `ENetMultiplayerPeer` sobre UDP, porta `31842` (constante `PORT` em `systems/village.gd:11`).
- `create_server(PORT, MAX_PLAYERS - 1)` → suporte a **host + até 3 clientes = 4 jogadores no total** (`systems/village.gd:12`, `547`).
- `session.server_relay = false` (`systems/village.gd:97`) → encaminhamento direto entre pares (sem relay pelo servidor para tráfego entre clientes).
- Nenhuma chamada a `set_timeout()` no peer ENet → detecção de desconexão depende do timeout padrão do ENet.

### 2.2 Modelo de autoridade
- **Host-autoritário:** todos os RPCs de ação são decorados com `@rpc("any_peer", "call_remote", "reliable")` e começam com `if not multiplayer.is_server(): return`. O servidor usa `multiplayer.get_remote_sender_id()` como identificador do ator que originou a ação.
- O cliente envia `input_intent.rpc_id(1, dir)` a cada ~85 ms (`systems/village.gd:1782–1792`).
- O host transmite de volta para todos: `receive.rpc(positions, styles, fauna_snap, clock)` e `receive_world.rpc(farm.state, farm.hands)` (`systems/village.gd:1977–1981`).
- `receive_world` é marcado `("authority", "call_remote", "unreliable_ordered")` — substitui integralmente `farm.state` no cliente (`systems/village.gd:1696`).

### 2.3 Fluxo de conexão
1. `host_game()` cria o servidor ENet e define `online = true` (`systems/village.gd:543–552`).
2. `join_game(address)` cria cliente ENet, grava o save local antes de entrar (`systems/village.gd:554–566`), define `joining = true`.
3. `begin_auth` / `authenticate` validam um `room_secret` compartilhado (`"RootsOfTime:3:" + pin`) (`systems/village.gd:523–537`).
4. `joined()` define `connected = true` e avisa clientes (`systems/village.gd:568–573`).
5. `peer_in` / `peer_out` criam/removem atores e ajustam `farm.participants` (`systems/village.gd:603–614`).

### 2.4 Sincronização de estado
- `farm.state` (dicionário monolítico do `survival.gd`) é enviado do host para clientes via `receive_world`.
- Posições dos atores vão via `receive` (PackedInt32Array da fauna via `wildlife.serialize_net_packed`).
- Inventários, barras de atalhos, vida, fome, sede, progresso de abrigos, fogueiras, estações, missões e conquistas vivem dentro de `farm.state`.

### 2.5 Salvamento
- `Save.write()` (`systems/save.gd:167–217`) grava apenas o peer 1. Inventários de pares 2–4 são **despejados no baú compartilhado (`storage`)** e seus vitais/slots/barras são apagados do dicionário antes de gravar.
- Slots: 3 (`user://floresta_slot1/2/3.save`), formato binário `store_var`, versões aceitas 15 e 16 (`Save.valid()`, `systems/save.gd:14–17`).
- Auto-salvamento a cada 14 segundos durante o jogo (`systems/village.gd:1958–1961`).

---

## 3. Problemas Confirmados

Cada item segue o modelo: ID, gravidade, sistema, arquivo/linha, descrição, comportamento atual vs esperado, evidência, passos para reprodução, causa raiz, solução proposta, impacto e teste de validação.

---

### MP-001 — Substituição irrestrita do estado do cliente pelo servidor sem validação

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-001 |
| **Gravidade** | Crítica |
| **Sistema** | Rede / Sincronização de estado |
| **Arquivo/linha** | `systems/village.gd:1692–1711` (`receive_world`) |
| **Descrição** | O cliente recebe o dicionário `farm.state` completo do host via RPC `receive_world` (`unreliable_ordered`) e faz `farm.state = s` diretamente, sem qualquer validação de estrutura, tipos, ranges ou consistência. Um host comprometido (ou um bug no host) pode injetar estado malformado (vitais negativos, contagens de itens absurdas, itens inexistentes, posições fora do mundo) e o cliente aplicará cegamente. |
| **Atual vs esperado** | Atual: substituição total e confiante. Esperado: validar o dicionário recebido contra um esquema esperado (mesma lógica de `Save.valid()`) antes de aplicar, rejeitando ou ignorando campos inválidos. |
| **Evidência** | `systems/village.gd:1696`: `farm.state = s` sem qualquer chamada a validação. O único validador existente é `Save.valid()` (`systems/save.gd:14`), que não é invocado aqui. |
| **Reprodução** | 1. Inicie sessão cooperativa como cliente. 2. Tenha o host enviar um `receive_world` com `vitals` contendo `hp = -99999` ou `inventories` com `count = 999999999`. 3. Observe que o cliente aplica o estado sem rejeição. |
| **Causa raiz** | Ausência de função de validação de estado de rede (`net_validate_state`) equivalente à validação de save. |
| **Solução proposta** | Criar `validate_net_state(s: Dictionary) -> bool` em `survival.gd` ou `village.gd`, reutilizando regras de `Save.valid()`, e chamá-la no início de `receive_world`. Se inválido, ignorar o pacote e manter o estado local. |
| **Impacto** | Corrupção de estado do cliente, trapaça por host malicioso, desincronia irreversível, possíveis crashes por tipos inesperados. |
| **Teste de validação** | Teste automatizado que envia `receive_world` com estado inválido (ex: `hp < 0`, item count não-inteiro) e afirma que `farm.state` do cliente não é alterado. |

---

### MP-002 — Salvamento em multijogador descarta inventários de jogadores não-host

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-002 |
| **Gravidade** | Crítica |
| **Sistema** | Persistência / Salvamento |
| **Arquivo/linha** | `systems/save.gd:173–204` (`Save.write`) |
| **Descrição** | Ao gravar o save durante uma sessão cooperativa, `Save.write()` preserva apenas o inventário, vitais, slot selecionado, barra de atalhos e usable bar do **peer 1**. Os inventários de peers 2–4 são iterados, cada item é movido para `state.storage` (baú compartilhado), e então os mapas desses pares são apagados (`inventories.erase`, `selected_slot.erase`, `usable_bar.erase`, `active_usable.erase`). Isso significa que, ao salvar e recarregar, jogadores 2–4 começam com mochila vazia e perdem o equipamento em mãos. |
| **Atual vs esperado** | Atual: inventários não-host são esvaziados para storage. Esperado: salvar o estado de todos os participantes (ou, ao menos, não destruir o inventário de quem ainda está conectado). |
| **Evidência** | `systems/save.gd:173–197`: laço sobre `saved.vitals.keys()` e `invs.keys()` que apaga tudo onde `int(peer_id) != 1`. |
| **Reprodução** | 1. Inicie cooperativa com 2 jogadores. 2. Peça ao jogador 2 para coletar itens únicos. 3. Espere o auto-save (14 s) ou force `return_to_title` / `Save.write`. 4. Recarregue o save: o jogador 2 não terá mais os itens coletados (estão no baú, acessível apenas na mesa da casa). |
| **Causa raiz** | `Save.write()` foi projetado para saves de jogador único e não foi adaptado para multijogador persistente. |
| **Solução proposta** | Modificar `Save.write()` para preservar inventários de todos os peers ativos (ou gravar um save por slot de jogador). Alternativamente, salvar o estado completo de todos os pares e, ao carregar em sessão cooperativa, redistribuir os inventários pelos respectivos IDs de peer. |
| **Impacto** | Perda de progresso e itens de jogadores não-host a cada auto-save (14 s) ou salvamento manual. |
| **Teste de validação** | Teste que inicia sessão cooperativa, adiciona item ao peer 2, chama `Save.write(farm)`, recarrega via `Save.recover` e afirma que `inventory_total(2, item) > 0`. |

---

### MP-003 — Autenticação de sala fraca: senha em texto plano, sem rate limiting

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-003 |
| **Gravidade** | Alta |
| **Sistema** | Rede / Segurança / Autenticação |
| **Arquivo/linha** | `systems/village.gd:543–550` (`host_game`), `:523–537` (`begin_auth`/`authenticate`), `:603` (`peer_in`) |
| **Descrição** | A senha da sala (`room_secret = "RootsOfTime:3:" + hud.pin.text`) é enviada em texto plano via `send_auth` no handshake (`begin_auth`, linha 525). Não há criptografia TLS (ENet não cifra por padrão), não há rate limiting de tentativas de conexão, e não há bloqueio de endereço após falhas repetidas de autenticação. Um atacante na rede local pode fazer brute-force do PIN. |
| **Atual vs esperado** | Atual: handshake em texto plano, tentativas ilimitadas. Esperado: desafio-resposta com nonce, ou ao menos rate limiting e bloqueio temporário de IP após N falhas. |
| **Evidência** | `systems/village.gd:525`: `(multiplayer as SceneMultiplayer).send_auth(id, room_secret.to_utf8_buffer())` envia o segredo cru. `authenticate` (linha 530) compara diretamente com `room_secret.to_utf8_buffer()`. Não existe contador de falhas por endereço. |
| **Reprodução** | 1. Anfitrião abre sala com PIN fraco (ex: "1234"). 2. Um cliente malicioso tenta conectar com milhares de PINs diferentes em sequência rápida. 3. Nenhuma limitação é aplicada; a conexão eventualmente succeeds ao acertar. |
| **Causa raiz** | Autenticação baseada exclusivamente em segredo compartilhado estático, transmitido sem cifragem e sem controle de frequência. |
| **Solução proposta** | Implementar rate limiting no `peer_in` / `authenticate` (máximo de N tentativas por janela de tempo por endereço IP) e considerar desafio-resposta com nonce gerado pelo servidor. |
| **Impacto** | Acesso não autorizado a salas privadas, possibilidade de disruptão por conexões falsas, exposição de dados de jogo de outros jogadores. |
| **Teste de validação** | Teste que tenta conectar com PIN incorreto repetidamente em curto intervalo e afirma que a conexão é rejeitada após o limite (ex: 5 falhas → bloqueio de 30 s). |

---

### MP-004 — Ausência de mecanismo de reconexão e preservação de estado ao reconectar

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-004 |
| **Gravidade** | Alta |
| **Sistema** | Rede / Desconexão e reconexão |
| **Arquivo/linha** | `systems/village.gd:575–597` (`leave_game`), `:609–613` (`peer_out`), `:1825–1849` (`farm.release` em `survival.gd`) |
| **Descrição** | Quando um peer se desconecta (voluntariamente ou por falha de rede), `peer_out` chama `farm.release(id)` e `remove_actor(id)`. `farm.release` move todo o inventário do jogador para o `storage` compartilhado e apaga seus vitais, slots, barras e mãos (`survival.gd:1844–1849`). Não existe qualquer mecanismo para o mesmo jogador reconectar e recuperar seu personagem, inventário ou progresso. O teste `reconnect.gd` apenas valida que a reconexão funciona após rejeição de senha, não que o estado do jogador retorna. |
| **Atual vs esperado** | Atual: desconexão = perda total do estado local daquele peer. Esperado: manter o estado do jogador por um período de tolerância (ex: 60 s) permitindo reconexão com o mesmo ID, ou reatribuir o estado salvo ao mesmo peer ID ao reconectar. |
| **Evidência** | `systems/village.gd:609–613`: `peer_out` remove imediatamente. `survival.gd:1825–1849`: `release` esvazia o personagem. Nenhuma função de `reconnect_player(id, state)` existe no código. |
| **Reprodução** | 1. Inicie cooperativa com 2 jogadores. 2. Jogador 2 coleta itens e progride. 3. Desconecte o cliente 2 (feche janela ou interrompa rede). 4. Reconecte o cliente 2 com o mesmo endereço/PIN. 5. Observe que o jogador 2 reaparece com inventário vazio, sem seus itens e progresso. |
| **Causa raiz** | Não há persistência de estado de peer desconectado nem mapeamento de identidade persistente além da sessão ENet. |
| **Solução proposta** | Manter um buffer de estado de peers desconectados por um tempo limitado (ex: `disconnected_peers: Dictionary` no `farm.state`), permitindo que o mesmo endereço/peerID recupere inventário e vitais ao reconectar. Se o peerID for reutilizado por outro jogador, iniciar novo personagem. |
| **Impacto** | Qualquer desconexão acidental (Wi-Fi instável, queda de energia do cliente) resulta em perda de progresso daquele jogador. |
| **Teste de validação** | Teste que simula desconexão de um peer, aguarda menos que o tempo de tolerância, reconecta e afirma que o inventário e vitais do peer são restaurados. |

---

### MP-005 — Host é ponto único de falha (SPOF)

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-005 |
| **Gravidade** | Alta |
| **Sistema** | Rede / Arquitetura |
| **Arquivo/linha** | `systems/village.gd:446` (`server_disconnected`), `:599–601` (`failed`), `:699–702` (`return_to_title`) |
| **Descrição** | Se o anfitrião desconectar, `multiplayer.server_disconnected` dispara `failed()` → `leave_game()`, que encerra a sessão para todos, recria o `Survival` do zero e retorna ao modo individual. Não há migração de host, não há servidor dedicado, e todos os clientes são expulsos simultaneamente. |
| **Atual vs esperado** | Atual: queda do host = queda de toda a partida. Esperado: promover um cliente a novo host, ou ao menos notificar e permitir que clientes tentem reconectar a um novo anfitrião. |
| **Evidência** | `systems/village.gd:446`: `multiplayer.server_disconnected.connect(failed)`. `failed()` (linha 599) chama `leave_game()` que reseta tudo. |
| **Reprodução** | 1. Inicie cooperativa com host + cliente. 2. Feche a janela do host. 3. Observe que o cliente recebe `connection_failed` / `server_disconnected` e é retornado ao título sozinho. |
| **Causa raiz** | Arquitetura host-cliente sem failover nem host migratório. |
| **Solução proposta** | Implementar eleição de novo host entre clientes restantes, ou notificar os clientes e oferecer opção de "reconectar como host" mantendo o último estado conhecido. |
| **Impacto** | A partida inteira é perdida se o host sair ou tiver queda de rede. |
| **Teste de validação** | Teste que encerra o processo do host enquanto clientes estão conectados e afirma que os clientes não travaram e podem iniciar nova sessão. |

---

### MP-006 — Ausência de rate limiting global em RPCs

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-006 |
| **Gravidade** | Alta |
| **Sistema** | Rede / Segurança |
| **Arquivo/linha** | `systems/village.gd:900–1037` (todos os `request_*`), `:1685–1689` (`input_intent`) |
| **Descrição** | Não existe rate limiting global nos RPCs de cliente. Apenas cooldowns pontuais existem (`last_actions` com 210 ms em `perform`, `last_hunt_actions` com 480 ms em `perform_hunt`, `chat_times` com 650 ms em `post_chat`). Um cliente pode enviar RPCs `request_inventory_drop`, `request_consume`, `request_select_inventory_slot`, etc. em loop rápido, forçando o servidor a processar ações repetidas além do ritmo humano normal. |
| **Atual vs esperado** | Atual: sem limite de frequência de RPC por remetente. Esperado: token bucket ou janela deslizante por remetente (ex: máximo 20 RPCs por segundo). |
| **Evidência** | `systems/village.gd:1506–1507`: `last_actions` só limita `perform`, não todos os RPCs. Nenhum contador global de RPC por `get_remote_sender_id()` existe. |
| **Reprodução** | 1. Como cliente, envie `request_inventory_drop.rpc_id(1, slot_idx)` em loop acelerado (script externo ou modificação local). 2. Observe que o servidor processa cada um, esvaziando o inventário rapidamente sem limite de taxa. |
| **Causa raiz** | Ausência de camada de throttling de RPC antes da execução da ação. |
| **Solução proposta** | Adicionar `_rpc_rate_limiter(sender_id) -> bool` no início de cada RPC `request_*`, rejeitando RPCs excedentes. |
| **Impacto** | Possível exaustão do servidor, ações automatizadas (macro/farm), desincronia de estado por enfileiramento excessivo. |
| **Teste de validação** | Teste que envia 100 RPCs `request_inventory_drop` em 1 segundo e afirma que apenas uma fração razoável é processada (o restante é rejeitado por rate limit). |

---

### MP-007 — Validação insuficiente de argumentos de RPC (Vector2 e strings)

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-007 |
| **Gravidade** | Média |
| **Sistema** | Rede / Validação de entrada |
| **Arquivo/linha** | `systems/village.gd:1163` (`request_place_campfire`), `:1001` (`request_hunt`), `:1481` (`request_action`), `:1685` (`input_intent`) |
| **Descrição** | Vários RPCs aceitam parâmetros `Vector2` ou `String` sem verificar se são finitos, estão dentro dos bounds do mundo, ou pertencem a uma lista de valores permitidos. Exemplo: `request_hunt(aim)` recebe um `aim: Vector2` que é usado diretamente em `wildlife.shoot_arrow`; `request_place_campfire(pos)` recebe posição sem verificação de finitude ou bounds. |
| **Atual vs esperado** | Atual: `input_intent` verifica apenas `dir.is_finite()` (linha 1688). Outros RPCs não verificam nada além de regras internas de jogo. Esperado: validar `is_finite()`, range dentro de `Layout.WORLD_SIZE` / bounds da zona, e whitelist de `key`/`expected_action`. |
| **Evidência** | `systems/village.gd:1001–1004`: `request_hunt(aim)` não valida `aim.is_finite()` nem magnitude. `systems/village.gd:1163–1165`: `request_place_campfire(pos, flip_h)` repassa `pos` para `perform_place_campfire` sem checagem de finitude. |
| **Reprodução** | 1. Como cliente com acesso ao script, envie `request_hunt.rpc_id(1, Vector2(inf, inf))`. 2. Observe que o servidor processa e pode produzir comportamento inesperado em `shoot_arrow` (`_arrow_intersection` recebe `INF`). |
| **Causa raiz** | Confiança implícita nos argumentos enviados por clientes via RPC. |
| **Solução proposta** | Adicionar validações de entrada no início de cada RPC `request_*`: `if not aim.is_finite(): return`, `if not pos.is_finite() or not Layout.BOUNDS.has_point(pos): return`, whitelist de `key` em `request_action`. |
| **Impacto** | Possíveis erros de execução no host, desincronia, trapaça por posição forçada (teleporte indireto). |
| **Teste de validação** | Teste que envia RPCs com `Vector2(nan, nan)` e `Vector2(inf, inf)` e afirma que o servidor não crasha e não altera estado. |

---

### MP-008 — Auto-salvamento a cada 14 s durante multijogador corrompe saves de não-host

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-008 |
| **Gravidade** | Média |
| **Sistema** | Persistência / Rede |
| **Arquivo/linha** | `systems/village.gd:1958–1961` (`_physics_process`), `:systems/save.gd:167–217` (`Save.write`) |
| **Descrição** | O host salva automaticamente a cada 14 segundos (`save_timer >= 14.0`). Como `Save.write()` descarta inventários de não-host (MP-002), o auto-save periódico durante a sessão cooperativa sobrescreve o arquivo de save com um estado onde apenas o host tem inventário. Jogadores que desconectarem depois disso perdem tudo o que carregavam. |
| **Atual vs esperado** | Atual: auto-save destrutivo para não-host. Esperado: não salvar durante sessão cooperativa, ou salvar estado completo de todos os peers. |
| **Evidência** | `systems/village.gd:1958–1961`: `if save_timer >= 14.0: save_timer = 0.0; if not test_mode and not Save.write(farm): ...`. |
| **Reprodução** | 1. Inicie cooperativa. 2. Jogador 2 coleta itens raros. 3. Aguarde 15 s (auto-save). 4. Jogador 2 desconecta e reconecta. 5. Itens do jogador 2 foram perdidos. |
| **Causa raiz** | Lógica de save de jogador único aplicada indistintamente a sessões cooperativas. |
| **Solução proposta** | Desabilitar `Save.write()` automático enquanto `connected == true`, ou estender o save para incluir todos os peers. |
| **Impacto** | Perda periódica de itens de jogadores não-host. |
| **Teste de validação** | Teste que inicia cooperativa, adiciona item ao peer 2, aguarda >14 s, recarrega save e afirma que o item do peer 2 ainda existe. |

---

### MP-009 — `receive_world` usa `unreliable_ordered` para estado crítico

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-009 |
| **Gravidade** | Média |
| **Sistema** | Rede / Sincronização |
| **Arquivo/linha** | `systems/village.gd:1717` (`receive_world` RPC annotation), `:1978–1981` (envio) |
| **Descrição** | `receive_world` é anotado como `("authority", "call_remote", "unreliable_ordered")`. Pacotes não confiáveis podem ser perdidos em rede congestionada. Como o cliente substitui totalmente seu estado por esse pacote, a perda de um pacote de estado deixa o cliente desincronizado até o próximo envio bem-sucedido (que ocorre a cada ~0,75 s ou quando `dirty`). |
| **Atual vs esperado** | Atual: estado crítico via unreliable. Esperado: `reliable` para `receive_world`, ou mecanismo de confirmação/acks e reenvio. |
| **Evidência** | `systems/village.gd:1717`: `@rpc("authority", "call_remote", "unreliable_ordered")`. |
| **Reprodução** | 1. Em rede com perda de pacotes simulada, observe que o cliente fica com estado desatualizado por períodos visíveis. |
| **Causa raiz** | Escolha de modo de entrega inadequado para estado completo do jogo. |
| **Solução proposta** | Alterar para `reliable` ou, no mínimo, enviar estado crítico (vitais, inventário) via RPC confiável separado. |
| **Impacto** | Desincronia temporária de inventário, vida e progresso entre clientes e host. |
| **Teste de validação** | Teste com simulação de perda de pacotes que afirma que o estado do cliente eventualmente converge com o host. |

---

### MP-010 — Nenhuma validação de versão futura / migração de saves

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-010 |
| **Gravidade** | Média |
| **Sistema** | Persistência / Compatibilidade de saves |
| **Arquivo/linha** | `systems/save.gd:14–17` (`Save.valid`) |
| **Descrição** | `Save.valid()` aceita apenas versões 15 e 16 (`if not (ver in [15, 16]): return false`). Não há código de migração para versões futuras (v17+). Um save de versão futura será rejeitado e o jogador terá de começar do zero. |
| **Atual vs esperado** | Atual: rejeição imediata de versões não listadas. Esperado: suporte a migração de saves antigos e aceitação controlada de versões futuras com campos default. |
| **Evidência** | `systems/save.gd:16`: `if not (ver in [15, 16]): return false`. |
| **Reprodução** | 1. Crie um save manual com `"version": 17`. 2. Tente carregar via `Save.recover`. 3. Observe que retorna `defaults` (save ignorado). |
| **Causa raiz** | Controle de versão rígido sem estratégia de migração. |
| **Solução proposta** | Implementar função de migração por versão (v15→v16, v16→v17, etc.) e aceitar versões >= 16 aplicando defaults para campos ausentes. |
| **Impacto** | Incompatibilidade de saves entre atualizações do jogo. |
| **Teste de validação** | Teste que grava um save com versão 16 e carrega com sucesso, e um com versão 17 que seja migrado corretamente (ou rejeitado com mensagem clara). |

---

### MP-011 — `Save.valid()` não valida ranges de vitais, inventário ou posições

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-011 |
| **Gravidade** | Média |
| **Sistema** | Persistência / Integridade de dados |
| **Arquivo/linha** | `systems/save.gd:14–85` (`Save.valid`) |
| **Descrição** | `valid()` verifica tipos de campos mas **não valida ranges**: `hp` pode ser negativo, `hunger`/`thirst` podem exceder 100, `stamina` pode ser negativo, contagens de itens no inventário podem ser absurdamente grandes, posições de fogueiras/estações podem estar fora do mundo, `shelter_stage` é limitado (0–5) mas `shelter_progress` não é. |
| **Atual vs esperado** | Atual: apenas checagem de tipo. Esperado: validação de ranges (hp 0–max, hunger/thirst 0–100, contagens >= 0, posições finitas dentro de `Layout.WORLD_SIZE`). |
| **Evidência** | `systems/save.gd:28–32`: valida `time`, `shelter_stage`, `age_stage`, `avatar`, `water`, mas nada sobre conteúdos de `vitals`, `inventories`, `campfires[.pos]`. |
| **Reprodução** | 1. Edite o arquivo `.save` para definir `vitals[1].hp = -500`. 2. Carregue via `Save.recover`. 3. Observe que é aceito. |
| **Causa raiz** | Validação de save focada em estrutura, não em semântica de valores. |
| **Solução proposta** | Estender `valid()` com checagens de range para `vitals`, contagens de itens, posições e progressos. |
| **Impacto** | Saves corrompidos podem ser carregados, causando comportamento imprevisível no jogo. |
| **Teste de validação** | Teste que grava save com valores fora de range e afirma que `Save.valid()` retorna `false`. |

---

### MP-012 — Itens descartados são destruídos, não dropados no mundo

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-012 |
| **Gravidade** | Baixa |
| **Sistema** | Inventário / Mecânica de item |
| **Arquivo/linha** | `systems/survival.gd:920–930` (`drop_inventory_slot`) |
| **Descrição** | `drop_inventory_slot` remove um item do inventário e retorna uma mensagem de texto ("Descartou 1× X da mochila"), mas **não spawns nenhuma entidade no mundo**. O item some definitivamente do jogo. Em multijogador, um jogador não pode trocar itens diretamente dropping no chão para outro pegar. |
| **Atual vs esperado** | Atual: item é apagado. Esperado: item deveria ser dropado como entidade no chão (ou, pelo menos, não ser destruído sem intenção explícita). |
| **Evidência** | `systems/survival.gd:920–930`: não há criação de `Node2D` nem adição a `hunting_drops`/`placed_stations`. |
| **Reprodução** | 1. Com item no inventário, use `drop_inventory_slot(1, idx)`. 2. Observe que o item some e não aparece em nenhuma posição do mundo. |
| **Causa raiz** | Função de descarte implementada apenas como remoção de inventário, sem representação visual/mundo. |
| **Solução proposta** | Adicionar opção de dropar item como entidade no mundo (próximo ao ator) que outros jogadores possam coletar, ou documentar que descarte = destruição. |
| **Impacto** | Não há perda acidental crítica, mas impede troca direta de itens entre jogadores cooperativos. |
| **Teste de validação** | Teste que chama `drop_inventory_slot` e afirma que o item saiu do inventário (comportamento atual documentado). |

---

### MP-013 — `ENetMultiplayerPeer` sem `set_timeout` configurado

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-013 |
| **Gravidade** | Baixa |
| **Sistema** | Rede / Detecção de desconexão |
| **Arquivo/linha** | `systems/village.gd:546–547` (`host_game`), `:557–558` (`join_game`) |
| **Descrição** | Nenhuma chamada a `peer.set_timeout(...)` é feita ao criar servidor ou cliente. O tempo de detecção de peer "zumbi" (conexão travada sem desconexão limpa) depende dos padrões do ENet, que podem demorar segundos ou mais. Durante esse período, o ator do peer travado permanece no mundo e o host pode manter estado órfão. |
| **Atual vs esperado** | Atual: detecção padrão do ENet. Esperado: `set_timeout` explícito (ex: 2 s / 800 ms / 2500 ms, similar ao teste `fifth_is_refused` em `network.gd:175`). |
| **Evidência** | `systems/village.gd:547`: `peer.create_server(PORT, MAX_PLAYERS - 1)` sem `set_timeout`. |
| **Reprodução** | 1. Traga um cliente para o estado de conexão travada (cabo de rede removido sem fechamento limpo). 2. Observe que `peer_disconnected` não dispara imediatamente. |
| **Causa raiz** | Configuração padrão do ENet não ajustada para detecção rápida. |
| **Solução proposta** | Chamar `peer.set_timeout(2000, 800, 2500)` após `create_server` / `create_client`. |
| **Impacto** | Atraso na limpeza de estado de peers desconectados de forma suja. |
| **Teste de validação** | Teste que interrompe a rede de um cliente e afirma que `peer_disconnected` dispara em <= 5 s. |

---

### MP-014 — Nenhuma proteção contra replay de RPCs

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-014 |
| **Gravidade** | Baixa |
| **Sistema** | Rede / Segurança |
| **Arquivo/linha** | Todos os RPCs em `systems/village.gd` (`request_*`, `:900` enfileirado) |
| **Descrição** | RPCs não carregam número de sequência nem timestamp. Embora o ENet forneça garantias de entrega confiável para RPCs marcados `reliable`, um cliente comprometido poderia capturar e reenviar (replay) RPCs de ação legítimos (ex: `request_consume`, `request_inventory_drop`) para duplicar efeitos se o servidor não rastrear RPCs já processados. Como o processamento é single-threaded e estadoful, o replay de `consume` só funcionaria se o item ainda estivesse no inventário; ainda assim, não há proteção explícita. |
| **Atual vs esperado** | Atual: sem anti-replay. Esperado: nonce ou sequência por remetente para RPCs críticos. |
| **Evidência** | Nenhum campo de sequência nos assinaturas dos RPCs `request_*` (ex: `systems/village.gd:920–923`). |
| **Reprodução** | 1. Como cliente comprometido, capture o pacote RPC de `request_consume` e reenvie-o rapidamente antes que o estado seja sincronizado de volta. 2. Se o item ainda estiver no inventário local do cliente antes do `receive_world` chegar, o consumo pode ser duplicado localmente (embora o servidor rejeite o segundo porque o item já sumiu). |
| **Causa raiz** | Ausência de mecanismo de detecção de mensagens duplicadas. |
| **Solução proposta** | Adicionar `last_rpc_seq: Dictionary` por remetente e rejeitar RPCs com sequência <= já processada, para ações de estado mutante (consumir, drop, craft, build). |
| **Impacto** | Baixo em prática (devido ao processamento single-threaded), mas é uma falha de princípio de segurança de rede. |
| **Teste de validação** | Teste que reenvia o mesmo RPC `request_consume` duas vezes seguidas e afirma que apenas uma consumo ocorre. |

---

### MP-015 — Chat sem filtro de conteúdo

| Campo | Detalhe |
|-------|---------|
| **ID** | MP-015 |
| **Gravidade** | Baixa |
| **Sistema** | Rede / Chat |
| **Arquivo/linha** | `systems/village.gd:1752–1760` (`post_chat`) |
| **Descrição** | O chat limita a mensagem a 120 caracteres e aplica cooldown de 650 ms por jogador, mas não filtra conteúdo ofensivo, spam de caracteres repetidos, ou tente de injeção de comandos. A identidade do emissor é previsível ("Anfitrião" ou "Companheiro %04d"). |
| **Atual vs esperado** | Atual: apenas limpeza de quebras de linha e tamanho. Esperado: filtro de profanidade opcional e limite de repetição de caracteres. |
| **Evidência** | `systems/village.gd:1753`: `var clean := message.strip_edges().replace("\n", " ").left(120)`. Nenhuma outra validação. |
| **Reprodução** | 1. Envie mensagem com 120 caracteres repetidos ou conteúdo ofensivo via chat. 2. Observe que é exibida sem filtro. |
| **Causa raiz** | Chat implementado apenas para comunicação básica, sem moderação. |
| **Solução proposta** | Adicionar lista de palavras proibidas opcional e limitar repetição de mesmo caractere. |
| **Impacto** | Experiência social negativa; não afeta integridade do jogo. |
| **Teste de validação** | Teste que envia mensagem ofensiva e afirma que é filtrada (se filtro implementado) ou documenta que não há filtro. |

---

## 4. Suspeitas e Pontos de Atenção (não confirmados como defeitos de código)

Os itens abaixo foram investigados. Alguns são comportamentos intencionais ou mitigados pela arquitetura single-threaded do Godot, mas merecem atenção em testes de validação.

| ID | Suspeita | Avaliação | Arquivo/linha |
|----|----------|-----------|---------------|
| **SP-001** | Condição de corrida na coleta simultânea do mesmo drop de caça por dois jogadores, causando duplicação de carne. | **Descartada como defeito.** Godot é single-threaded; RPCs do servidor são processados sequencialmente. `collect_drop` apaga o drop (`drops.erase(key)`, `wildlife.gd:826`) antes de retornar. O segundo jogador encontra `drop.is_empty()` e recebe nada. O teste `network.gd:137–138` já valida isso (chama `request_action` duas vezes para o mesmo drop e espera apenas 1 carne). | `wildlife.gd:819–827`; `village.gd:1025–1037` |
| **SP-002** | Duplicação de itens ao mover rapidamente entre slots de inventário/barra de atalhos em multijogador. | **Não confirmada.** Todas as operações de inventário vão via RPC para o servidor, que as executa sequencialmente. `swap_inventory_slots`, `assign_usable_slot`, `take_active_item` são atômicas no servidor. | `survival.gd:868–918`, `735–772` |
| **SP-003** | `server_relay = false` pode expor endereços IP reais dos pares em comunicação P2P direta. | **Não confirmada.** Depende da implementação do ENet no Godot 4.7; com `server_relay = false`, pacotes entre clientes podem não passar pelo servidor, mas os RPCs de jogo ainda são processados pelo host. Requer teste de rede para confirmar exposição de IP. | `village.gd:97` |
| **SP-004** | Perda de pacotes `receive_world` (unreliable_ordered) pode deixar clientes desincronizados por vários segundos. | **Confirmada como risco de UX, não de segurança.** Classificada como MP-009. | `village.gd:1717` |
| **SP-005** | Nenhum heartbeat customizado além do ENet; peers travados podem não ser detectados rapidamente. | **Confirmada como risco.** Classificada como MP-013. | `village.gd:547` |
| **SP-006** | Um cliente pode enviar `input_intent` com direção forçada para "pular" ou mover outro jogador? | **Descartada.** O servidor aplica a direção apenas ao `get_remote_sender_id()` (`directions[id] = dir`, `village.gd:1689`). Não há como um cliente mover o ator de outro. | `village.gd:1686–1689` |
| **SP-007** | `select_inventory_slot` e `usable_assign` podem ser usados para equipar itens que o jogador não possui? | **Descartada.** O servidor valida posse via `ensure_inventory`, `inventory_count`, `has_ingredients` antes de mutar. | `survival.gd:707–751`, `962–985` |
| **SP-008** | `hands` (item em mãos) é sincronizado via `receive_world`; um cliente pode ler o `hands` de outro jogador. | **Baixo risco.** O `farm.state` completo (incluindo `hands` de todos) é enviado para todos os clientes. Não é uma vulnerabilidade de execução, apenas exposição de estado. | `village.gd:1692–1697`, `survival.gd:515` |
| **SP-009** | Falta de sanitarização do `room_secret` (PIN) — caracteres especiais podem quebrar o handshake. | **Baixo risco.** O secret é tratado como `PackedByteArray` via `to_utf8_buffer()`; não há injeção de comando possível. | `village.gd:545`, `525` |
| **SP-010** | Save em formato binário `store_var` pode ser editado externamente (não criptografado, não assinado). | **Risco conhecido.** Saves em `user://` são acessíveis ao usuário. Não há assinatura digital nem criptografia. Aceitável para jogo single-player/co-op local, mas não protege contra edição de save pelo próprio jogador. | `save.gd:207–208` |

---

## 5. Matriz de Gravidade dos Problemas Confirmados

| ID | Gravidade | Sistema | Área |
|----|-----------|---------|------|
| MP-001 | Crítica | Rede / Sincronização | Validação de estado recebido |
| MP-002 | Crítica | Persistência | Salvamento multijogador |
| MP-003 | Alta | Rede / Segurança | Autenticação |
| MP-004 | Alta | Rede / Desconexão | Reconexão / estado de peer |
| MP-005 | Alta | Rede / Arquitetura | SPOF do host |
| MP-006 | Alta | Rede / Segurança | Rate limiting de RPC |
| MP-007 | Média | Rede / Validação | Argumentos de RPC |
| MP-008 | Média | Persistência / Rede | Auto-save destrutivo |
| MP-009 | Média | Rede / Sincronização | Modo de entrega unreliable |
| MP-010 | Média | Persistência | Compatibilidade de versão de save |
| MP-011 | Média | Persistência | Validação de ranges de save |
| MP-012 | Baixa | Inventário | Descarte destrutivo |
| MP-013 | Baixa | Rede | Timeout de peer |
| MP-014 | Baixa | Rede / Segurança | Replay de RPC |
| MP-015 | Baixa | Rede / Chat | Filtro de conteúdo |

---

## 6. Evidências Consolidadas (trechos de código)

### 6.1 Autoridade host e validação ausente
```gdscript
# systems/village.gd:900–903
@rpc("any_peer", "call_remote", "reliable")
func request_consume(slot_idx: int = -1) -> void:
	if not multiplayer.is_server(): return
	perform_consume(multiplayer.get_remote_sender_id(), slot_idx)
```

### 6.2 Substituição total de estado do cliente
```gdscript
# systems/village.gd:1692–1697
@rpc("authority", "call_remote", "unreliable_ordered")
func receive_world(s: Dictionary, hands_map: Dictionary) -> void:
	if not connected: return
	# ... sem validação de s ...
	farm.state = s
	farm.hands = hands_map
```

### 6.3 Descarta inventários de não-host no save
```gdscript
# systems/save.gd:173–185
for peer: Variant in saved.vitals.keys():
	if int(peer) != 1:
		saved.vitals.erase(peer)
var invs: Dictionary = saved.get("inventories", {})
for peer_id: Variant in invs.keys():
	if int(peer_id) != 1:
		for sl: Dictionary in invs[peer_id]:
			for _c in range(int(sl.get("count", 0))):
				saved.storage.append(str(sl.item))
		invs.erase(peer_id)
```

### 6.4 Auto-save periódico
```gdscript
# systems/village.gd:1958–1961
if save_timer >= 14.0:
	save_timer = 0.0
	if not test_mode and not Save.write(farm):
		hud.status("Falha ao gravar o progresso da floresta.")
```

### 6.5 Release de peer desconectado
```gdscript
# systems/survival.gd:1825–1849
func release(id: int) -> void:
	state.jobs.erase(fishing_job_key(id))
	var inv := ensure_inventory(id)
	var dumped := false
	for sl: Dictionary in inv:
		...
		state.storage.append(nm)
	...
	state.inventories.erase(id)
	state.selected_slot.erase(id)
	state.get("usable_bar", {}).erase(id)
	state.get("active_usable", {}).erase(id)
	hands.erase(id)
	state.special_hands.erase(id)
```

### 6.6 Autenticação em texto plano
```gdscript
# systems/village.gd:523–525
func begin_auth(id: int) -> void:
	if not multiplayer.is_server():
		(multiplayer as SceneMultiplayer).send_auth(id, room_secret.to_utf8_buffer())
```

---

## 7. Recomendações Gerais (prioritárias)

1. **Implementar validação de estado de rede** (`validate_net_state`) antes de aplicar `receive_world` no cliente (resolve MP-001).
2. **Estender `Save.write`/`recover` para preservar todos os peers** ou, no mínimo, não destruir inventários de não-host durante sessão ativa (resolve MP-002 e MP-008).
3. **Adicionar rate limiting por remetente** em todos os RPCs `request_*` (resolve MP-006).
4. **Adicionar validação de argumentos** (`is_finite`, bounds, whitelist) em RPCs que recebem `Vector2` e `String` (resolve MP-007).
5. **Implementar buffer de reconexão** para peers que desconectam temporariamente, mantendo estado por tempo limitado (resolve MP-004).
6. **Configurar `set_timeout`** no `ENetMultiplayerPeer` (resolve MP-013).
7. **Alterar `receive_world` para `reliable`** ou adicionar mecanismo de reenvio de estado crítico (resolve MP-009).
8. **Estender `Save.valid()` com checagens de range** e adicionar migração de versões futuras (resolve MP-010 e MP-011).
9. **Adicionar rate limiting de autenticação** (tentativas de PIN) (resolve MP-003).
10. **Considerar migração de host** ou, no mínimo, aviso gracioso quando o host cai (mitiga MP-005).

---

## 8. Plano de Testes de Validação

| Teste | Objetivo | ID coberto | Critério de sucesso |
|-------|----------|------------|---------------------|
| T-MP-001 | Enviar `receive_world` com estado inválido (`hp < 0`, item count não-inteiro) | MP-001 | Estado do cliente não alterado; pacote rejeitado |
| T-MP-002 | Gravar save em sessão 2 jogadores; verificar inventário do peer 2 após recarregar | MP-002 | `inventory_total(2, item)` preservado |
| T-MP-003 | Tentativas repetidas de PIN incorreto | MP-003 | Bloqueio após N falhas (rate limit) |
| T-MP-004 | Desconectar peer 2, reconectar em < tolerância, verificar estado | MP-004 | Inventário e vitais do peer 2 restaurados |
| T-MP-005 | Encerrar processo do host; observar comportamento dos clientes | MP-005 | Clientes não travam; opção de reconectar/novo host |
| T-MP-006 | Enviar 100 RPCs `request_inventory_drop` em 1 s | MP-006 | Apenas fração razoável processada |
| T-MP-007 | Enviar RPC com `Vector2(nan, nan)` e `Vector2(inf, inf)` | MP-007 | Servidor não crasha; sem alteração de estado |
| T-MP-008 | Aguardar auto-save (14 s) em sessão cooperativa; verificar save | MP-008 | Inventário de não-host preservado |
| T-MP-009 | Simular perda de pacotes; verificar convergência de estado | MP-009 | Cliente eventualmente sincroniza com host |
| T-MP-010 | Carregar save versão 17 | MP-010 | Migração aplicada ou rejeição com mensagem clara |
| T-MP-011 | Carregar save com `hp = -500`, contagens absurdas | MP-011 | `Save.valid()` retorna `false` |
| T-MP-013 | Interromper rede de cliente (cabo removido); medir tempo até `peer_disconnected` | MP-013 | Detecção <= 5 s |

---

## 9. Conclusão

O código de rede de *Roots of Time* implementa corretamente o modelo host-autoritário básico do Godot 4.x e passa nos testes funcionais de cooperação para 2–4 jogadores (`network.gd`, `reconnect.gd`). No entanto, **não foi projetado com foco em integridade adversária nem em persistência de sessão multijogador**. As lacunas mais críticas são a substituição irrestrita de estado do cliente (MP-001), a perda de inventários de não-host ao salvar (MP-002), a ausência de reconexão (MP-004), a autenticação fraca sem rate limiting (MP-003) e o SPOF do host (MP-005). Esses itens devem ser tratados antes de qualquer lançamento público com suporte a multijogador em rede.

**Relatório produzido exclusivamente pelo Agente Multiplayer.** Nenhum outro agente foi consultado. Nenhum código ou recurso do projeto foi modificado.

---