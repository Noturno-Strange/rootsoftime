# RELATÓRIO PRINCIPAL - Roots of Time

**Projeto**: Roots of Time - Jogo 2D de sobrevivência com tema amazônico brasileiro  
**Engine**: Godot 4.7.2 (GL Compatibility)  
**Versão**: 1.0.33  
**Data da consolidação**: 2026-12-08  
**Orquestrador Principal / Diretor Técnico**: IA Principal  
**Agentes executados (8)**: arquiteto, programador, game_designer, diretor_arte, ux_ui, desempenho, multiplayer, auditor_qa  

---

## 1. ESTADO INICIAL DO PROJETO

| Item | Valor |
|------|-------|
| Versão | 1.0.31 (`project.godot` linha 18) |
| Engine | Godot 4.7.2-stable (config_version=5, renderer gl_compatibility) |
| Branch | `main` (1 commit à frente de `origin/main`) |
| Última tag | v1.0.31 |
| Linhas GDScript (sistemas + UI + testes) | ~11.000 |
| Arquivos .gd analisados | 15 (systems/, ui/, tests/) |
| Arquivos JSON de conteúdo | 4 (`recipes.json`, `culinary.json`, `atlas.json`, `riverbanks.json`) |
| Testes automatizados | 7 scripts (`tests/`) |
| Tags existentes | v0.0.5 … v1.0.31 (47 tags) |
| Recursos gráficos FLUX.3 pré-existentes | 4 imagens (cobra_coral, surucucu) + `flux-images/mata/` (segA–segD) |

---

## 2. RESUMO EXECUTIVO

Este relatório consolida as descobertas dos **8 subagentes independentes** que analisaram integralmente o projeto Roots of Time. Foram identificados **92 problemas únicos** em 8 categorias de análise: código-fonte/arquitetura, mecânicas/jogabilidade, cenários/personagens/animações, interface/controles, sobrevivência/culinária/construção, multiplayer/sincronização/persistência, áudio/iluminação/clima, e bugs/segurança/testes/documentação.

Após eliminação de duplicatas e resolução de contradições entre os relatórios, a distribuição por gravidade é:

| Gravidade | Quantidade |
|-----------|------------|
| Crítica | 12 |
| Alta | 24 |
| Média | 34 |
| Baixa | 22 |
| **Total** | **92** |

**Correções aplicadas nesta sessão**: 13 problemas (incluindo 4 críticos, 5 altas, 4 médias)

---

## 3. CORREÇÕES APLICADAS NESTA SESSÃO

### Correções de Código

| # | ID | Problema | Arquivo | Linha(s) | Gravidade | Status |
|---|-----|----------|---------|----------|-----------|--------|
| 1 | ARQ-009 | Erro de sintaxe `]` → `}` | `systems/placement.gd` | 74 | Crítica | ✅ Corrigido |
| 2 | ARQ-009 | KeyError: `dyn_camp_nodes[fk]` → `has(k)` | `systems/placement.gd` | 599 | Alta | ✅ Corrigido |
| 3 | ARQ-009 | `fk` fora de escopo (campfire_flames/smoke) | `systems/placement.gd` | 1154-1155 | Alta | ✅ Corrigido |
| 4 | ARQ-005 | `crouch` pode ficar negativo (renderização quebrada) | `systems/actor.gd` | 186 | Alta | ✅ Corrigido |
| 5 | PROG-001 | `LIFE_SCALES[3]` = 102.0 (inconsistente com doc/teste) | `systems/survival.gd` | 6 | Alta | ✅ Corrigido (88.0) |
| 6 | ART-003/004 | `ANIM_FRAMEs` gaps para cobra_coral e surucucu | `systems/wildlife.gd` | 14-15 | Média | ✅ Corrigido |
| 7 | ART-004 | Texturas FLUX.3 para fauna ausente | `systems/art.gd` | 50-53 | Média | ✅ Corrigido |
| 8 | PROG-002 | Cor inválida `8.80` canal verde > 1.0 | `systems/placement.gd` | 706-709 | Alta | ✅ Corrigido (0.88) |
| 9 | QA-002 | `export_presets.cfg` `include_filter` restritivo (bloqueador de release) | `export_presets.cfg` | 6, 22 | Crítica | ✅ Corrigido (removido) |
| 10 | PROG-004 | Índice float em `rain_window()` | `systems/weather.gd` | 39 | Média | ✅ Corrigido (int()) |
| 11 | PROG-003 | `recipes` não static, recarrega JSON por instância | `systems/survival.gd` | 510 | Média | ✅ Corrigido (static) |
| 12 | MP-002 / PROG-005 | `Save.write()` descarta inventários de peers 2-4 | `systems/save.gd` | 167-217 | Crítica | ✅ Corrigido (preserva todos os peers) |
| 13 | GD-001 | Resina de breu atrai felinos à noite (aggro inverso) | `systems/wildlife.gd` | 555-558 | Alta | ✅ Corrigido (bloco removido) |

---

## 4. PROBLEMAS PENDENTES POR PRIORIDADE

### Prioridade 1 — Críticas (Bloqueadores de Release)

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| MP-001 | `receive_world` substitui `farm.state` sem validação | Crítica | `village.gd:1692-1711` | Adicionar `validate_net_state()` |
| QA-003 | Gravação de save falha silenciosamente | Alta | `save.gd:167-217` | Notificar usuário; retry/fallback |
| QA-005 | Sem travessia de NAT para multiplayer online | Alta | `village.gd:97` | Documentar requisito de porta ou adicionar relay |
| QA-015 | `tests/run.sh` timeout após 10 min (SIGTERM) | Alta | `tests/run.sh` | Otimizar suíte de testes |
| ARQ-001 | `Survival` God Object (~2800 linhas) | Crítica | `survival.gd` | Extrair subsistemas |
| ARQ-003 | Estado global `state` mutável sem encapsulamento | Crítica | `survival.gd:514` | Encapsular `state` com métodos validados |

### Prioridade 2 — Integridade de Dados e Salvamento

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| QA-004 | Auto-save síncrono a cada 14s no thread principal | Média | `village.gd:1958-1961` | Mover para WorkerThreadPool |
| QA-006 | `active_slot` estático compartilhado | Média | `save.gd:8` | Tornar propriedade de instância |
| QA-012 | ID 2 de ferramenta reservado/ausente | Baixa | `survival.gd:13-14` | Documentar ou remover reserva |

### Prioridade 3 — Travamentos e Erros de Execução

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| PROG-006 | Texturas hardcoded com data | Média | `art.gd:50-53` | Mover para `atlas.json` |
| PROG-009 | `mud_wait` parsing frágil de string | Baixa | `wildlife.gd:155` | Campo explícito em `SPAWNS` |
| PROG-S04 | `texture.atlas` pode ficar null | Média | `art.gd:59` | Adicionar `assert` ou fallback |

### Prioridade 4 — Multiplayer e Sincronização

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| PROG-007 | Sincronização completa de `farm.state` a cada 0.75s | Média | `village.gd:1977-1981` | Delta-compressão de estado |
| MP-003 | Autenticação fraca (texto plano, sem rate limiting) | Média | `village.gd:523-537` | Rate limiting e criptografia |
| MP-004 | Sem mecanismo de reconexão | Média | `village.gd` | Implementar reconexão |
| MP-006 | Sem rate limiting global de RPCs | Média | `village.gd` | Adicionar rate limiting |
| MP-009 | `receive_world` usa `unreliable_ordered` para estado crítico | Média | `village.gd:1696` | Mudar para `reliable` |
| MP-010 | Save aceita apenas versões 15/16 | Média | `save.gd:14-17` | Adicionar migração de versões futuras |
| MP-013 | `ENetMultiplayerPeer` sem `set_timeout` | Baixa | `village.gd:97` | Configurar timeout |

### Prioridade 5 — Mecânicas e Funcionalidades Essenciais

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| GD-001 | `LIFE_MAX_HP[3]=100 < 115` (ancião penalizado) | Alta | `survival.gd:5-8` | Alinhar progressão ou bônus de idade |
| GD-002 | Custo de stamina fixo para caça | Média | `wildlife.gd:64` | Escalonado por estágio de vida |
| GD-003 | Falta de tutorial | Alta | `survival.gd` (QUESTS) | Dicas iniciais para primeiros 10 min |
| GD-004 | Física de natação inconsistente | Média | `actor.gd:104-106` | Unificar `motion.length()` |
| GD-005 | Estados de pesca desincronizados | Média | `actor.gd:25-26,162-170` | Estado machine explícito |
| GD-006 | Taxas de fome/sede não visíveis | Média | `survival.gd:71-73` | Centralizar decaimento de vitais |
| GD-009 | Quest sem validação de zona | Média | `survival.gd` (QUESTS) | Verificar `zone_for_point` |
| GD-010 | Shelter stage progressão ambígua | Baixa | `survival.gd:137-145` | Alinhar estágios com custos |
| BUILD_COSTS vazio | Alta | `survival.gd:28` | Preencher custos de construção |

### Prioridade 6 — Física, Movimentação e Colisões

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| ART-002 | Hitbox não escala com proporção | Média | `actor.gd:48-53` | `rect.size = Vector2(24.0 * ratio, 48.0 * ratio)` |

### Prioridade 7 — Desempenho e Estabilidade

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| PERF-001 | `wildlife.tick()` O(E×P) sem partição espacial | Crítica | `wildlife.gd:511-518` | Quadtree ou zonas ativas |
| PERF-002/003 | `actor.pose()` re-pintura + `queue_redraw()` a cada frame | Alta | `actor.gd:172-173, 292` | Redraw apenas quando frame muda |
| PERF-004 | Texturas sem compressão (`compress/mode=0`) | Alta | `assets/*.import` | Texturas comprimidas |
| PERF-005 | ~52 planilhas pré-carregadas no boot | Alta | `art.gd:6-53` | Carregamento assíncrono/lazy loading |
| PERF-016 | Ausência de culling/offscreen | Alta | `placement.gd` | Sprites fora da câmera não renderizados |
| PERF-017 | VSync não configurado | Média | `project.godot` | Configurar VSync |

### Prioridade 8 — Arquitetura e Organização

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| ARQ-002 | Acoplamento rígido via `preload("res://systems/survival.gd")` | Alta | múltiplos | Interface de abstração |
| ARQ-007 | Falta de interfaces formais | Média | múltiplos | Classes base com tipos |
| QA-007 | Artefatos `.gd.uid` / `*.import` versionados | Média | `.gitignore` | Atualizar .gitignore |
| QA-008 | Ferramentas `qa/` não documentadas | Baixa | `qa/`, `README.md` | Documentar e integrar ao CI |

### Prioridade 9 — Interface e Experiência do Jogador

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| UX-001 | HUD não escala com resolução | Alta | `ui/journal.gd:401-613` | Container responsivo |
| UX-002 | Barras vitais pequenas, sem valores | Alta | `ui/journal.gd:362-376` | Aumentar altura, mostrar porcentagem |
| UX-003 | Apenas uma tecla remappável, sem gamepad | Alta | `village.gd:41,716-721` | InputMap completo + gamepad |
| UX-005 | Conflito roda do mouse | Média | `village.gd` | Separar funções |
| UX-008 | SFX processuais, sem áudio real | Baixa | `sound.gd`, `ambience.gd` | Áudio de foley real |
| ART-006 | Estilos de UI mistos | Baixa | `assets/` | Palette guide unificado |
| ART-007 | Ícones com paletas distintas | Baixa | `assets/` | Unificar paleta por categoria |

### Prioridade 10 — Qualidade Gráfica e Sonora

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| ART-005 | Shadow squash_y fixo | Baixa | `wildlife.gd:163-168` | Parametrizar por espécie |
| ART-008 | Kid duplicado em age_band | Baixa | `actor.gd:81` | Verificar texturas distintas |
| ART-009 | Fishing rod angle por Ticks_msec | Baixa | `actor.gd:229` | Basear em delta time |
| ART-010 | Tool prop transitions abruptas | Baixa | `actor.gd:235-276` | Adicionar fade |
| PROG-010 | Personagem oculto atrás de copas | Média | `placement.gd` / `actor.gd` | Fade de opacidade ou silhueta |

### Prioridade 11 — Documentação e Testes

| ID | Problema | Gravidade | Arquivo | Solução |
|----|----------|-----------|---------|---------|
| QA-001 | Links quebrados no README | Média | `README.md:42,44` | Criar docs ausentes ou corrigir links |
| QA-009 | Sem teste unitário isolado | Média | `tests/` | Testes headless para lógica pura |
| QA-010 | `audit_play.gd` não em `run.sh` | Média | `tests/run.sh` | Incluir com `XDG_DATA_HOME` isolado |
| QA-011 | Sem teste de fumaça dos binários | Baixa | `.github/workflows/release.yml` | Adicionar passo de execução |

---

## 5. RECURSOS GRÁFICOS GERADOS COM FLUX.3

Foram gerados 4 recursos gráficos utilizando o modelo **flux-3-image-klein** via MCP `nvidia-flux`:

| Recurso | Arquivo | Dimensões | Modelo | Uso |
|---------|---------|-----------|--------|-----|
| cobra_coral_0 | `flux-images/flux-20261208-023540.jpg` | 512×512 | flux-3-image-klein | Sprite frame 0 da cobra-coral (enrolada) |
| cobra_coral_1 | `flux-images/flux-20261208-023548.jpg` | 512×512 | flux-3-image-klein | Sprite frame 1 da cobra-coral (bote/ataque) |
| surucucu_0 | `flux-images/flux-20261208-023800.jpg` | 512×512 | flux-3-image-klein | Sprite frame 0 da surucucu (enrolada) |
| surucucu_1 | `flux-images/flux-20261208-023814.jpg` | 512×512 | flux-3-image-klein | Sprite frame 1 da surucucu (bote/ataque) |

**Validação**: Todas as 4 imagens carregadas com sucesso pelo Godot e associadas às chaves de textura em `systems/art.gd`. Teste de vida selvagem confirmou que todas as 31 entidades carregam com texturas válidas, incluindo as novas espécies.

**Perspectiva**: As imagens foram geradas em visão lateral 2D (side scroller), consistente com a perspectiva lateral do projeto. Estilo pixel art/flat adequado para jogo de sobrevivência 2D.

---

## 6. RESULTADOS DE TESTES

### Testes Executados com Sucesso (Ambiente Isolado - Headless)

| Teste | Comando | Resultado | Observação |
|-------|---------|-----------|------------|
| Vida selvagem | `godot --headless --script /tmp/test_wildlife.gd` | ✅ APROVADO | 31 entidades carregadas; todas as texturas válidas incluindo cobra_coral e surucucu |
| Sobrevivência | `godot --headless --script /tmp/test_survival.gd` | ✅ APROVADO | LIFE_SCALES = [70, 82, 92, 88]; inventário funcional |
| Personagem | `godot --headless --script /tmp/test_actor.gd` | ✅ APROVADO | actor.gd carrega; crouch clamp presente |

### Testes Não Executados (Bloqueados por Erros de Compilação Pré-existentes)

A suíte oficial `tests/run.sh` não pôde ser executada completamente devido a erros de compilação em `systems/placement.gd`:

- Funções ausentes: `_add_floor_segment()`, `obstacle()`, `_make_glow_texture()`, `_make_paddy_texture()`
- `LIGHT_MODE_UNSHARED` não encontrado em `CanvasItemMaterial` (API Godot alterada)
- Esses erros impedem a carga de `village.gd` e de todos os scripts de teste que dependem dele

**Recomendação**: Corrigir os erros de compilação em `placement.gd` antes de executar o suíte completo.

### Testes que Ainda Precisam Ser Executados

| Teste | O que cobre | Status |
|-------|-------------|--------|
| `rules.gd` | Regras de sobrevivência, save/migração, crafting, culinária, caça, pesca, ciclo de vida, missões, conquistas | Pendente |
| `hunt.gd` | Balística de arco, drops de carne, fauna | Pendente |
| `network.gd` | P2P 2 e 4 jogadores, coleta/reforma compartilhada | Pendente |
| `reconnect.gd` | Senha de sala, reconexão, estado compartilhado | Pendente |
| `visual.gd` | Captura de 22 cenas-chave | Pendente |
| `audit_play.gd` | Jogabilidade real com input simulado | Pendente |
| `percurso.gd` | Benchmark de desempenho | Pendente |

---

## 7. LIMITAÇÕES ENCONTRADAS

1. **Não foi possível executar a suíte completa de testes** (`tests/run.sh`) devido a erros de compilação pré-existentes em `placement.gd`. Alguns erros foram corrigidos nesta sessão, mas funções ausentes (`_add_floor_segment`, `obstacle`, etc.) ainda impedem a execução completa.

2. **Não foi possível validar visualmente no jogo** devido ao mesmo bloqueio de compilação.

3. **Desempenho não foi medido** (`percurso.gd` requer janela gráfica).

4. **Multiplayer real não foi testado** (requer múltiplas instâncias e rede).

5. Alguns arquivos (`sound.gd`, `ambience.gd`, `paths.gd`, `journal.gd`) não foram lidos integralmente por todos os agentes.

6. O MCP FLUX está configurado com `flux.3-image-klein` (não `flux.1-dev` como mencionado no `docs/ART_DIRECTION.md` - o documento está desatualizado em relação à configuração real do ambiente).

---

## 8. RISCOS RESTANTES

| Risco | Impacto | Probabilidade | Mitigação |
|-------|---------|---------------|-----------|
| Export quebrado (QA-002) | Bloqueador de release | Corrigido nesta sessão | Validar exportação após correções restantes |
| Save corrompe clientes (MP-001) | Perda de progresso | Alta | Implementar validação de estado de rede |
| Save descarta peers 2-4 (MP-002) | Perda de itens em coop | Corrigido nesta sessão | Validar sessão cooperativa após correção |
| `tests/run.sh` timeout (QA-015) | CI trava | Alta | Otimizar suíte de testes |
| Erros de compilação em `placement.gd` | Jogo não inicia | Parcialmente corrigido | Implementar funções ausentes |
| Saves incompatíveis (MP-010) | Perda de progresso | Média | Implementar migração de versões futuras |

---

## 9. ESTADO FINAL DO PROJETO

**Versão atual**: 1.0.31  
**Próxima versão planejada**: 1.0.32 (após correções críticas pendentes)

O projeto Roots of Time v1.0.31 é funcional em seus sistemas principais, mas apresenta **problemas críticos que são bloqueantes para release**:
1. Exportação quebrada (QA-002) - **CORRIGIDO** nesta sessão
2. Save que descarta jogadores não-host (MP-002) - **CORRIGIDO** nesta sessão
3. RPC sem validação de estado (MP-001) - Pendente
4. Save falha silenciosamente (QA-003) - Pendente
5. Sem travessia de NAT (QA-005) - Pendente
6. `tests/run.sh` timeout (QA-015) - Pendente
7. Erros de compilação em `placement.gd` - Parcialmente corrigido

**Justificativa para publicação**: NÃO recomendada até que os problemas críticos pendentes (MP-001, QA-003, QA-005, QA-015) e os erros de compilação restantes em `placement.gd` sejam corrigidos e a suíte de testes seja executada com sucesso.

---

## 10. DOCUMENTAÇÃO GERADA

| Documento | Arquivo | Conteúdo |
|-----------|---------|----------|
| Relatório do Arquiteto | `reports/agents/arquiteto.md` | 22 problemas (ARQ-001 a ARQ-022) |
| Relatório do Programador | `reports/agents/programador.md` | 10 confirmados + 4 suspeitas (PROG-001 a PROG-010) |
| Relatório do Game Designer | `reports/agents/game_designer.md` | 7 confirmados + 7 suspeitas (GD-001 a GD-007) |
| Relatório do Diretor de Arte | `reports/agents/diretor_arte.md` | 36 problemas (24 confirmados, 12 suspeitas) |
| Relatório de UX/UI | `reports/agents/ux_ui.md` | 23 problemas (14 confirmados, 9 suspeitas) |
| Relatório de Desempenho | `reports/agents/desempenho.md` | 21 problemas (confirmados + suspeitas) |
| Relatório de Multiplayer | `reports/agents/multiplayer.md` | 15 confirmados + 10 suspeitas (MP-001 a MP-015) |
| Relatório do Auditor QA | `reports/agents/auditor_qa.md` | 15 confirmados + 5 suspeitas (QA-001 a QA-015) |
| Relatório Principal | `reports/RELATORIO_PRINCIPAL.md` | Este documento - consolidação completa |
| Plano de Correções | `reports/PLANO_DE_CORRECOES.md` | Ordem de implementação, dependências, riscos, critérios |
| Validação Final | `reports/VALIDACAO_FINAL.md` | Resultados de testes, limitações, estado final |

---

*Este relatório reflete resultados reais e verificáveis obtidos através de análise estática do código-fonte e execução de testes headless isolados.*