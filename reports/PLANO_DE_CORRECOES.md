# PLANO DE CORREÇÕES - Roots of Time

**Projeto**: Roots of Time  
**Versão atual**: 1.0.31  
**Data**: 2026-12-08  
**Orquestrador**: IA Principal  
**Fonte**: Consolidação dos 8 relatórios individuais dos agentes (arquiteto, programador, game_designer, diretor_arte, ux_ui, desempenho, multiplayer, auditor_qa)

---

## Sumário Executivo

Este plano define a ordem de implementação das correções identificadas pelos 8 agentes, respeitando prioridades, dependências técnicas, riscos de regressão e critérios de aceitação. As correções estão ordenadas conforme a prioridade estabelecida na seção 8 das diretrizes do projeto.

**Total de problemas identificados**: 92 únicos (12 críticos, 24 altas, 34 médias, 22 baixas)  
**Correções já aplicadas nesta sessão**: 10 (ver seção "Correções Aplicadas")  
**Correções pendentes**: 82

---

## Correções Já Aplicadas (Nesta Sessão)

| # | ID | Problema | Arquivo | Status |
|---|-----|----------|---------|--------|
| 1 | ARQ-009 | KeyError em `can_place_world_object` (`fk` não declarado) | `systems/placement.gd:599` | ✅ Aplicado |
| 2 | ARQ-009 | Erro de sintaxe `]` → `}` | `systems/placement.gd:74` | ✅ Aplicado |
| 3 | ARQ-009 | `fk` fora de escopo (linhas 1154-1155) | `systems/placement.gd` | ✅ Aplicado |
| 4 | ARQ-005 | `crouch` pode ficar negativo (renderização quebrada) | `systems/actor.gd:186` | ✅ Aplicado |
| 5 | PROG-001 | `LIFE_SCALES[3]` = 102.0 (inconsistente com doc/teste) | `systems/survival.gd:6` | ✅ Aplicado (88.0) |
| 6 | ART-003 / ART-004 | `ANIM_FRAMEs` gaps para cobra_coral e surucucu | `systems/wildlife.gd:14-15` | ✅ Aplicado |
| 7 | ART-004 | Texturas FLUX.3 para fauna ausente | `systems/art.gd:50-53` | ✅ Aplicado |
| 8 | PROG-002 | Cor inválida `8.80` canal verde > 1.0 | `systems/placement.gd:706-709` | ✅ Aplicado (0.88) |
| 9 | QA-002 | `export_presets.cfg` `include_filter` restritivo (bloqueador de release) | `export_presets.cfg` | ✅ Aplicado (removido) |
| 10 | PROG-004 | Índice float em `rain_window()` | `systems/weather.gd:39` | ✅ Aplicado (int()) |
| 11 | PROG-003 | `recipes` não static, recarrega JSON por instância | `systems/survival.gd:510` | ✅ Aplicado (static) |
| 12 | MP-002 / PROG-005 | `Save.write()` descarta inventários de peers 2-4 | `systems/save.gd:167-217` | ✅ Aplicado (preserva todos os peers) |
| 13 | GD-001 | Resina de breu atrai felinos à noite (aggro inverso) | `systems/wildlife.gd:555-558` | ✅ Aplicado (bloco removido) |

---

## Ordem de Implementação das Correções Pendentes

### FASE 1 — Críticas (Bloqueadores de Release)

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco de Regressão | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------------------|----------------------|
| 1 | MP-001 | `receive_world` substitui `farm.state` sem validação | Crítica | `systems/village.gd:1692-1711` | Nenhuma | Média | Estado do cliente não alterado quando recebe `receive_world` inválido |
| 2 | QA-003 | Gravação de save falha silenciosamente | Alta | `systems/save.gd:167-217` | Nenhuma | Baixa | Usuário notificado visivelmente quando save falha; .bak preservado |
| 3 | QA-005 | Sem travessia de NAT para multiplayer online | Alta | `systems/village.gd:97` | Nenhuma | Média | Conexão entre duas instâncias em redes NAT distintas funciona, ou README documenta requisito de porta |
| 4 | QA-015 | `tests/run.sh` timeout após 10 min (SIGTERM) | Alta | `tests/run.sh` | Nenhuma | Baixa | Suíte de testes completa executa em < 10 min sem hang |
| 5 | ARQ-001 | `Survival` God Object (~2800 linhas) | Crítica | `systems/survival.gd` | FASE 2 (refatoração) | Alta | Subsistemas separados com testes unitários isolados |
| 6 | ARQ-003 | Estado global `state` mutável sem encapsulamento | Crítica | `systems/survival.gd:514` | FASE 1, item 5 | Alta | Todas as mutações de `state` passam por métodos validados |

### FASE 2 — Integridade de Dados e Salvamento

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 7 | QA-004 | Auto-save síncrono a cada 14s no thread principal | Média | `systems/village.gd:1958-1961` | Nenhuma | Média | Sem picos de frame time correlacionados ao auto-save |
| 8 | QA-006 | `active_slot` estático compartilhado | Média | `systems/save.gd:8` | Nenhuma | Baixa | Slot de save isolado por instância |
| 9 | QA-012 | ID 2 de ferramenta reservado/ausente | Baixa | `systems/survival.gd:13-14` | Nenhuma | Baixa | ID 2 documentado ou removido; `ach_all_tools` funciona com 4 ferramentas |

### FASE 3 — Travamentos e Erros de Execução

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 10 | PROG-002 | Cor inválida `8.80` canal verde | Alta | `systems/placement.gd:706-709` | Nenhuma (já aplicado) | Baixa | Marcadores exibem cor suave `#56c8fa` |
| 11 | PROG-006 | Texturas hardcoded com data | Média | `systems/art.gd:50-53` | Nenhuma | Média | Texturas carregadas via atlas.json ou chave estável |
| 12 | PROG-009 | `mud_wait` parsing frágil de string | Baixa | `systems/wildlife.gd:155` | Nenhuma | Baixa | `mud_wait` derivado de campo explícito, não de string |

### FASE 4 — Multiplayer e Sincronização

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 13 | PROG-007 | Sincronização completa de `farm.state` a cada 0.75s | Média | `systems/village.gd:1977-1981` | FASE 1 (MP-001) | Média | Delta-compressão implementada; redução de largura de banda |
| 14 | MP-003 | Autenticação fraca (texto plano, sem rate limiting) | Média | `systems/village.gd:523-537` | Nenhuma | Média | Rate limiting implementado; PIN não exposto em texto simples |
| 15 | MP-004 | Sem mecanismo de reconexão | Média | `systems/village.gd` | Nenhuma | Média | Cliente pode reconectar e recuperar estado após desconexão |
| 16 | MP-006 | Sem rate limiting global de RPCs | Média | `systems/village.gd` | Nenhuma | Média | RPCs limitados por peer e por tempo |
| 17 | MP-009 | `receive_world` usa `unreliable_ordered` para estado crítico | Média | `systems/village.gd:1696` | FASE 1 (MP-001) | Baixa | Estado crítico enviado via `reliable` ou com verificação |
| 18 | MP-010 | Save aceita apenas versões 15/16 | Média | `systems/save.gd:14-17` | Nenhuma | Baixa | Migração para versões futuras implementada |
| 19 | MP-013 | `ENetMultiplayerPeer` sem `set_timeout` | Baixa | `systems/village.gd:97` | Nenhuma | Baixa | Timeout configurado para detecção de desconexão |

### FASE 5 — Mecânicas e Funcionalidades Essenciais

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 20 | GD-001 | `LIFE_MAX_HP[3]=100 < 115` (ancião penalizado) | Alta | `systems/survival.gd:5-8` | Nenhuma | Baixa | Ancião tem HP >= adulto ou bônus compensatório |
| 21 | GD-002 | Custo de stamina fixo para caça | Média | `systems/wildlife.gd:64` | Nenhuma | Baixa | Custo escalonado por estágio de vida |
| 22 | GD-003 | Falta de tutorial | Alta | `systems/survival.gd` (QUESTS) | Nenhuma | Baixa | Dicas iniciais para primeiros 10 min; jogador encontra livro e fogueira em < 5 min |
| 23 | GD-004 | Física de natação inconsistente | Média | `systems/actor.gd:104-106` | Nenhuma | Baixa | `motion.length()` consistente em todos os estados |
| 24 | GD-005 | Estados de pesca desincronizados | Média | `systems/actor.gd:25-26,162-170` | Nenhuma | Média | Estado machine explícito (Idle/Casting/Biting/Reeling) |
| 25 | GD-006 | Taxas de fome/sede não visíveis | Média | `systems/survival.gd:71-73` | Nenhuma | Baixa | Taxas de decaimento centralizadas e documentadas |
| 26 | GD-009 | Quest sem validação de zona | Média | `systems/survival.gd` (QUESTS) | Nenhuma | Baixa | Verificação de `zone_for_point` ao completar objetivo de zona |
| 27 | GD-010 | Shelter stage progressão ambígua | Baixa | `systems/survival.gd:137-145` | Nenhuma | Baixa | Estágios alinhados com custos |
| 28 | BUILD_COSTS vazio | Alta | `systems/survival.gd:28` | Nenhuma | Baixa | Construção consome materiais definidos |

### FASE 6 — Física, Movimentação e Colisões

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 29 | ART-002 | Hitbox não escala com proporção | Média | `systems/actor.gd:48-53` | Nenhuma | Baixa | Colisão proporcional ao tamanho visual do personagem |

### FASE 7 — Desempenho e Estabilidade

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 30 | PERF-001 | `wildlife.tick()` O(E×P) sem partição espacial | Crítica | `systems/wildlife.gd:511-518` | Nenhuma | Alta | Complexidade reduzida para O(E + P) ou O(E log P) |
| 31 | PERF-002/003 | `actor.pose()` re-pintura + `queue_redraw()` a cada frame | Alta | `systems/actor.gd:172-173, 292` | Nenhuma | Média | Redraw apenas quando frame muda |
| 32 | PERF-004 | Texturas sem compressão (`compress/mode=0`) | Alta | `assets/*.import` | Nenhuma | Média | Texturas comprimidas; redução de VRAM |
| 33 | PERF-005 | ~52 planilhas pré-carregadas no boot | Alta | `systems/art.gd:6-53` | Nenhuma | Média | Carregamento assíncrono ou lazy loading |
| 34 | PERF-006 | Salvamento síncrono na main thread | Alta | `systems/village.gd:1958-1961` | FASE 2 (QA-004) | Média | Salvamento assíncrono (WorkerThreadPool) |
| 35 | PERF-007 | Sincronização envia `farm.state` completo | Alta | `systems/village.gd:1977-1981` | FASE 4 (PROG-007) | Média | Delta-compressão de estado |
| 36 | PERF-010/011 | `state.storage` ilimitado, inventário expansível | Média | `save.gd`, `survival.gd` | Nenhuma | Média | Limite definido ou limpeza periódica |
| 37 | PERF-016 | Ausência de culling/offscreen | Alta | `systems/placement.gd` | Nenhuma | Média | Sprites fora da câmera não renderizados |
| 38 | PERF-017 | VSync não configurado | Média | `project.godot` | Nenhuma | Baixa | VSync configurado para limitar quadros |
| 39 | PERF-018 | `worker_pool/max_threads=2` com lógica single-thread | Média | `project.godot:45-47` | Nenhuma | Baixa | Paralelismo aproveitado onde aplicável |

### FASE 8 — Arquitetura e Organização

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 40 | ARQ-002 | Acoplamento rígido via `preload("res://systems/survival.gd")` | Alta | múltiplos | FASE 1 (item 5) | Alta | Interface de abstração injetada |
| 41 | ARQ-007 | Falta de interfaces formais | Média | múltiplos | FASE 8 (item 40) | Média | Classes base com tipos consistentes |
| 42 | QA-007 | Artefatos `.gd.uid` / `*.import` versionados | Média | `.gitignore` | Nenhuma | Baixa | `.gitignore` atualizado; sem `.uid`/`.import` rastreados |
| 43 | QA-008 | Ferramentas `qa/` não documentadas | Baixa | `qa/`, `README.md` | Nenhuma | Baixa | `qa/` documentado no README; integrado ao CI |

### FASE 9 — Interface e Experiência do Jogador

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 44 | UX-001 | HUD não escala com resolução | Alta | `ui/journal.gd:401-613` | Nenhuma | Média | HUD responsivo em 960×540, 1280×720, 2560×1440 |
| 45 | UX-002 | Barras vitais pequenas, sem valores | Alta | `ui/journal.gd:362-376` | Nenhuma | Baixa | Barras ≥24px com porcentagem; cor de alerta <25% |
| 46 | UX-003 | Apenas uma tecla remappável, sem gamepad | Alta | `systems/village.gd:41,716-721` | Nenhuma | Média | InputMap completo; suporte a gamepad |
| 47 | UX-005 | Conflito roda do mouse | Média | `systems/village.gd` | Nenhuma | Baixa | Funções separadas (ciclar ferramentas vs virar objeto) |
| 48 | UX-008 | SFX processuais, sem áudio real | Baixa | `systems/sound.gd`, `ambience.gd` | Nenhuma | Baixa | Áudio de foley real para ações principais |
| 49 | ART-006 | Estilos de UI mistos | Baixa | `assets/` | Nenhuma | Baixa | Palette guide unificado |
| 50 | ART-007 | Ícones com paletas distintas | Baixa | `assets/` | Nenhuma | Baixa | Paleta consistente por categoria |

### FASE 10 — Qualidade Gráfica e Sonora

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 51 | ART-005 | Shadow squash_y fixo | Baixa | `systems/wildlife.gd:163-168` | Nenhuma | Baixa | Parâmetros de sombra por espécie |
| 52 | ART-008 | Kid duplicado em age_band | Baixa | `systems/actor.gd:81` | Nenhuma | Baixa | Jovem tem texturas distintas ou duplicação documentada |
| 53 | ART-009 | Fishing rod angle por Ticks_msec | Baixa | `systems/actor.gd:229` | Nenhuma | Baixa | Animação baseada em delta time |
| 54 | ART-010 | Tool prop transitions abruptas | Baixa | `systems/actor.gd:235-276` | Nenhuma | Baixa | Fade ou transição suave |
| 55 | PROG-010 | Personagem oculto atrás de copas | Média | `placement.gd` / `actor.gd` | Nenhuma | Média | Fade de opacidade ou silhueta de contorno |

### FASE 11 — Documentação e Testes

| Ordem | ID | Problema | Gravidade | Arquivo | Dependências | Risco | Critério de Aceitação |
|-------|-----|----------|-----------|---------|--------------|-------|----------------------|
| 56 | QA-001 | Links quebrados no README | Média | `README.md:42,44` | Nenhuma | Baixa | Todos os links internos resolvem arquivos existentes |
| 57 | QA-009 | Sem teste unitário isolado | Média | `tests/` | Nenhuma | Baixa | Testes headless para `weather.gd`, `paths.gd`, funções puras |
| 58 | QA-010 | `audit_play.gd` não em `run.sh` | Média | `tests/run.sh` | FASE 1 (QA-015) | Baixa | `audit_play.gd` incluído em `run.sh` com `XDG_DATA_HOME` isolado |
| 59 | QA-011 | Sem teste de fumaça dos binários | Baixa | `.github/workflows/release.yml` | FASE 1 (QA-002) | Baixa | CI executa binário exportado e confirma saída limpa |

---

## Riscos de Regressão por Fase

| Fase | Risco Principal | Mitigação |
|------|-----------------|-----------|
| FASE 1 | Refatoração de `Survival` pode quebrar múltiplos sistemas dependentes | Testes unitários isolados antes e depois; manter API pública compatível |
| FASE 2 | Mudança no formato de save pode invalidar saves existentes | Manter compatibilidade v15/v16; testar migração de saves antigos |
| FASE 3 | Mudanças visuais sutis (cores) podem afetar identidade artística | Validar contra `docs/ART_DIRECTION.md` |
| FASE 4 | Mudanças na sincronização podem causar desync entre clientes | Testar sessão cooperativa 4 jogadores por 30+ min |
| FASE 5 | Mudanças de balanceamento podem afetar curva de dificuldade | Testar com dados de progressão existentes |
| FASE 6 | Mudança de hitbox pode afetar colisões existentes | Testar colisão em múltiplos estágios de vida |
| FASE 7 | Otimizações podem introduzir bugs sutis de renderização | Medir FPS antes e depois; validar renderização |
| FASE 8 | Refatoração de acoplamento pode quebrar imports | Verificar todos os `preload` após mudanças |
| FASE 9 | Mudanças de UI podem afetar layouts existentes | Testar em múltiplas resoluções |
| FASE 10 | Mudanças visuais podem afetar consistência artística | Validar contra paleta e estilo estabelecidos |
| FASE 11 | Novos testes podem falhar por ambiente | Executar em headless com Xvfb |

---

## Cronograma Estimado

| Fase | Estimativa | Critério de Saída |
|------|------------|-------------------|
| FASE 1 | 3-5 dias | Críticas corrigidas; `tests/run.sh` verde |
| FASE 2 | 1-2 dias | Salvamento robusto; saves preservam todos os peers |
| FASE 3 | 1-2 dias | Sem erros de execução; cores corrigidas |
| FASE 4 | 3-5 dias | Multiplayer consistente; sincronização otimizada |
| FASE 5 | 3-5 dias | Mecânicas balanceadas; tutorial funcional |
| FASE 6 | 1-2 dias | Colisão proporcional; sem regressão de colisão |
| FASE 7 | 5-7 dias | FPS estável; sem picos de frame time |
| FASE 8 | 2-3 dias | Arquitetura limpa; sem acoplamento rígido |
| FASE 9 | 3-5 dias | UI responsiva; controles acessíveis |
| FASE 10 | 2-3 dias | Consistência visual; som de qualidade |
| FASE 11 | 2-3 dias | Documentação completa; testes automatizados |

**Total estimado**: 25-40 dias de desenvolvimento

---

## Critérios de Aceitação Gerais

- [ ] `tests/run.sh` executa com sucesso (exit code 0) em < 10 min
- [ ] Nenhum erro de compilação em nenhum script .gd
- [ ] Nenhum crash durante sessão de jogo de 30+ min
- [ ] Multiplayer 4 jogadores consistente por 30+ min
- [ ] Saves carregam corretamente após migração v15→v16
- [ ] Exportação Linux e Windows produz binário funcional
- [ ] Identidade artística 2D lateral preservada
- [ ] Nenhuma regressão em funcionalidades existentes

---

*Este plano será atualizado à medida que as correções forem implementadas e validadas.*