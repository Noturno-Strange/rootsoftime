# Diário Evolutivo — Roots of Time

Registro técnico e de Game Design do ciclo contínuo: **estudar → analisar → planejar → implementar → testar → aprender → aperfeiçoar**.

---

## Pesquisa Aplicada e Referências de Mercado

1. **Ritmo Expedição–Santuário (*Valheim* & *Stardew Valley*):**
   - A exploração precisa de risco legível, mas o retorno ao abrigo restaurado deve recompensar emocional e mecanicamente (*Safe Harbor* / bônus de descanso sem punições destrutivas).
   - Alimentos cozidos não servem apenas para impedir morte por fome: tornam-se ferramentas táticas de preparação para biomas distantes (Várzea e Costa) por meio de benefícios temporários e sinergias com estações.
2. **Sobrevivência Acolhedora e Clareza no Perigo (*Don't Starve* & Boas Práticas Godot 4):**
   - Ataques instantâneos sem aviso geram frustração injusta em jogos 2D; o fluxo **Telegrafo (`windup`) → Bote → Esquiva/Recuperação** permite leitura visual (`!!` + pulso quente + recuo curto), áudio de alerta e reação física (correr ou segurar breu à noite).
   - *Trauma Camera Shake* com `FastNoiseLite` (`pow(trauma, 2.0)`) e *hit flash* dão peso tátil a impactos e construções mantendo opção de câmera estável (`steady`) para acessibilidade.

---

## Iteração Evolutiva #1 — Implementado

### 1. Combate Legível, Esquiva e Dano Tátil (`systems/wildlife.gd`, `systems/village.gd`)
- **Telegrafo antes do bote:** `Jararaca`, `Lacraia` e `Onça-pintada` agora entram em preparação (`windup` de `0.48s`–`0.55s`) antes de morder, com recuo corporal curto, pulso quente no sprite, badge `!!`, som de alerta e texto flutuante `"⚠ Cuidado!"`.
- **Esquiva real por posicionamento:** afastar-se além de `1.45× bite_reach` antes do fim do `windup` evita a mordida e exibe `"Esquivou!"`.
- **Resina de breu como tocha protetora noturna:** segurar `Resina de breu` fora de casa à noite acende um halo âmbar suave (`breu_torch_halo`) e faz a `Onça-pintada` hesitar a curta distância (`< 105 px`).
- **Hit Flash e Trauma Shake:** flechadas aplicam `hit_flash` (`0.18s`) no alvo e `add_trauma()` na câmera (`0.14` no acerto/construção, `0.35` em ferimento/desmaio), respeitando integralmente a opção **Câmera estável**.

### 2. Conforto do Abrigo (`Descansado`) (`systems/survival.gd`, `systems/save.gd`, `ui/journal.gd`)
- Dormir na rede com o abrigo reconstruído a partir do Estágio 1 (`shelter_stage >= 1`) concede o estado temporário **Descansado** (`90s + 30s × estágio`), multiplicando a recuperação de vigor em `1.25×` e concedendo `+1 XP` extra ao cozinhar, pescar e caçar.
- Exibido ao lado do benefício culinário ativo na pílula do HUD e persistido no save (`rested_until` em v16 + migração automática v15 → v16).

### 3. Paridade P2P Cooperativa (`systems/village.gd`)
- `receive_world()` agora compara `quests_completed` e `achievements` entre atualizações para que **clientes P2P** também recebam banners toast e áudio ao concluir missões ou conquistas compartilhadas com o anfitrião.

---

## Lições Aprendidas com Regressões e Testes

1. **Recompensas iniciais de missão vs. fluxo de mão limpa:** recompensas materiais logo em `q_book` poluíam o espaço rápido `[6]` antes de o jogador colher manualmente na clareira; manter `q_book` focado em `+4 Saberes` preservou o prólogo puro e evitou efeitos colaterais em testes e na Mochila.
2. **Itens legados na mão ao salvar (`Save.write`):** quando a mochila recebe recompensas de aldeia enquanto um item foi atribuído diretamente na mão sem passar por `add_item`, verificar `inventory_total(1, hand_item) == 0` além de `inventory_count(1) == 0` impede perda ao gravar.
3. **API de UI no Godot 4:** `TabContainer` expõe `get_tab_count()`, e variantes vindas de `Dictionary.get()` sempre exigem tipagem explícita (`int(...)`, `: Dictionary = ...`) para evitar falhas de inferência em GDScript estrito.
4. **Modais e Toasts no mesmo `CanvasLayer`:** toasts no topo devem ocultar-se automaticamente enquanto Livro, Bancada ou Mochila estão abertos para nunca vazar atrás das bordas dos painéis.
5. **Ordem de `@rpc` em GDScript:** inserir um método auxiliar diretamente entre a anotação `@rpc(...)` e `func feedback(...)` transfere o RPC para o método errado sem erro de compilação — sempre verificar os logs completos dos testes P2P (`network.gd`), mesmo com código de saída `0`.
6. **`edit_file` em chamadas repetidas:** blocos curtos e comuns (como `_update_env()`) precisam de contexto adjacente único para evitar substituições múltiplas acidentais no mesmo arquivo.

---

## Iteração Evolutiva #2 — Implementado

### 1. Mesa Comunitária da Cabana (`systems/survival.gd`, `systems/placement.gd`, `systems/save.gd`)
- **Servir e Compartilhar Refeições (`table_feast`):** segurar um prato preparado ao interagir (`[E]`) com a mesa interna (`table`) agora serve o prato sobre a mesa em **3 porções** visíveis fisicamente no tampo (`table_feast_sprite` + `×N` com indicador `★`), permitindo até 4 jogadores compartilharem o banquete com **+25% de duração** no efeito culinário ativo (`Vigor da Mata`, `Corpo Forte`, `Agilidade Ribeirinha`).
- **Compatibilidade v16:** estado `table_feast` integrado em `Save` (`V16_NEW_KEYS`).

### 2. Ecologia Sazonal Cheia vs. Vazante (`systems/survival.gd`, `systems/wildlife.gd`, `ui/journal.gd`)
- **Estação da Cheia:** ervas medicinais rebrotam `35%` mais rápido (`0.65×`), pesca no igarapé é `20%` mais ágil (`0.80×` no tempo de lançamento), e serpentes/lacraias ampliam sua atenção territorial (`1.12×`).
- **Estação da Vazante:** frutos e castanhas amadurecem `35%` mais rápido (`0.65×`) com **Safra da Vazante** (`+1` fruto extra a cada 3 colheitas do ciclo), enquanto peçonhentos ficam menos agressivos (`0.88×`).
- **Resumo Vivo no Livro:** a aba **Jornada** exibe dinamicamente `seasonal_ecology_note()`.

### 3. Sinal Tátil de Fisgada no Igarapé (`systems/placement.gd`, `systems/village.gd`)
- O trapiche agora exibe `"★ PUXE [E]!"` pulsando sobre a boia quando a fisgada está no ponto certo, disparando som de água e `add_trauma(0.08)` no momento exato da mordida (ou `0.12` ao capturar peixe Especial ★ / Pirarucu).

---

## Backlog Priorizado — Próximas Iterações

### Iteração #3
1. **Horários e Rotina Viva na Aldeia:** diálogos contextuais dia/noite e pequenas trocas temáticas por estação para Pajé Raoni, Anciã Yara, Caçador Cauã e Artesão Iuri.
2. **Integração dos Sprites Novos (Prompts 1–5 + direções frente/costas):** assim que a cota ou as pranchas enviadas estiverem disponíveis.
