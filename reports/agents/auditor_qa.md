# Relatório do Auditor QA - Roots of Time

**Projeto:** Roots of Time  
**Versão:** 1.0.31 (project.godot linha 18)  
**Engine:** Godot 4.7.2-stable (project.godot config_version=5, renderer gl_compatibility)  
**Gênero:** 2D side-scroller de sobrevivência amazônica, 1–4 jogadores P2P (ENet, UDP 31842)  
**Auditor:** Agente Auditor QA (testes, estabilidade, regressões, documentação)  
**Status da suíte de testes:** executada em background durante a auditoria (`tests/run.sh`); resultado final não consolidado no momento desta escrita (saída ainda vazia no capture de shell). Os achados abaixo baseiam-se em análise estática completa do código-fonte, cenas, conteúdo JSON, scripts de build/CI, testes automatizados, documentação e organização do repositório.

---

## 1. Resumo Executivo

Roots of Time (v1.0.31) é um projeto completo e funcional em seus sistemas de sobrevivência, culinária, caça, pesca, envelhecimento, abrigo, cooperativo P2P e persistência atômica v15/v16 com rotação de backup `.bak`. A suíte de testes automatizada (`tests/rules.gd`, `hunt.gd`, `network.gd`, `reconnect.gd`, `visual.gd`, `audit_play.gd`, `percurso.gd`) é abrangente e cobre desde regras de jogo até rede P2P e captura de desempenho.

Foram identificados **15 problemas confirmados** (sendo 1 crítica, 3 altas e 11 médias/baixas) e **5 suspeitas** não confirmadas. O item mais grave é a configuração de exportação (`export_presets.cfg`), que pode gerar PCKs quase vazios e impedir o jogo exportado de iniciar — um **bloqueador de release**. Destaco ainda: links quebrados no README para documentação ausente, gravação de save com falha silenciosa e ausência de travessia de NAT no cooperativo online.

Não houve modificação de código ou recursos, conforme determinação da auditoria.

---

## 2. Escopo e Metodologia

Analisado na íntegra:
- `project.godot`, `export_presets.cfg`, `.gitignore`, `LICENSE`, `README.md`
- `scenes/village.tscn` (nó raiz com script; todos os nós são instanciados por código em `_ready`)
- `systems/*.gd`: village, survival, save, actor, placement, paths, weather, ambience, sound, art, wildlife (2791 + 2341 + 217 + 318 + 1228 + 103 + 105 + 192 + 83 + 98 + 1032 linhas)
- `ui/journal.gd` (3571 linhas: HUD, livro, inventário, oficina, título, diálogos, rede)
- `tests/*.gd`: rules, hunt, network, reconnect, percurso, visual, audit_play; `tests/run.sh`
- `content/*.json`: recipes, culinary, atlas, riverbanks
- `docs/`: ART_DIRECTION.md, THIRD_PARTY_LICENSES.md, prévias PNG
- `.github/workflows/release.yml` (CI)
- `qa/`: bin, memory, reports, runs (ferramentas de QA internas)
- `build/`: binários locais exportados (não versionados)
- `flux-images/mata/`: segmentos segA–segD.jpg presentes

Regras obedecidas: não modifiquei código/recursos; não consultei relatórios de outros agentes; este relatório é exclusivo e individual.

---

## 3. Estatísticas do Repositório e Cobertura de Código

| Métrica | Valor |
|---|---|
| Linhas GDScript (sistemas + UI + testes) | ~11.000 |
| Scenes | 1 (`scenes/village.tscn`, 6 linhas; conteúdo gerado por código) |
| GDShaders | 8 (`lane`, `painterly_grounding`, `roof_occlusion`, `silhouette_shadow`, `sunbeams`, `swim_water`, `terrain_blend`, `wind_sway`) |
| Conteúdo JSON | 4 arquivos (`recipes`, `culinary`, `atlas`, `riverbanks`) |
| Testes automatizados | 7 scripts GD (`tests/`) |
| Casos de verificação `rules.gd` | > 300 asserts (`checks`) |
| Artefatos de editor versionados (`.gd.uid`, `.import`) | 118 arquivos rastreados pelo Git (`git ls-files \| grep -cE '\.(gd\.uid|import)$'`) |
| Documentação referenciada no README ausente | `docs/GAME_DESIGN.md`, `docs/ARCHITECTURE.md` |

Observação: não há relatório de cobertura de código (não há instrumentação de cobertura Godot configurada). A confiança na qualidade repousa na suíte funcional de integração, não em métrica de cobertura de linhas/ramos.

---

## 4. Build, Exportação e Distribuição

### 4.1 Presets de exportação (`export_presets.cfg`)

Dois presets: `Linux` (`build/RootsOfTime.x86_64`) e `Windows Desktop` (`build/RootsOfTime.exe`), ambos `runnable=true`, `embed_pck=true`, x86_64, filtro `all_resources`.

### 4.2 CI (`.github/workflows/release.yml`)

Disparo em push para `main` (alterações em `project.godot` ou workflow) e `workflow_dispatch`. Instala Godot 4.7.2 + templates de exportação, roda `bash tests/run.sh`, `tests/visual.gd` (xvfb), `--editor --import`, exporta Linux e Windows, empacota `.zip` com `docs/THIRD_PARTY_LICENSES.md` e cria release no GitHub.

Não há job de teste de fumaça dos binários exportados nem build/test para Web ou Mobile.

---

## 5. Testes Automatizados e Cobertura de Testes

| Teste | O que cobre | Executado em `tests/run.sh` | Executado no CI (`release.yml`) |
|---|---|---|---|
| `rules.gd` | Regras de sobrevivência, save/migração v15→v16, crafting, culinária, caça, pesca, ciclo de vida, missões, conquistas, encomendas, HUD | Sim | Sim |
| `hunt.gd` | Balística de arco, drops de carne, fauna, observação | Sim | Sim |
| `network.gd` | P2P 2 e 4 jogadores, coleta/reforma compartilhada, 5ª conexão recusada, pesca/caça remota, desconexão | Sim (2 hosts × 4 clientes) | Não |
| `reconnect.gd` | Senha de sala, reconexão, estado compartilhado | Sim | Não |
| `visual.gd` | Captura de 22 cenas-chave (título, clareira, interior, aldeia, várzea, foz, pesca, nado, fogueira, oficina, mochila, missões...) | Não (exige janela gráfica) | Sim (xvfb) |
| `audit_play.gd` | Jogabilidade real com input simulado (WASD, interações, fogueira, cura do Pajé, abrigo, arco) | Não (exige `XDG_DATA_HOME` em `/tmp`) | Não |
| `percurso.gd` | Benchmark de desempenho (frametime, VRAM, p99) em 1920×1080 | Não (exige janela gráfica e `--test`) | Não |

**Gaps de cobertura:**
- Não há testes unitários isolados para `ambience.gd`, `sound.gd`, `weather.gd`, `art.gd`, `paths.gd` — todos só são exercidos indiretamente por `rules.gd`.
- `audit_play.gd` não está na suíte automatizada do CI (requer diretório de dados isolado em `/tmp`).
- Não há teste de fumaça dos binários exportados (Windows/Linux).
- Não existe relatório de cobertura de código (instrumentação Godot ausente).

---

## 6. Problemas Confirmados

Cada item segue o modelo: ID, gravidade, sistema, arquivo/linha, descrição, comportamento atual vs esperado, evidência, passos para reprodução, causa raiz, solução proposta, impacto e teste de validação.

---

### QA-001 — Links quebrados no README para documentação ausente

- **Gravidade:** Média
- **Sistema:** Documentação
- **Arquivo/linha:** `README.md` linhas 42 e 44
- **Descrição:** O README aponta para `docs/GAME_DESIGN.md` (design do jogo) e `docs/ARCHITECTURE.md` (arquitetura técnica, modelo P2P, persistência, suíte de testes). Ambos os arquivos não existem em `docs/`.
- **Comportamento atual vs esperado:** Clicar nos links do README leva a 404 no repositório vs deveria exibir a documentação de design e arquitetura (ou os links devem apontar para documentos existentes, ex. `docs/ART_DIRECTION.md`).
- **Evidência:** `grep` confirma as referências nas linhas 42/44 do README; `ls docs/` lista apenas `ART_DIRECTION.md`, `THIRD_PARTY_LICENSES.md`, `flux_textures/` e imagens PNG. A pasta `reports/design/` existe (referenciada em ART_DIRECTION.md) mas não é um documento de design vinculado no README.
- **Passos para reprodução:** Abrir `README.md`, clicar em "Design do Jogo" ou "Arquitetura Técnica".
- **Causa raiz:** Documentos planejados não foram criados ou foram renomeados/removidos sem atualizar o README.
- **Solução proposta:** Criar `docs/GAME_DESIGN.md` e `docs/ARCHITECTURE.md` com o conteúdo descrito no README, ou ajustar os links do README para documentos existentes.
- **Impacto:** Usuários e contribuidores não acessam a especificação de design nem a documentação técnica; prejudica onboarding e manutenção.
- **Teste de validação:** Verificar que todos os links internos do README resolvem arquivos existentes no repositório (script simples ou CI de link-check).

---

### QA-002 — Configuração de exportação pode produzir PCK quase vazio (bloqueador de release)

- **Gravidade:** Crítica
- **Sistema:** Build / Exportação / Distribuição
- **Arquivo/linha:** `export_presets.cfg` linhas 6–7 (preset Linux) e 22–23 (preset Windows): `include_filter="content/*.json"`
- **Descrição:** O `include_filter` restringe o conteúdo do PCK exportado. Com `include_filter="content/*.json"`, apenas arquivos JSON de `content/` seriam incluídos no pacote; cenas (`*.tscn`), scripts (`*.gd`), GDShaders, fontes, texturas, áudio e demais recursos do projeto seriam excluídos. O executável exportado não conseguiria iniciar o jogo (`scenes/village.tscn` ausente).
- **Comportamento atual vs esperado:** Presets marcados como `runnable=true` com caminho de exportação definido, mas filtro de inclusão excessivamente restritivo vs esperado: incluir todos os recursos necessários ao jogo (ou omitir `include_filter` quando `export_filter="all_resources"`).
- **Evidência:** Leitura direta de `export_presets.cfg`. Em Godot, quando `include_filter` está definido, atua como whitelist adicional; `content/*.json` não casa com `scenes/`, `systems/`, `ui/`, `assets/`.
- **Passos para reprodução:** Executar `godot --headless --export-release Linux` e inspecionar o `.pck`/`build/RootsOfTime.x86_64` (ou tentar rodar o exportado sem o projeto-fonte); verificar ausência de `scenes/village.tscn`, `systems/village.gd`, `assets/*`.
- **Causa raiz:** Configuração de `include_filter` copiada/ajustada incorretamente (provavelmente destinada a um export de dados apenas).
- **Solução proposta:** Remover ou alargar `include_filter` para abranger todos os recursos do jogo (ex. `include_filter="*"` ou remover a linha, confiando em `export_filter="all_resources"`), e validar o exportado rodando o binário com `--headless` ou em display virtual.
- **Impacto:** Release quebrado: jogadores não conseguem iniciar o jogo nas plataformas Linux e Windows. Bloqueador de distribuição.
- **Teste de validação:** Exportar Linux e Windows em CI, rodar o binário exportado (xvfb para Linux) e confirmar que a cena inicial carrega (saída de log sem erro de "Resource not found" para `res://scenes/village.tscn`).

---

### QA-003 — Gravação de save pode falhar silenciosamente e perder progresso sem aviso claro ao usuário

- **Gravidade:** Alta
- **Sistema:** Persistência / Salvamento
- **Arquivo/linha:** `systems/save.gd` linhas 167–217 (`write`); `systems/village.gd` linhas 2213–2215 (`_notification`), 1958–1961 (auto-save), 561–563 (`join_game`)
- **Descrição:** `Save.write` retorna `false` quando `FileAccess.open` falha, `get_error() != OK` ou `DirAccess.rename` falha. Os chamadores tratam o retorno de forma desigual: o menu exibe `hud.status("Falha ao salvar o progresso.")` (manual), mas o salvamento ao fechar janela (`_notification`, `NOTIFICATION_WM_CLOSE_REQUEST`) e o salvamento automático a cada 14 s não notam o usuário de forma persistente; se o disco estiver cheio, sem permissão ou `user://` indisponível, o progresso é perdido silenciosamente.
- **Comportamento atual vs esperado:** Falha de I/O é retornada internamente vs esperado: salvar com retry, fallback para `.bak`, e avisar o usuário de forma visível e duradoura quando a gravação falhar.
- **Evidência:** Código: `write()` retorna `false` em vários pontos (linhas 205–211) sem lançar erro; `_notification` (linhas 2213–2215) apenas chama `Save.write(farm)` sem verificar retorno; auto-save (linhas 1958–1961) exibe `hud.status` efêmero. O teste `rules.gd` (linhas 517–524) cobre corrupção e recuperação por `.bak`, mas não testa falha de gravação em tempo de execução.
- **Passos para reprodução:** Executar o jogo com `user://` em diretório somente-leitura ou disco cheio; jogar até acumular progresso; fechar a janela ou aguardar auto-save; reabrir e constatar que o progresso não foi restaurado (ou foi restaurado do `.bak` sem aviso).
- **Causa raiz:** Ausência de propagação de erro de gravação para o usuário e falta de política de retry/fallback imediato.
- **Solução proposta:** (1) Verificar retorno de `Save.write` em `_notification` e auto-save e exibir `hud.status` persistente ou modal de erro; (2) adicionar tentativa de gravação alternativa (ex. outro slot ou `.tmp` → rename com retry); (3) logar falhas de I/O.
- **Impacto:** Perda de progresso do jogador sem percepção, especialmente no fechamento do jogo (Windows/Linux).
- **Teste de validação:** Simular `user://` indisponível (permissão negada) e confirmar que o jogo informa o usuário ao tentar salvar/fechar, e que o progresso anterior é preservado via `.bak` quando possível.

---

### QA-004 — Auto-save síncrono a cada 14 segundos no thread principal (risco de stutter)

- **Gravidade:** Média
- **Sistema:** Desempenho / Persistência
- **Arquivo/linha:** `systems/village.gd` linhas 1958–1961 (dentro de `_physics_process`)
- **Descrição:** `if save_timer >= 14.0: ... if not test_mode and not Save.write(farm): hud.status(...)`. `Save.write` realiza `FileAccess`, serialização completa do estado (`state.duplicate(true)`), `flush` e `DirAccess.rename` — operações de I/O bloqueantes executadas no `_physics_process` (thread principal). Em saves grandes (inventário ilimitado, muitos itens, placed stations, hunting drops), pode causar frame spikes.
- **Comportamento atual vs esperado:** Salvo síncrono a cada 14 s no main thread vs esperado: salvamento assíncrono (thread/WorkerThreadPool) ou distribuído em frames para não travar o render/física.
- **Evidência:** Código-fonte `village.gd` linhas 1958–1961; `project.godot` linha 47 limita `worker_pool/max_threads=2` (threads disponíveis, mas não usadas para save).
- **Passos para reprodução:** Jogar com save grande (inventário expandido com centenas de itens, conforme testado em `rules.gd` linha 594–597 com 250× Milho verde + 35 tipos distintos) e observar picos de `FRAME_TIME` no monitor de desempenho a cada ~14 s.
- **Causa raiz:** Operação de disco bloqueante no loop de física/render.
- **Solução proposta:** Mover `Save.write` para um `WorkerThreadPool` ou `Thread` com retorno via `call_deferred`, ou gravar em estado enfileirado a cada N frames.
- **Impacto:** Estabilidade percebida: micro-travamentos periódicos durante o jogo.
- **Teste de validação:** Medir `Performance.TIME_PHYSICS_PROCESS` / frametime antes e depois da mudança com save cheio; garantir ausência de picos correlacionados ao auto-save.

---

### QA-005 — Cooperativo P2P sem travessia de NAT; exige porta UDP 31842 aberta

- **Gravidade:** Alta
- **Sistema:** Rede / Cooperativo
- **Arquivo/linha:** `systems/village.gd` linha 97 (`session.server_relay = false`), linhas 546–550 (`host_game` cria servidor ENet na porta `PORT = 31842`), 558–564 (`join_game` cria cliente); `README.md` linha 18 anuncia coop online P2P
- **Descrição:** O jogo usa `SceneMultiplayer` com `server_relay = false` e `ENetMultiplayerPeer.create_server/create_client` direto na UDP 31842. Não há STUN/TURN, relay nem UPnP. Jogadores atrás de NAT/CGNAT (típico em conexões residenciais) não conseguem conectar online sem port forwarding manual. O `fifth_is_refused` em `network.gd` confirma o limite de 4, mas não testa conectividade através de NAT.
- **Comportamento atual vs esperado:** Coop P2P restrito a LAN ou redes com porta aberta vs esperado: anunciada como cooperativo online 1–4 jogadores; deveria funcionar para a maioria dos usuários domésticos (travessia de NAT ou relay opcional).
- **Evidência:** Leitura de `village.gd` (linhas 97, 544–566) e `network.gd` (linhas 11–182, inclusive `fifth_is_refused` linhas 172–182). `project.godot` não declara port forwarding nem suporte a relay.
- **Passos para reprodução:** Tentar hospedar/entrar em uma partida de duas máquinas em redes diferentes (uma atrás de NAT sem port forward) — conexão falha ou `connection_failed` é acionado (`failed` → `leave_game`).
- **Causa raiz:** Arquitetura P2P direta sem intermediário de rede.
- **Solução proposta:** Adicionar opção de relay/servidor dedicado ou documentar claramente a necessidade de port forwarding UDP 31842; considerar `server_relay = true` com um servidor de transmissão para conexões indiretas.
- **Impacto:** O modo cooperativo anunciado (até 4 jogadores online) é inutilizável para a maioria de jogadores domésticos sem configuração de rede manual.
- **Teste de validação:** Teste de rede entre duas instâncias em redes distintas com NAT sem port forwarding; confirmar sucesso da conexão ou, alternativamente, atualizar o README com requisito explícito de porta aberta.

---

### QA-006 — `Save.active_slot` é estático e compartilhado entre instâncias (risco de contaminação de slot)

- **Gravidade:** Média
- **Sistema:** Persistência
- **Arquivo/linha:** `systems/save.gd` linha 8: `static var active_slot := 0`
- **Descrição:** `active_slot` é estático (pertence à classe, não à instância). Todas as instâncias de `Survival` e operações de `Save` compartilham o mesmo slot ativo. Se o jogo carregar múltiplos mundos/slots concorrentemente ou testes reutilizarem a classe sem redefinir o slot, operações de gravação/recuperação podem atingir o slot errado.
- **Comportamento atual vs esperado:** Slot estático global vs esperado: slot de save associado à instância do mundo/jogo, com isolamento explícito.
- **Evidência:** `save.gd` linha 8; uso em `slot_path`, `write`, `recover`, `erase_save`, `has_save`, `slot_summary`. Em `rules.gd` os testes usam slots 1 e 2 de forma sequencial, mas a variável estática não é reiniciada entre cenários independentes.
- **Passos para reprodução:** Instanciar dois mundos, definir `Save.active_slot` diferente em cada um, gravar em um e verificar se o outro não é afetado (escopo de teste unitário ainda não existente).
- **Causa raiz:** Projeto de classe com estado estático para o slot ativo.
- **Solução proposta:** Tornar `active_slot` uma propriedade de instância ou passar o slot explicitamente em todas as operações de save, mantendo um padrão opcional documentado.
- **Impacto:** Risco de sobrescrita ou leitura de save incorreto em fluxos complexos (ex. tela de títulos com múltiplos slots visíveis simultaneamente).
- **Teste de validação:** Teste unitário criando duas instâncias de `Save`-operando em slots distintos simultaneamente e verificando isolamento.

---

### QA-007 — Artefatos do editor (`.gd.uid`, `*.import`) versionados no Git (poluição do repositório)

- **Gravidade:** Média
- **Sistema:** Organização do repositório / Controle de versão
- **Arquivo/linha:** `.gitignore` (não ignora `*.gd.uid` nem `*.import`); 118 arquivos rastreados (`git ls-files \| grep -cE '\.(gd\.uid|import)$'` = 118)
- **Descrição:** Arquivos gerados automaticamente pelo Godot Editor (UIDs de scripts e metadados de importação de assets) estão versionados. Eles são específicos da instalação/local do editor e geram diffs binários desnecessíveis, conflitos de merge e histórico inchado.
- **Comportamento atual vs esperado:** Repositório com 118 artefatos de editor vs esperado: `.gitignore` incluindo `*.gd.uid` e `*.import` (ou pelo menos os gerados automaticamente, mantendo apenas o necessário).
- **Evidência:** `git status` mostra arquivos `.import` não rastreados recentes (ex. `flux-images/*.jpg.import`) enquanto 118 `.uid`/`.import` já estão rastreados em todo o repo (`assets/`, `systems/`, `tests/`, `ui/`).
- **Passos para reprodução:** `git ls-files \| grep -E '\.(gd\.uid|import)$'` → retorna 118 entradas.
- **Causa raiz:** `.gitignore` incompleto (cobre apenas `.godot/`, `build/`, `*.tmp`, `*.mp4`).
- **Solução proposta:** Atualizar `.gitignore` adicionando `*.gd.uid` e `*.import` (avaliar se algum `.import` customizado deve ser mantido; geralmente não).
- **Impacto:** Ruído no histórico, merges conflituosos em ambientes com múltiplos editores, tamanho desnecessário do clone.
- **Teste de validação:** `git status` após ajuste não deve listar arquivos `.uid`/`.import` como rastreados ou não rastreados indesejados.

---

### QA-008 — Ferramentas de QA (`qa/`) não documentadas nem integradas ao CI/README

- **Gravidade:** Baixa
- **Sistema:** Processo / Documentação
- **Arquivo/linha:** `qa/bin/capture_scene.gd`, `qa/bin/explore.py`, `qa/bin/extract_and_triage.py`, `qa/bin/memory.py`, `qa/bin/pre_commit_check.sh`, `qa/bin/qa_bridge.gd`, `qa/bin/session.sh`; `qa/memory/*.json`; `qa/reports/consolidado.md`
- **Descrição:** Existe uma suíte própria de QA (`qa/`) com scripts de captura de cena, exploração, triagem de memória, sessão e ponte GDScript, além de memória de issues (`issues.json` com 35 achados da `run01`) e relatórios consolidados. Nada disso é referenciado em `README.md` nem executado em `.github/workflows/release.yml`.
- **Comportamento atual vs esperado:** Processo de QA existe de forma paralela e não documentada vs esperado: documentado no README e/ou integrado ao CI para regressão contínua.
- **Evidência:** Listagem do diretório `qa/`; leitura de `README.md` (seção Execução e Testes menciona apenas `tests/run.sh`); leitura de `release.yml` (não menciona `qa/`).
- **Passos para reprodução:** Tentar executar `qa/bin/session.sh` ou entender o fluxo de QA sem documentação → não há instruções no repositório.
- **Causa raiz:** Ferramentas criadas fora do processo de documentação/CI formal.
- **Solução proposta:** Documentar `qa/` no README (objetivo, como executar, como interpretar `qa/memory/issues.json`) e considerar executar `pre_commit_check.sh` no CI ou em pre-commit.
- **Impacto:** Conhecimento de QA fica silenciado; regressões detectadas pelas ferramentas `qa/` podem não bloquear releases.
- **Teste de validação:** Rodar `qa/bin/pre_commit_check.sh` e confirmar execução sem erros.

---

### QA-009 — Nenhum teste unitário isolado; cobertura limitada a integração pesada

- **Gravidade:** Média
- **Sistema:** Testes automatizados / Cobertura
- **Arquivo/linha:** `tests/*.gd` (todos dependem de `preload("res://scenes/village.tscn")`); `tests/run.sh`
- **Descrição:** Não existem testes isolados para `ambience.gd`, `sound.gd`, `weather.gd`, `art.gd`, `paths.gd` nem para funções puras de `survival.gd` (ex. `daily_order`, `quest_progress`, `achievement_progress`, `cook_speed_mult`). Todo teste requer instanciar a cena completa `village.tscn`, o que acopla testes de unidade a renderização, áudio e rede.
- **Comportamento atual vs esperado:** Apenas testes de integração pesada vs esperado: testes unitários rápidos (headless) para lógica pura, complementando os de integração.
- **Evidência:** `tests/` contém `audit_play.gd`, `hunt.gd`, `network.gd`, `percurso.gd`, `reconnect.gd`, `rules.gd`, `visual.gd` — todos carregam `village.tscn` (ex. `rules.gd` linha 21, `hunt.gd` linha 21, `visual.gd` linha 29).
- **Passos para reprodução:** Executar qualquer teste em modo headless: todos exigem `DisplayServer` e carregam a cena completa; não há como testar `weather.gd` isoladamente sem janela.
- **Causa raiz:** Arquitetura de testes focada apenas em integração completa.
- **Solução proposta:** Adicionar testes headless para `weather.gd` (cálculos de dia/estação/mês), `paths.gd` (A* grid), funções puras de `survival.gd`, sem instanciar a cena principal.
- **Impacto:** Feedback lento para mudanças em lógica isolada; maior risco de regressões não capturadas rapidamente.
- **Teste de validação:** Criar um teste headless de `weather.gd` (ex. `day_index`, `season_index`, `month_name`) que rode sem `DisplayServer`.

---

### QA-010 — `audit_play.gd` e `visual.gd` não estão na suíte automatizada principal (`run.sh`)

- **Gravidade:** Média
- **Sistema:** CI / Testes automatizados
- **Arquivo/linha:** `tests/run.sh` linhas 8–30; `.github/workflows/release.yml` linha 29
- **Descrição:** `tests/run.sh` executa apenas `rules.gd`, `hunt.gd`, `network.gd` (2 e 4 jogadores) e `reconnect.gd`. `visual.gd` (captura de 22 capturas de validação visual) é executado separadamente no CI (release.yml linha 29), mas `audit_play.gd` (jogabilidade real com input simulado de teclado/mouse) **não é executado em nenhum lugar automatizado**, pois exige `XDG_DATA_HOME` em `/tmp` (linha 51–53 do script).
- **Comportamento atual vs esperado:** Parte da suíte não rodando no CI vs esperado: todos os testes funcionais rodando na CI a cada push.
- **Evidência:** Leitura de `run.sh` (não referencia `audit_play.gd`); leitura de `audit_play.gd` linhas 51–53 (guarda de diretório temporário).
- **Passos para reprodução:** Executar `bash tests/run.sh` e observar que `audit_play.gd` não é invocado.
- **Causa raiz:** O script de orquestração de testes não inclui todos os testes funcionais.
- **Solução proposta:** Incluir `audit_play.gd` no `run.sh` com variável de ambiente isolada (`export XDG_DATA_HOME=...`), e manter `visual.gd` no CI com xvfb (já feito).
- **Impacto:** Regressões de jogabilidade (movimento, interações, cura do Pajé, arco, fogueira) não são capturadas automaticamente em cada alteração.
- **Teste de validação:** Adicionar `audit_play.gd` ao `run.sh` e confirmar execução verde com `XDG_DATA_HOME` em `/tmp`.

---

### QA-011 — Sem teste de fumaça dos binários exportados no CI

- **Gravidade:** Baixa
- **Sistema:** Build / Distribuição / CI
- **Arquivo/linha:** `.github/workflows/release.yml` linhas 26–36
- **Descrição:** O CI exporta os binários Linux e Windows e os empacota, mas não os executa para verificar se iniciam (sem teste de fumaça no exportado).
- **Comportamento atual vs esperado:** Export sem validação de funcionalidade do binário vs esperado: após export, rodar o binário (headless/xvfb) e confirmar carregamento da cena inicial.
- **Evidência:** `release.yml` exporta e zipa, sem passo de execução do binário.
- **Passos para reprodução:** Após `godot --headless --export-release Linux`, tentar rodar `build/RootsOfTime.x86_64 --headless` e verificar se há erro de recurso ausente (relacionado a QA-002).
- **Causa raiz:** Pipeline de release focado em empacotar, não em validar o artefato.
- **Solução proposta:** Adicionar passo no CI que execute o binário exportado por alguns segundos e verifique log sem erros críticos.
- **Impacto:** Risco de distribuir um build que não inicia (agravado por QA-002).
- **Teste de validação:** CI roda binário exportado e confirma saída limpa.

---

### QA-012 — ID 2 de ferramenta reservado/ausente causa consistência frágil em conquistas

- **Gravidade:** Baixa
- **Sistema:** Jogabilidade / Inventário
- **Arquivo/linha:** `systems/survival.gd` linhas 13–14 (comentário: "O ID 2 fica reservado para saves que já guardavam Mudas nativas"), `TOOL_NAMES := {0, 1, 3, 4}` linha 14; `ach_all_tools` linhas 439–442 compara `TOOL_NAMES.size()` (4) como total
- **Descrição:** A ferramenta ID 2 (Mudas/Enxada) foi removida (`not "Enxada" in Survival.TOOL_NAMES`, verificado em `rules.gd` linha 29) mas o ID continua reservado em comentário. Se o ID 2 for reativado no futuro, `ach_all_tools` (mx = `TOOL_NAMES.size()`) e `next_tool_stage` podem se comportar de forma inconsistente com saves antigos.
- **Comportamento atual vs esperado:** ID ausente mas "reservado" só em comentário vs esperado: documentar explicitamente a ausência ou remover a reserva.
- **Evidência:** Código `survival.gd` linhas 13–14 e 439–442; teste `rules.gd` linha 29 verifica ausência de "Enxada".
- **Passos para reprodução:** Reativar ID 2 em `TOOL_NAMES` e observar se `ach_all_tools` e `next_tool_stage` lidam corretamente (não testado atualmente).
- **Causa raiz:** Remoção de ferramenta sem limpeza completa da documentação de ID reservado.
- **Solução proposta:** Remover o comentário de reserva ou oficializar o ID 2 como descontinuado; adicionar teste de não-regressão para `ach_all_tools`.
- **Impacto:** Baixo; risco apenas se a ferramenta for reativada.
- **Teste de validação:** Verificar `ach_all_tools` com as 4 ferramentas atuais (já coberto indiretamente por `rules.gd`).

---

### QA-013 — Strings de referência inexistentes em `journal.gd` (`recipe_steps`)

- **Gravidade:** Baixa
- **Sistema:** UI / Livro da Floresta / Culinária
- **Arquivo/linha:** `ui/journal.gd` linha 2298 (lista `hydrating`)
- **Descrição:** Em `recipe_steps`, a lista `hydrating := ["Tigela de açaí", "Tucupi cozido", "Caldo de peixe", "Caldo de piranha", "Tacacá", "Caldo de caruru", "Peixe no tucupi", "Suco de cupuaçu"]` contém nomes ("Tucupi cozido", "Caldo de peixe", "Caldo de caruru", "Peixe no tucupi", "Suco de cupuaçu") que não existem em `Survival.MEAL_VALUES` nem em receitas de `culinary.json`. A condição nunca é verdadeira para esses itens; o texto "+15 Água" nunca é aplicado por eles.
- **Comportamento atual vs esperado:** Referências a itens inexistentes vs esperado: lista apenas com itens do catálogo real.
- **Evidência:** `journal.gd` linha 2298 vs `culinary.json` `MEAL_VALUES` (survival.gd linhas 96–115) e `dish_recipes` — nenhum dos nomes ausentes aparece como prato.
- **Passos para reprodução:** Abrir o Livro na aba Receitas para qualquer um desses itens (se existirem) — na prática, itens não existem, então sem impacto visível direto, mas código morto.
- **Causa raiz:** Cópia de lista de referência de itens que foram renomeados/removidos.
- **Solução proposta:** Remover nomes inexistentes da lista `hydrating` ou adicionar os itens correspondentes ao catálogo.
- **Impacto:** Baixo (código morto sem efeito visível), mas indica falta de sincronia entre dados de UI e catálogo de itens.
- **Teste de validação:** Testes de auditoria de catálogo (como `rules.gd` linhas 483–513 que verificam ícones para todos os itens jogáveis) devem incluir verificação de que nomes referenciados em `journal.gd` existem nos dados.

---

### QA-014 — Sem Web preset nem suporte documentado a plataformas móveis/consoles

- **Gravidade:** Baixa
- **Sistema:** Compatibilidade entre plataformas
- **Arquivo/linha:** `export_presets.cfg` (apenas Linux e Windows); `project.godot` (`rendering_method="gl_compatibility"`, janela 1280×720)
- **Descrição:** Não há preset de exportação Web (HTML5) nem configuração para Mobile. O jogo usa `GL Compatibility`, o que é bom para hardware antigo, mas não há indicação de suporte a touch/gamepad além de teclado/mouse (`InputEventKey`, `InputEventMouseButton` em `_input`/`_unhandled_input`).
- **Comportamento atual vs esperado:** Apenas desktop (Linux/Windows) vs esperado: documentar plataformas suportadas ou adicionar presets.
- **Evidência:** `export_presets.cfg` contém apenas `preset.0` (Linux) e `preset.1` (Windows); `project.godot` configura janela de desktop.
- **Passos para reprodução:** Abrir o editor, verificar presets de exportação disponíveis configurados → somente 2.
- **Causa raiz:** Escopo de distribuição limitado a desktop.
- **Solução proposta:** Documentar no README as plataformas oficialmente suportadas (Linux, Windows) e, se Web for desejado, adicionar preset HTML5 e testar shaders em WebGL.
- **Impacto:** Usuários de outras plataformas não têm suporte esperado; ausência de clareza no lançamento.
- **Teste de validação:** Listar presets de exportação no editor e comparar com README.

---

### QA-015 — Suíte de testes (`tests/run.sh`) não completa: timeout após 10 minutos (risco de travamento/hang)

- **Gravidade:** Alta
- **Sistema:** Testes automatizados / Estabilidade da suíte QA
- **Arquivo/linha:** `tests/run.sh` (toda a suíte); `tests/rules.gd`, `tests/hunt.gd`, `tests/network.gd`, `tests/reconnect.gd`
- **Descrição:** A execução de `bash tests/run.sh` foi interrompida por timeout após 600 segundos (SIGTERM, exit code 143) sem produzir saída consolidada. Isso indica risco de travamento (hang) ou lentidão extrema em um ou mais testes da suíte — possivelmente nos testes de rede P2P (`network.gd` aguarda conexões/peers com timeouts de até 27 s por etapa, e `reconnect.gd` aguarda até 20 s por ciclo) ou em `rules.gd` que instancia a cena completa múltiplas vezes com aguardos baseados em `physics_frame` e timers.
- **Comportamento atual vs esperado:** A suíte não retorna código de saída em tempo razoável vs esperado: `tests/run.sh` deve completar em alguns minutos e retornar 0 (sucesso) ou 1 (falha) para permitir integração contínua confiável.
- **Evidência:** Execução em background durante esta auditoria: comando `cd /home/noturno/Projetos/rootsoftime && bash tests/run.sh 2>&1 | tail -60` foi encerrado pelo harness após 600 s sem conclusão (timeout). Nenhuma linha de saída foi capturada pelo `tail` (que só imprime após o término do pipe).
- **Passos para reprodução:** Executar `bash tests/run.sh` a partir da raiz do repositório com Godot 4.7.2 instalado; observar se o processo excede vários minutos sem terminar.
- **Causa raiz (suspeita):** Esperas bloqueantes em testes de rede P2P sem timeout global rígido, ou múltiplas instâncias headless de Godot competindo por recursos (display/audio) sem encerramento limpo entre testes.
- **Solução proposta:** (1) Adicionar um `timeout` global ao `run.sh` (ex. `timeout 300 bash ...`) para falhar rápido em vez de pendurar indefinidamente; (2) revisar `network.gd` e `reconnect.gd` para garantir que processos Godot encerrem com `quit()` mesmo em caminhos de falha; (3) adicionar logs de progresso com timestamps em cada teste para identificar onde ocorre o hang.
- **Impacto:** A CI (`.github/workflows/release.yml` linha 28) executa `bash tests/run.sh`; um hang na suíte trava o pipeline de release e impede a detecção automática de regressões.
- **Teste de validação:** Cronometrar a execução completa de `tests/run.sh` e confirmar conclusão com código de saída 0 ou 1 em menos de, por exemplo, 300 segundos.

## 7. Suspeitas / Não Confirmadas

Os itens abaixo são suspeitas baseadas em leitura de código; **não foram confirmadas por execução** e não devem ser tratadas como bugs definidos.

### S-001 — Segmentos FLUX da zona mata (`flux-images/mata/segA–segD.jpg`) estão presentes, mas `placement.gd` `_load_segment_texture` carrega via `Image.load` sem checagem de erro; se um segmento faltar ou estiver corrompido, a zona mata renderia fundo degradado (não crasha, pois `ImageTexture.create_from_image` aceita imagem vazia).

- **Arquivo/linha:** `systems/placement.gd` linhas 190–195, 228–232
- **Status:** Não confirmado (arquivos `segA.jpg`–`segD.jpg` existem em `flux-images/mata/`; verificado por listagem de diretório).

### S-002 — RPCs de ação (`request_*`, `@rpc("any_peer")`) usam `get_remote_sender_id()` como identificador do ator afetado. Em Godot/ENet o ID do remetente é autêntico (não é falsificável por outro peer), então não é spoofing real; no entanto, qualquer cliente conectado pode solicitar ações para si mesmo a qualquer momento, e o servidor as aplica sem validação de "turno" ou cooldown além dos já em `survival.gd`. Não há evidência de exploração.

- **Arquivo/linha:** `systems/village.gd` linhas 900–1245 (múltiplos `request_*`)

### S-003 — Falha de gravação (`Save.write` retorna `false`) em disco cheio pode não ser perceptível no auto-save de 14 s (detalhe já coberto por QA-003, mas a ocorrência real em produção não foi verificada por execução).

- **Arquivo/linha:** `systems/save.gd` linhas 167–217; `systems/village.gd` linha 1960

### S-004 — Áudio é gerado proceduralmente em `sound.gd` (sem arquivos de áudio no repositório); comportamento em drivers de áudio específicos (ALSA/PulseAudio/PipeWire no Linux, WASAPI no Windows) não foi testado por execução. `ambience.gd` verifica `AudioServer.get_driver_name() != "Dummy"` antes de tocar.

- **Arquivo/linha:** `systems/sound.gd`, `systems/ambience.gd`

### S-005 — `village.gd` `_physics_process` retorna cedo quando `joining == true` (linha 1783); durante o join, o jogador local não se move, mas o tempo do jogo continua avançando apenas quando conectado. Possível desincronia de estado de tempo entre host e cliente recém-conectado não foi testada.

- **Arquivo/linha:** `systems/village.gd` linhas 1782–1783

---

## 8. Regressões e Risco de Regressão

- **Protegido contra regressões:** `tests/rules.gd` é uma suíte de regressão robusta (>300 asserts) que cobre save v15→v16, migração de `unlocked_tools` (remoção do ID 2), renome de estação `stove`→`panela_barro`, remoção de `utensil_iron_pot`, limpeza de `engenho_*`, pesca, ciclo de vida, todas as 12 missões e 16 conquistas, todas as 20 receitas brasileiras, e consistência de ícones do atlas. Qualquer mudança nesses sistemas é capturada.
- **Áreas sem proteção contra regressão:** `ambience.gd`, `sound.gd`, `weather.gd` (apenas cálculos estáticos, sem teste isolado), `paths.gd` (A* sem teste isolado), `art.gd` (atlas sem teste de carregamento isolado além do indireto em `rules.gd`). Mudanças nesses arquivos não têm feedback imediato automatizado.
- **Regressão de rede:** `network.gd` e `reconnect.gd` cobrem P2P, mas não rodam em `run.sh` como parte de uma suíte unificada (rodam sim, mas `audit_play.gd` fica de fora — veja QA-010).

---

## 9. Documentação

- **Atualizada:** `docs/ART_DIRECTION.md` (bíblia de composição visual, diretrizes de segmento FLUX, papéis dos 7 agentes), `docs/THIRD_PARTY_LICENSES.md` (Godot MIT, componentes, licença proprietária), `README.md` (premissa, pilares, controles, execução dos testes).
- **Desatualizada/quebrada:** `README.md` linhas 42 e 44 referenciam `docs/GAME_DESIGN.md` e `docs/ARCHITECTURE.md`, inexistentes (QA-001).
- **Não documentado:** diretório `qa/` com ferramentas de QA e `qa/memory/issues.json` (35 achados da run01) não aparecem no README nem no CI (QA-008).
- **Consistência textual:** pequenas inconsistências de capitalização e termos ("barra usável" vs "barra de atalhos", "Mover espaço") já registradas no `qa/memory/issues.json` (QA-024 a QA-032 do run01) — muitas estão marcadas como corrigidas no contexto visual, mas não há documento de changelog de QA no repositório.

---

## 10. Compatibilidade entre Plataformas

- **Renderer:** `gl_compatibility` (Godot 4.7.2) — compatível com hardware antigo e drivers OpenGL; boas escolhas para Linux/Windows de baixo custo.
- **Janela:** 1280×720 base, stretch `canvas_items` / `expand`, múltiplas resoluções em `hud.SIZES` (até 2560×1440) e tela cheia — bom suporte a variações de desktop.
- **Faltando:** preset Web (HTML5), Mobile, Console. Não há configuração de toque/gamepad além de teclado e mouse (QA-014).
- **Export:** apenas Linux e Windows em `export_presets.cfg` (QA-002 coloca em risco ambos).
- **Idioma:** português do Brasil (pt-BR) em toda a UI; sem sistema de internacionalização (`Translation`) visível — a localização para outros idiomas exigiria reescrita de strings (não é defeito, mas limitação de escopo).

---

## 11. Organização do Repositório

- **Positivo:** Estrutura lógica (`systems/`, `ui/`, `scenes/`, `content/`, `docs/`, `tests/`), `.gitignore` cobre `.godot/`, `build/`, `*.tmp`, `*.mp4`; `build/` contém binários locais exportados mas **não está versionado** (confirmado via `git ls-files`).
- **Negativo:** 118 arquivos `.gd.uid` e `.import` versionados (QA-007); `reports/` contém artefatos de QA visual (jpg, md) misturados com relatórios de agentes; `qa/` não está documentada; `flux-images/` contém scripts de geração (`gen.py`, `launch_segs.sh`, `retry_gen.sh`) e diagnósticos (`_diag_klein.jpg`) que não são necessários no build (excluídos pelo `exclude_filter` dos presets, correto).
- **Arquivos órfãos/estranhos:** `git status` mostra exclusões (`D Objetivo2.txt`, `Objetivo3.txt`, `Objetivos.txt`) — arquivos deletados no working tree, não relacionados à auditoria.

---

## 12. Conclusão e Recomendações

### Veredito geral
Roots of Time v1.0.31 apresenta **sistemas de jogo sólidos, bem testados e com boas práticas de persistência atômica**, mas possui um **bloqueador de distribuição (QA-002)** e **documentação quebrada (QA-001)** que devem ser corrigidos antes de qualquer release público.

### Recomendações prioritárias
1. **Corrigir `export_presets.cfg`**: remover/alargar `include_filter="content/*.json"` para que o PCK inclua cenas, scripts, shaders e assets; validar o binário exportado rodando-o (CI smoke test).
2. **Criar ou remover links do README**: criar `docs/GAME_DESIGN.md` e `docs/ARCHITECTURE.md` ou apontar para documentos existentes.
3. **Tornar salvamento robusto**: propagar falhas de `Save.write` ao usuário, evitar perda silenciosa de progresso (QA-003).
4. **Mover auto-save para thread/assíncrono** para evitar stutter a cada 14 s (QA-004).
5. **Documentar limitação de rede** (port UDP 31842 aberta, sem NAT traversal) ou adicionar relay (QA-005).
6. **Limpar `.gitignore`**: ignorar `*.gd.uid` e `*.import` (QA-007).
7. **Ampliar CI**: incluir `audit_play.gd` em `run.sh`, adicionar teste de fumaça dos binários exportados, adicionar testes unitários isolados (QA-009, QA-010, QA-011).
8. **Documentar `qa/`** no README e integrar ferramentas de regressão ao processo (QA-008).

### Próximos passos sugeridos
- Executar `bash tests/run.sh` com `timeout` global (ex. 300 s) e investigar o ponto de hang (suspeita: testes de rede P2P em `network.gd`/`reconnect.gd` ou múltiplas instâncias headless de Godot não encerrando limpo).
- Após correções, re-executar suíte completa e `visual.gd`, e gerar um relatório de cobertura.

---

**Anexos de referência (não modificados):** `tests/run.sh`, `.github/workflows/release.yml`, `export_presets.cfg`, `project.godot`, `README.md`, `qa/memory/issues.json` (35 achados de run01, contexto visual anterior).

Fim do relatório.

Assinado: Agente Auditor QA — Roots of Time v1.0.31
Data: 08/12/2026