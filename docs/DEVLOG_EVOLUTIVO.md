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

---

## Iteração Evolutiva #3 — Implementado

### 1. Encomendas Diárias e Respeito da Aldeia (`systems/survival.gd`, `systems/save.gd`, `ui/journal.gd`)
- **Rotação de 8 dias (`DAILY_ORDERS`):** cada dia traz um pedido específico entre Anciã Yara, Artesão Iuri, Caçador Cauã e Pajé Raoni (como *Banana assada*, *Argila*, *Tambaqui*, *Jambu*, *Pamonha*, *Farinha d'água*, *Carne assada* e *Capim-santo*).
- **Nível de Respeito da Aldeia (`village_trust_level` 0–5):** entregas, curas e trocas aumentam o vínculo com a aldeia. A partir do **Nível 3** (ou automaticamente ao atingir a fase **Ancião**), trocas com Artesão Iuri e a primeira recompensa das encomendas rendem **+1 item extra**.
- **Diálogos contextuais e visor no Livro:** falas dos moradores adaptam saudação para dia, noite, chuva da Cheia e fase Ancião (`_npc_context_prefix()`), e a aba **Missões** mostra `village_order_label` com o nível de respeito e a encomenda ativa.

### 2. Vida Sutil na Aldeia (`systems/placement.gd`)
- Os 4 moradores (`residents`) agora exibem respiração sutil em ritmo individual (`±1.2%` em `scale.y`) e tom aquecido à noite junto à fogueira comunitária.

---

---

## Iteração Evolutiva #4 — Implementado

### 1. Eventos Diários da Floresta (`systems/survival.gd`, `systems/village.gd`, `ui/journal.gd`)
- **Rotação de 5 fenômenos amazônicos (`DAILY_EVENTS`):**
  - *Cardume no Igarapé* (`fish_school`, Dia 1%5): pesca `25%` mais ágil e maior chance de peixes nobres.
  - *Florada das Ervas* (`herbs_bounty`, Dia 2%5): `+1` folha extra em coletas medicinais.
  - *Queda de Frutos* (`grove_bounty`, Dia 3%5): `+1` fruto extra nas árvores/castanheiras.
  - *Brisa Serena* (`serene_breeze`, Dia 4%5): `-20%` no consumo de vigor em ações.
  - *Brasa Duradoura* (`steady_embers`, Dia 5%5): fogueiras gastam lenha `35%` mais devagar (`0.65×`).
- **Transparência de Progressão (`next_life_milestone_note()`):** a aba **Jornada** exibe exatamente o que falta para evoluir (*Jovem*, *Adulto*, *Ancião*), o evento diário ativo e a dica do almanaque no topo.

### 2. Atmosfera: Hora Dourada & Vaga-lumes Noturnos (`systems/village.gd`, `systems/wildlife.gd`)
- **Amanhecer e Crepúsculo (`twilight_w`):** `tint.color` agora mistura um tom âmbar quente (`#f0c48e`) ao nascer e pôr do sol amazônicos.
- **Vaga-lumes Bioluminescentes (`tick_ambient`):** os sistemas de partículas ambientais nas 3 zonas passam de pólen dourado diurno para vaga-lumes verde-dourados maiores à noite (quando não está chovendo).

---

## Iteração Evolutiva #5 — Implementado (1.0.17)

### 1. Correções de Jogabilidade & Mochila (`ui/journal.gd`, `systems/village.gd`, `systems/placement.gd`)
- **Utensílios de trabalho na Mochila:** adicionada a grade **`Utensílios de trabalho (X/8)`** na folha esquerda da `Mochila da Floresta`, com destaque visual para utensílios fabricados e inspeção detalhada na folha direita.
- **Beber água sem Cabaça construída:** `feedback()` agora verifica `farm.has_tool(1)` antes de usar `act_kind = "pour"`, evitando exibir `water_gourd` quando o jogador ainda bebe com as mãos (`"pick"`).
- **Varal de peixes em terra firme e área nadável no igarapé:** reposicionado `fish_drying_rack` de `(2118, 1150)` para `(2018, 1105)` longe da margem azul, criado `PIER_DECK_RECT` + `in_water(pos)` e removidos os colisores invisíveis internos do igarapé mantendo construções bloqueadas na água.

### 2. Nado na Água com Shader & Ondulação (`systems/swim_water.gdshader`, `systems/actor.gd`, `systems/village.gd`)
- **Submersão e braçadas:** `swim_water.gdshader` submerge a metade inferior do personagem com linha d'água animada e espuma turquesa, oculta a sombra no chão, ativa anel de ondulação (`swim_ripple`), inclinação/flutuação, velocidade `0.66×` e som `"water"` sincronizados no anfitrião e clientes P2P.

### 3. Novas Folhas de Arte Pintadas à Mão (41 Sprites Integrados)
- **Ervas amazônicas & Açaí (`assets/amazon_herbs_icons.png`):** `copaiba_icon`, `pariri_icon`, `andiroba_icon`, `jambu_icon`, `capim_santo_icon` e `acai_bowl`.
- **Flora Costeira & Sal Marinho (`assets/costa_props.png`):** `dende_palm` (com brisa no shader de vento), `sea_salt_rock` e `shrimp_trap` na Foz dos Coqueirais.
- **Horta & Temperos (`assets/garden_spices_icons.png`):** `tomato_icon`, `couve_icon`, `garlic_icon`, `onion_icon`, `cilantro_icon` e `spices_icon`.
- **8 Utensílios da Oficina (`assets/utensils_icons.png`):** todos os 8 ícones próprios para `utensils` em `content/culinary.json`.
- **6 Ingredientes Brasileiros I (`assets/brazilian_ingredients_icons.png`):** `coconut_icon`, `dende_icon`, `shrimp_icon`, `vine_icon`, `corn_husk_icon` e `pimenta_cheiro_icon`.
- **12 Estações no Cenário (`assets/stations_artisan_props.png` e `assets/stations_thermal_props.png`):** `moenda_cana_prop`, `moinho_pedra_prop`, `pilao_madeira_prop`, `tipiti_prop`, `batedor_manteiga_prop`, `prensa_queijo_prop`, `forno_farinha_prop`, `defumador_prop`, `tacho_cobre_prop`, `panela_barro_prop`, `esteira_secagem_prop` e `ralador_manual_prop`.

---

## Iteração Evolutiva #6 (Manutenção `1.0.18`) — Implementado
- **Livro da Floresta (`systems/village.gd`, `systems/survival.gd`):** interagir novamente com `forest_book` após a descoberta inicial agora salva silenciosamente e abre diretamente o painel do Livro sem repetir `"Novo saber registrado!"`, partículas nem retorno de `perform()`.
- **Transparência de Sprites (`assets/*.png`):** removidos todos os vãos brancos internos fechados em 8 folhas (`costa_props`, `stations_artisan_props`, `stations_thermal_props`, `utensils_icons`, `brazilian_ingredients_icons`, `garden_spices_icons`, `amazon_flora_stations/sugarcane_real`, `home_furniture/home_table`), preservando brancos legítimos (`sea_salt_rock`, `coconut_icon`, `garlic_icon`, `salt_rock`).

---

## Backlog Priorizado — Próximas Iterações

### Iteração #6
1. **Formatação de texto do Compêndio na Mochila:** formatar arrays `[subtítulo, descrição]` de `Survival.COMPENDIUM` em `ui/journal.gd` para remover colchetes brutos na descrição de itens.
2. **Direções frente/costas e sprites dedicados de nado:** quando houver geração adicional de folhas de personagem.

## Versão 1.0.19

- A várzea e a foz receberam novos terrenos e vegetação. Três javalis usam um barreiro junto à pastagem da Zona 2 e fornecem carne suína para as receitas.
- O jogador escolhe a posição e a orientação dos equipamentos. As 16 estações culinárias usam proporções revistas com base no personagem adulto.
- Os quatro sobreviventes receberam sprites de ancião. Corrida, nado e tarefas ganharam ajustes de movimento.
- A tela inicial reúne acesso à jornada, escolha de registro e opções. A seleção de personagem e os botões do livro e da mochila receberam ajustes de navegação por teclado.

## Versão 1.0.20

- **Calendário com mês e dia (1 a 30):** meses (`Jan` a `Dez`) e estações de 30 dias em `systems/weather.gd`, exibidos no HUD superior (`Cheia · Jan · Dia 01`), nos cartões de jornada (`systems/save.gd`, `ui/journal.gd`) e na aba Jornada do Livro.
- **Envelhecimento corrigido:** marcos de idade alinhados em `lived_days` (`1`, `2`, `3` de abrigo) com fallback de amadurecimento natural pelos dias vividos (`Dia 6` Jovem, `Dia 14` Adulto, `Dia 24` Ancião), *toast* de transição de fase e correção do aviso ao acordar na rede (`systems/survival.gd`).

## Versão 1.0.21

- **Remoção do cesto e correção da vaca:** removido completamente o cesto (`basket` / `cesto`) de adereços, cenário, atlas e menus (`content/atlas.json`, `systems/actor.gd`, `systems/placement.gd`, `ui/journal.gd`); clicar na vaca sem balde não gera mais animação/partículas repetidas (`systems/survival.gd`).
- **Criação via `[B]`, forno e fogueira livres no mapa:** removidos a bancada fixa e o forno pré-posicionado perto da casa; o menu **Criação & Construções `[B]`** inclui a **Fogueira de Acampamento** e estações para livre posicionamento (`systems/placement.gd`, `content/recipes.json`, `ui/journal.gd`), com botão de preparo renomeado para `"Colocar Ingredientes"`.
- **Fogueira apagada, `[E]` sem consumo automático e Barra Usável (`[6–9]`):** fogueiras nascem apagadas e são acendidas ao interagir (`[E]`); coletar ou pressionar `[E]` não consome itens automaticamente, usando arrastar-e-soltar da mochila para os 4 slots da Barra de Itens Usáveis (`systems/survival.gd`, `systems/village.gd`, `systems/save.gd`, `ui/journal.gd`).
- **Jazidas de pedra e rotação interativa:** adicionadas jazidas coletáveis de `Pedra` (e `Cipó`) nas zonas do mapa e orientação interativa (`[R]`/`[Q]`, scroll ou clique-e-arraste) antes de fixar fogueiras e estações (`systems/placement.gd`, `systems/village.gd`).

## Versão 1.0.22

- **Dendezeiro limpo (`assets/costa_props.png`, `content/atlas.json`):** removidos os vãos brancos internos e halos nas bordas das folhas de `dende_palm` e eliminadas entradas duplicadas obsoletas no atlas.
- **Cadeias culinárias e ícones completos (`content/culinary.json`):** integrados todos os ícones em `item_icons` (`Mel`, `Tacacá`, `Beiju de folha`, `Tucupi fervido`, `Infusão calmante`, `Creme de cupuaçu`, `Elixir de guaraná`, `Pirarucu na brasa`, `Farinha d'água`, `Adubo`, `Ervas de cura`) e as receitas amazônicas executáveis nas estações (`preparar_tucupi`, `preparar_ervas_cura`, `compostar_adubo`, `tigela_acai`, `beiju_de_folha`, `tacaca`, `caldeirada_tambaqui`, `creme_cupuacu`, `elixir_guarana`, `balsamo_copaiba`, `infusao_calmante`, `antidoto_floresta`).
- **Materiais, encomendas e missões corrigidos (`systems/survival.gd`, `systems/placement.gd`):** adicionados `crop_mandioca` e `crop_pimenta` na Várzea; corrigidos itens inexistentes em `DAILY_ORDERS`, `QUESTS` e `MEAL_BUFF_SPECS` (`Açúcar mascavo`, `Carne moqueada` e trilha sul em `q_costa_expedition`); cadastrado `Mel` em `RAW_FOODS`, `ICON` e `COMPENDIUM`; ajustada entrega ao Pajé Raoni e dicas de Barra Usável `[6–9]`.
- **Auditoria completa automatizada (`tests/rules.gd`):** suíte ampliada verificando jornada real do zero até `12/12` missões, `16/16` conquistas, `8/8` utensílios, `16/16` estações, `33/33` processamentos, `36/36` pratos/remédios, `4/4` trocas e `8/8` encomendas diárias.

## Exploração do barreiro · 3 de dezembro de 2026

O Livro previa a descoberta de fauna durante a exploração, mas o registro do javali dependia do abate. A exploração de fauna em [Alba](https://www.albawildlife.com/) e a leitura da paisagem em [A Highland Song](https://www.inklestudios.com/a-highland-song/) motivaram uma interação com as pegadas já pintadas na borda sul do barreiro. Antes de encontrar o Livro, o jogador lê uma pista. Depois, pode identificar o javali e compartilhar o saber com a sessão.

A revisão também revelou que dois saves com a mesma quantidade de saberes podiam exibir o mesmo compêndio. A interface agora compara as entradas. Para as próximas descobertas, testar tanto a releitura quanto a troca entre jornadas com coleções diferentes.

Validação em Godot 4.7.2: 773 verificações de regras, sessões ENet de dois e quatro jogadores, reconexão e percurso gráfico aprovados. A captura diurna está em [reports/rastros.jpg](../reports/rastros.jpg). O teste de regras ainda reportou 19 instâncias ObjectDB alocadas ao encerrar. A legibilidade das pegadas à noite e na chuva fica para a próxima avaliação.

### Observação direta e conferência do habitat

Parar e observar um mesmo javali por dois segundos, entre a distância de fuga e o limite de 210 px, identifica a espécie para a sessão. O anfitrião acompanha cada observador e animal separadamente. A releitura das pegadas, o avistamento e a caça convergem para a mesma entrada.

A suíte passou com 782 verificações de regras, sessões ENet de dois e quatro jogadores e reconexão. Os novos casos cobrem interrupção, fauna ausente, caça antes ou depois dos rastros, persistência e troca de compêndios com o mesmo número de entradas. A regressão de rede confirma a ação de um visitante nas pegadas e o recebimento do saber nos clientes. Para comparar a experiência das duas ordens de descoberta, o teste abre o Livro pelo prólogo real, pois missões também concedem pontos.

O percurso gráfico passou. Conferidas as capturas do [temporal](../reports/rastros_chuva.jpg) e da [noite](../reports/rastros_noite.jpg) depois dos avisos transitórios. A pista perde contraste à noite, e o comando contextual segue legível na margem sul. O encerramento do teste de regras ainda acusa 19 instâncias ObjectDB alocadas.

## Versão 1.0.23

A vara permite pescar junto à margem e a rede pode ser lançada na água rasa. O pesqueiro construído na foz guarda os peixes depositados pelos jogadores. A revisão das receitas substituiu o fogão a lenha pela panela de barro e eliminou a exigência de rede nos preparos culinários.

A mochila reúne alimentos comuns e especiais na mesma pilha, preservando as unidades especiais. Os nove atalhos podem ser reorganizados. Equipamentos podem ser construídos dentro da casa e a fogueira exige um local externo.

Passaram as 787 verificações de regras, o cooperativo local com dois e quatro jogadores, a reconexão e o percurso gráfico. O teste de regras ainda informa 19 instâncias ObjectDB alocadas ao encerrar.

## Versão 1.0.24

A produção de arroz, queijo, manteiga, tucupi e farinhas de mandioca passou a exigir os preparos intermediários no cenário. O cipó fornece fibras para torcer barbante no tronco de criação e o fermento é preparado com fubá e água da cuia.

Com as melhorias de terreno e pesca da versão 1.0.23, a revisão passou em 878 verificações de regras, no cooperativo local de dois e quatro jogadores, na reconexão e no percurso gráfico. O teste encerra depois de o mixer liberar os recursos de áudio.

## Versão 1.0.25

### Revisão visual de ingredientes e cultivos

A auditoria cruzou as imagens de 147 nomes do catálogo com as coletas, os ingredientes, os preparos e os usos do Livro. Entre os erros estavam cortes de carne exibidos como peixe, feijões com o mesmo desenho e pimenta-de-cheiro colhida em um cafeeiro. O inventário, os atalhos, o item carregado, a mesa, o armazenamento e o Livro consultam o mesmo catálogo de imagens. Mandioca assada e macaxeira assada, bem como Tacacá e Tacacá da floresta, são nomes equivalentes e compartilham a respectiva ilustração.

As pranchas foram geradas com ImageGen. Os prompts pediram ilustrações isoladas em fundo transparente, pintura artesanal em três quartos, luz superior esquerda e leitura no tamanho dos espaços da mochila. As descrições individuais indicaram a forma das espécies, os cortes e o estado dos ingredientes. Nos cultivos, as bases continuam ancoradas ao solo e seguem a ordenação de profundidade do mundo.

- Grãos e derivados da mandioca. [Feijões cultivados no Brasil, Embrapa](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/1134359/1/lv-2021.pdf#page=165) · [Farinha, puba e derivados, Embrapa](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/656464/1/CartilhaMaranhaoCultivoprocessamentoeusosdamandiocaparaoEstadodoMaranhao.pdf#page=39)
- Vegetação amazônica. [Frutos do cupuaçuzeiro, Embrapa](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/1160023/1/ComTec167.pdf#page=1) · [Fotografias de cupuaçu e guaraná, Embrapa](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/1141423/1/27299.pdf#page=5)
- Peixes e pratos regionais. [Banco de peixes nativos, Embrapa](https://www.gov.br/agricultura/pt-br/assuntos/camaras-setoriais-tematicas/documentos/camaras-setoriais/pescados/2021/14a-ro-30-11-2021/embrapa-gestao-e-programacao-de-p-d.pdf#page=21) · [Ofício das Baianas de Acarajé, IPHAN](https://bcr.iphan.gov.br/bens-culturais/oficio-das-baianas-de-acaraje/) · [Receitas brasileiras, Panelinha](https://panelinha.com.br/home/brasileiras)

O tacacá agora usa camarão seco, ingrediente que já fazia parte da cadeia de pesca e secagem do jogo. [Tacacá tradicional, Ministério da Pesca e Aquicultura](https://www.gov.br/mpa/pt-br/assuntos/noticias/aprenda-como-fazer-o-tradicional-tacaca/)

O teste de catálogo verifica se cada prato, ingrediente e recurso auditado tem um ícone cadastrado. Também compara o arquivo e o recorte de cada ícone para detectar reutilizações acidentais.

### Pesca, coleta e comportamento da fauna

Cada sobrevivente tem uma linha de pesca independente, inclusive no trapiche. Vara e rede usam vigor ao lançar e seguem o ritmo da estação e da habilidade. O preparo culinário exige que o jogador esteja ao alcance da estação.

A mandioca pré-existente cresce em pontos de coleta na clareira e na várzea. Saves antigos permitem concluir a última colheita dos canteiros que já tinham mandioca plantada.

Na várzea, os javalis fazem pausas no barreiro entre voltas pelo pasto. Depois de fugir, retomam o circuito quando o jogador se afasta. A animação preserva a escala entre os quadros, e o cliente suaviza as posições recebidas pela rede.

Validação local com 1.329 verificações de regras, sessões de dois e quatro jogadores, reconexão e percurso gráfico.

## Versão 1.0.26

### Coleta no lugar do plantio

Os canteiros e a roda de sementes saíram do jogo. A mandioca cresce em touceiras fora das trilhas da clareira e da várzea, e os cultivos passaram a ser pontos de coleta pintados no cenário: abóbora, milho-verde, pimenta-de-cheiro, hortaliças, arroz, feijão, cana, amendoim e especiarias, distribuídos conforme o habitat. Cada ponto tem seu próprio tempo de recuperação e fica esmaecido até a próxima colheita. A chave `2` deixou de ser muda nativa; o desenho da horta no abrigo e o adubo de composto também foram removidos, e o salvamento rejeita canteiros fora do formato antigo sem invalidar as partidas existentes.

### Trapiche, telhado e luz

O piso do trapiche agora é um polígono traçado a partir da pintura, com colisão restrita à madeira, e a água volta a correr sob as tábuas. Um novo `systems/roof_occlusion.gdshader` abre o telhado apenas ao redor da silhueta do jogador, com transição suave quando ele entra ou sai da casa, em vez de esconder a construção inteira. O `forest_sunlight` é um parâmetro global alimentado pelo relógio do mundo e desenha feixes de luz nas aberturas da copa, ancorados ao chão do terreno.

### Caça, barra e cooperação

Cutia, paca e mutum deixam uma porção de carne no solo; o javali deixa duas. A carne fica na posição da queda, com ordenação de profundidade, e qualquer sobrevivente próximo recolhe. O anfitrião registra a coleta uma única vez, inclusive quando dois clientes interagem no mesmo quadro, e o indicador é descartado ao trocar de jornada. A barra de itens usáveis passou a oito posições reorganizáveis e a construção abre com `B`, com prévia confirmada no terreno. Buriti, samauma, vitórias-régias e mandioca da mata entraram no atlas.

### Testes e evidências

`tests/hunt.gd` cobre o disparo, o abate, a queda da carne, a coleta e a persistência. `tests/network.gd` verifica a carne deixada pelo abate remoto e a coleta entregue uma única vez ao cliente. `tests/percurso.gd` percorre os seis pontos do mapa com o relógio do Movie Maker, mede o desempenho e grava as capturas em `reports/validacao/`. O `tests/visual.gd` aceita `ROOTS_VISUAL_DIR` para não sobrescrever as capturas versionadas. A bateria passou com 1.320 verificações de regras, 33 de caça, sessões de dois e quatro jogadores e reconexão. A auditoria independente de jogabilidade registrou a sessão gráfica, o reteste sem foco e a correção do indicador de fogueira liberada.

## Versão 1.0.27

### Iluminação, água, sombras e atmosfera

O novo `systems/sunbeams.gdshader` projeta feixes diagonais de luz atravessando a copa no ambiente externo em sincronia com a câmera e a curva de claridade do dia. Em `systems/terrain_blend.gdshader`, a renderização da água remove blocos de mipmap e aplica brilho orgânico com leve leitura de fundo nos trechos rasos. As sombras de terreno (`systems/art.gd`, `systems/placement.gd` e `systems/actor.gd`) ganharam projeção reforçada para a direita, `assets/house_room.webp` recebeu caixilho de janela com iluminação e sombra direcional interna ao entrar na claridade, a vegetação passou a balançar em amplitude proporcional à escala do mundo (`wind_sway`) e os personagens exibem respiro suave em repouso.

### Profundidade, composição e fluidez

Na aldeia indígena, o recorte de cobertura da Oca Sul (`reveal_rooms` e `systems/roof_occlusion.gdshader`) passou a manter a protagonista visível ao circular atrás do telhado, e a palmeira sobreposta à fachada foi removida pela reserva de área das ocas. Na várzea dos cultivos, a travessia pelo riacho ganhou maior submersão, a vitória-régia no trajeto foi reposicionada e a base dos arrozais adotou textura de solo úmido. Na foz e nas trilhas, `sea_salt_rock`, `shrimp_trap`, `build_stake`, lenha e varais de peixe tiveram escala e contato ajustados, a movimentação da fauna não-hostil foi suavizada em `systems/wildlife.gd` e o painel de barras vitais no HUD recebeu moldura de apoio legível (`ui/journal.gd`).

### Jogabilidade, culinária e desempenho

A mesa interna passou a dar acesso ao depósito do abrigo quando não há refeição servida. `content/culinary.json` e `systems/survival.gd` alinharam estatísticas e nomes de preparos na fogueira, o filtro *Curas e Preparos* do Livro da Floresta passou a listar remédios e beneficiamentos (`processing_recipes`) além do cabeçalho próprio de *Chá antiveneno (Andiroba)*, os marcos de construção (`spot_*`) voltaram a permitir construção integrada diretamente pelo cenário e o lançamento da rede de pesca ganhou prioridade na água rasa em `systems/village.gd`. O laço principal reduziu reconstruções e atribuições redundantes de interface e ambiente a cada quadro.

### Validação

`bash tests/run.sh` aprovou 1.339 verificações amazônicas, 33 de caça, sessões cooperativas P2P com 2 e 4 jogadores, recusa de quinto par e reconexão; `tests/visual.gd -- --test` concluiu sem erros (`Percurso gráfico amazônico: OK`). Em 1920 × 1080 no percurso automatizado de 60 segundos em hardware gráfico AMD Radeon RX 6600 (`GL Compatibility`, `--disable-vsync`), o profiler registrou média de `0,59 ms` (`1699,19 FPS`), percentil 99 de `1,32 ms`, máximo de `13,06 ms` e `0` quadros acima de `25 ms` (pico de RSS `323.036 KiB` e VRAM `387.997.695 B`).
