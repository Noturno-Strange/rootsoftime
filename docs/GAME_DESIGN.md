# ROOTS OF TIME — Edição Amazônica

## 1. Visão Geral e Premissa

**Roots of Time** é um jogo 2D de sobrevivência acolhedora, exploração, culinária tradicional e progressão de vida, ambientado na **floresta amazônica brasileira**. Suporta partidas individuais ou cooperativas P2P para até **4 jogadores**, com gráficos 2D pintados à mão em alta definição (perspectiva elevada em três quartos, sem pixel art).

### História
A jornada começa com uma **criança órfã** que, por uma razão especial ligada às suas origens, vive sozinha na imensidão da floresta amazônica. Durante uma exploração pela mata, a criança encontra uma **antiga casa abandonada** tomada pela vegetação. Lá dentro, descobre um **antigo livro ilustrado** que reúne receitas culinárias tradicionais e um vasto conhecimento etnobotânico sobre plantas, raízes, ervas medicinais e frutos da Amazônia.

A partir dessa descoberta:
- A antiga casa torna-se a base inicial que será gradualmente limpa, restaurada e ampliada como **abrigo**.
- O **Livro da Floresta** torna-se o guia central de aprendizado, catalogação da biodiversidade, receitas e técnicas de sobrevivência.
- Próximo dali, através de trilhas e igarapés, existe uma **aldeia indígena**, onde o **pajé** compartilha saberes, recebe ervas medicinais e trata ferimentos e envenenamentos causados por animais peçonhentos da mata.

---

## 2. Pilares Fundamentais

1. **Biodiversidade e Cultura Amazônica:** fauna, flora, igarapés, frutos nativos, ervas medicinais e culinária amazônica autêntica.
2. **Sobrevivência Acolhedora, Porém Real:** fome, vigor, ferimentos e peçonha exigem preparo (fogueiras, receitas, ervas e abrigo), mas sem punições destrutivas que apaguem o progresso do mundo.
3. **O Livro como Fonte Viva de Conhecimento:** descobrir uma planta, fruto ou animal registra saberes práticos no livro; consultar ensina, mas o preparo ocorre fisicamente no cenário.
4. **Interação Física no Cenário:** fogueiras, preparo de alimentos, secagem/moagem, coleta, caça, pesca, cura e construção acontecem diretamente no mundo, nunca substituídos por menus abstratos.
5. **Ciclo de Vida e Amadurecimento:** crescer e envelhecer em fases discretas (**Criança → Jovem → Adulto → Ancião**), transformando aparência, atributos e domínio sobre a floresta.
6. **Cooperação P2P (1 a 4 Jogadores):** sobrevivência compartilhada em conexão Peer-to-Peer com anfitrião autoritativo (Listen-Server).

---

## 3. Ambientação e Zonas do Mundo

O mapa representa um recorte rico e coeso da Amazônia brasileira, interligado por trilhas naturais, pontes de tronco e margens de igarapé:

1. **Zona 1 — Clareira e Igarapé:**
   - Floresta densa ao norte com árvores de grande porte, clareira central com a casa abandonada (restauração progressiva do abrigo em 5 estágios) e área ampla ao redor para fogueiras, fornos, bancadas e equipamentos culinários.
   - Mesa do **Livro da Floresta** no interior protegido da chuva, guardando receitas e o compêndio das **50 espécies da fauna amazônica** distribuídas entre 9 grupos ecológicos (predadores, caça, arborícolas, aves, aquáticos, peixes, peçonhentos, insetos e anfíbios).
   - **Igarapé contínuo** na região leste (de norte a sul), com trapiche de pesca, canoa, margens de barro/argila/pedras e **ponte rústica de madeira** conectando a clareira à **Aldeia Indígena** na margem oposta.
   - **Aldeia Indígena:** malocas tradicionais, terreiro comunitário, fogueira central e espaço medicinal do **Pajé** (cura de envenenamento, ferimentos e **Febre da Mata** com ervas medicinais).
   - Trilha principal ao sul conectando diretamente à segunda zona.
2. **Zona 2 — Várzea e Engenho:**
   - Região plana e aberta atravessada pela trilha central entre a primeira e a terceira zona, com cultivos e coleta de mandioca, milho, arroz, cana-de-açúcar e hortaliças nos dois lados da trilha.
   - Pastagem natural no sudoeste com animais circulando livremente próxima ao barreiro, área ampla no sudeste para equipamentos de beneficiamento (engenho, casa de farinha, forno) e margens alagáveis do igarapé reagindo ao ciclo dinâmico de cheia e vazante.
3. **Zona 3 — Foz e Coqueirais:**
   - Transição costeira com coqueirais e dendezeiros a oeste, coleta de coco, dendê, amendoim e especiarias, terrenos arenosos e alargamento do rio até a foz ao sudeste.
   - Trapiche rústico na foz (`foz_pier`) para pesca de peixes (incluindo pacu, jaraqui e poraquê) e camarões, área de cercados para peixes e salina de extração e secagem de sal ao sul.
4. **Sobrevivência Dinâmica e Clima:**
   - Fome, sede, calor, energia, saúde, envenenamento, ferimento e **Febre da Mata** (transmitida por enxames de mosquitos ou exposição prolongada em áreas úmidas, curada com remédios caseiros ou atendimento do Pajé).

---

## 4. Mecânicas Principais

### 4.1. Atributos de Sobrevivência (Equilibrada)
Cada jogador possui quatro estados vitais claros:
- **Saúde (Vida):** reduzida por ataques de animais perigosos, quedas em espinhos ou veneno ativo.
- **Nutrição (Fome):** decai gradualmente ao longo do dia; comer alimentos cozidos restaura nutrição e concede bônus de regeneração e vigor.
- **Vigor (Energia):** consumido ao correr, cortar lenha, construir, caçar e coletar intensamente; recuperado descansando perto da fogueira, deitando na rede/cama ou tomando infusões naturais (guaraná, chás).
- **Condições (Ferimento e Veneno):**
  - **Envenenamento** (serpentes, lacraias): drena saúde lentamente e reduz velocidade/visão periférica. Pode ser contido temporariamente com chá de erva-cidreira/copaíba/jambu, mas venenos fortes exigem antídoto preparado ou tratamento com o **Pajé** na aldeia.
  - **Ferimento / Sangramento:** reduz vigor máximo até ser enfaixado com folhas medicinais ou tratado pelo Pajé.
- **Desmaio (Sem perda do mundo):** se a Saúde chegar a zero, o personagem desmaia e desperta ao amanhecer no abrigo (ou na aldeia do Pajé, caso tenha caído envenenado), com fome moderada e perda apenas de parte dos itens perecíveis soltos na mão — preservando o abrigo, o livro e o mundo. No cooperativo, outro jogador pode amparar um companheiro caído antes do desmaio completo.

### 4.2. Exploração, Biodiversidade e Coleta
Recursos naturais da Amazônia com regeneração ecológica (evitando devastação):
- **Frutos e Sementes:** Açaí, Cupuaçu, Castanha-do-pará (ouriços caídos), Pupunha, Tucumã, Buriti, Guaraná, Camu-camu, Cacau nativo.
- **Coleta de raízes e hortaliças.** A mandioca cresce em touceiras fora das trilhas da clareira e da várzea. As plantas são pontos de coleta do cenário. A mata oferece hortaliças e pimentas, a várzea concentra arroz e milho, e a foz oferece coco, amendoim e especiarias. O jogador não planta.
- **Ervas Medicinais (Saberes do Pajé):** Copaíba, Andiroba, Unha-de-gato, Jambu, Capim-santo, Boldo-da-mata, Pariri.
- **Materiais de Abrigo e Fogueira:** Gravetos, Lenha seca, Cipó, Palha de babaçu/buriti, Barro do igarapé, Pedra lascada, Resina de breu-branco (para manter fogo aceso na chuva).

### 4.3. Fogueiras Livres, Equipamentos Primitivos e Culinária Tradicional
A fogueira e os equipamentos tradicionais formam a base da sobrevivência e da gastronomia brasileira no cenário:
- **Fogueira Posicionável pelo Jogador (`[B]` ou botão no HUD):** o jogador escolhe livremente um ponto válido do terreno para erguer a fogueira (`2× Lenha`), visualizando uma prévia verde/vermelha em tempo real; precisa ser alimentada com lenha (ou resina durante chuvas amazônicas).
- **15 equipamentos com posição escolhida pelo jogador:** a produção das **20 receitas tradicionais brasileiras** (*Pamonha*, *Curau de milho*, *Canjica*, *Bolo de fubá*, *Pão de queijo*, *Feijão tropeiro*, *Feijoada*, *Arroz carreteiro*, *Galinhada*, *Baião de dois*, *Vaca atolada*, *Tutu de feijão*, *Moqueca de peixe*, *Acarajé*, *Tapioca*, *Cuscuz nordestino*, *Escondidinho de carne-seca*, *Doce de abóbora*, *Cocada* e *Pé de moleque*) utiliza equipamentos físicos construídos pelo jogador em pontos secos e válidos do cenário. A prévia permite escolher a posição e espelhar a peça antes de confirmar. Os equipamentos incluem *Moenda de cana*, *Moinho de pedra*, *Pilão de madeira*, *Tipiti indígena*, *Prensa de mandioca*, *Peneira artesanal*, *Ralador manual*, *Forno de farinha*, *Prensa de queijo*, *Batedor de manteiga*, *Defumador*, *Tacho de barro*, *Forno de barro*, *Panela de barro* e *Esteira de secagem* — além dos kits de ferramentas artesanais fabricados na bancada.
- **Painel Estilizado de Estação (Caminhar até o Objeto + Preparo Visual):** interagir (`[E]`) com qualquer estação física no cenário abre um painel estilizado temático onde o jogador encaixa manualmente todos os ingredientes da receita selecionada, confere as ferramentas e processos autênticos e inicia o preparo diretamente na estação do mundo.

O arroz seca em casca na esteira antes de ser descascado no pilão. A prensa de queijo recebe coalhada preparada com leite e coalho animal. O tucupi passa pela ralagem, extração do sumo, decantação e fervura. A esteira também serve de apoio para as tigelas durante o repouso da nata, do fubá hidratado e da mandioca de molho. Esses períodos ocupam segundos no tempo de jogo.

Com cipó equipado, interagir com o tronco de criação torce as fibras em barbante. O canteiro de especiarias fornece canela e cravo.

### 4.4. O Livro da Floresta e Inventário Ilimitado
Encontrado na casa abandonada no início do jogo, o Livro reúne herbário, receitas e uma **Mochila Ilimitada** (pilhas sem teto rígido e grade rolável expansível com filtros por categoria).
1. **Herbário e Fauna:** ilustrações e notas sobre cada planta, fruto, peixe e animal avistado ou coletado (indicando se é comestível cru, exige preparo, é medicinal ou peçonhento).
2. **Cadeias de Beneficiamento e 20 Receitas Brasileiras:** secagem, ralagem, extração no tipiti/moenda, decantação de goma/polvilho, cura no defumador, prensagem de queijo, batimento de manteiga e cozimento em tacho, panela e forno de barro.
3. **Guia de Abrigo e Artesanato:** etapas visuais para restaurar a casa em 6 estágios e montar ferramentas e estações.

### 4.5. Animais Perigosos, Fuga e Habilidades de Caça
A fauna reage de forma orgânica à presença, barulho e fogo:
- **Animais Peçonhentos (Perigo de Curto Alcance):**
  - *Jararaca / Surucucu* e *Lacraia Amazônica*: camufladas perto de troncos caídos, pedras úmidas e mata fechada. Emitem som/alerta visual curto antes do bote; pisar perto sem atenção causa picada e **Veneno**.
- **Predadores Territoriais:**
  - *Onça-pintada* ou *Queixada agressivo*: patrulham trilhas profundas ou aproximam-se à noite. Na fase **Criança**, o jogador **não tem força para enfrentá-los de frente** e deve **fugir**, usar arbustos para despistar, atravessar pontes estreitas ou alcançar a luz de uma **fogueira** / abrigo.
- **Progressão de Caça e Pesca:**
  - A vara é lançada de terra firme perto da água. Com a rede fabricada e as mãos livres, o jogador entra no raso para pescar. Cada sobrevivente tem um lançamento próprio, inclusive no trapiche. Lançar a vara custa 6 de vigor e dá um peixe. A rede custa 10, leva mais tempo e recolhe dois. A Cheia, o cardume do dia e o nível de pesca aceleram ambos os métodos. A boia amarela sinaliza a fisgada com a vara. Mudar de terreno ou afastar-se do lançamento abandona a tentativa. Na foz, o jogador pode construir um cercado vazio para guardar peixes e retirá-los depois.
  - Evolui com o crescimento do personagem e aprendizado: **Lança de madeira → Arco indígena → Zarabatana silenciosa / Vara de pesca reforçada**.
  - O abate de cutia, paca ou mutum deixa uma porção de carne de caça no solo. O javali deixa duas de carne suína. Qualquer sobrevivente próximo pode recolher a carne. O anfitrião registra a coleta uma única vez.
  - A habilidade de **Caça** melhora furtividade (menor raio de detecção pelas presas), precisão, velocidade de disparo e aproveitamento de carne/couro/penas sem desperdício.

### 4.6. Construção, Restauração Lenta e Melhoria do Abrigo (6 Estágios)
A antiga casa abandonada começa gravemente deteriorada — repleta de **buracos no telhado, ripas faltando e rachaduras profundas nas paredes** — e evolui lentamente no cenário em **6 estágios visuais (`0 → 5`)** (`assets/cabin_stages.png`):
- **Estágio 0 — Casa em Ruínas:** telhado esburacado com caibros à mostra, paredes rachadas e cobertas por trepadeiras.
- **Estágio 1 — Estrutura Escorada (4 pts):** tábuas rústicas pregadas nas frestas principais e base estabilizada.
- **Estágio 2 — Telhado Remendado (+10 pts):** palha nova intercalada fechando grande parte dos furos do telhado e argamassa nas rachaduras maiores.
- **Estágio 3 — Paredes Rebocadas (+16 pts):** estrutura consolidada com poucas marcas restantes do tempo.
- **Estágio 4 — Casa Caiada e Firme (+24 pts):** todos os buracos e rachaduras desaparecem completamente.
- **Estágio 5 — Lar Restaurado da Floresta (+34 pts):** morada amazônica completa com lamparina acesa e varanda acolhedora para até 4 jogadores.

O mundo interconectado também se expande organicamente por **trilhas naturais que vão até as bordas do mapa** (transição automática ao caminhar até o fim da estrada, sem objetos de teleporte) entre **3 zonas coerentes**: **1. Clareira & Igarapé**, **2. Várzea dos Cultivos & Engenho** (clareiras silvestres, cultivos brasileiros, pastagem rústica e áreas para o jogador instalar equipamentos) e **3. Foz dos Coqueirais & Dendê** (coqueiros, palmeiras costeiras, sal e pesca de camarão), enriquecidas com aves em voo, borboletas e flores silvestres.

### 4.7. Crescer e Envelhecer ao Longo da Jornada
O tempo vivido na floresta (dias sobrevividos combinados a marcos de aprendizado do Livro e restauração do abrigo) conduz o personagem por **4 fases discretas da vida**, sincronizadas visualmente e em atributos:

| Fase da Vida | Escala / Aparência | Características de Gameplay |
| --- | --- | --- |
| **1. Criança** *(Início)* | ~68–72 px · ágil, franzina | Passa facilmente por trilhas estreitas, gasta menos comida, mas tem menos Saúde/carga e precisa fugir de predadores grandes; aprende rápido com o Livro e com o Pajé. |
| **2. Jovem** | ~82 px · explorador em formação | Desbloqueia uso pleno de arco e lança leve, maior fôlego para correr e nadar/atravessar várzeas, carrega mais recursos no cesto. |
| **3. Adulto** | ~92 px · auge físico | Máximo vigor, saúde e força para construir estruturas avançadas do abrigo, caçar grandes presas e enfrentar perigos da mata profunda. |
| **4. Ancião (Guardião da Mata)** | ~88 px · cabelos grisalhos, postura sábia | Vigor bruto ligeiramente menor que no auge, mas **maestria máxima** em culinária, ervas medicinais (remédios dobrados), menor detecção por animais e respeito pleno na aldeia indígena. |

**Amadurecimento da jornada.** Restaurar o abrigo e aprender com o Livro antecipa o crescimento. Quem explora em outro ritmo também amadurece pelo tempo vivido. O primeiro dia da partida conta como dia 1.

| Fase alcançada | Primeiro dia com os marcos de aprendizado | Dia em que basta o tempo vivido |
| --- | --- | --- |
| Jovem | Dia 4, com o Livro encontrado e abrigo no estágio 1 ou superior | 6 |
| Adulto | Dia 8, com pelo menos 6 saberes e abrigo no estágio 2 ou superior | 14 |
| Ancião | Dia 13, com pelo menos 10 saberes e abrigo no estágio 3 ou superior | 24 |

**Identidade visual estável:** cada um dos quatro sobreviventes (Aruã, Tainá, Cauê, Iara) preserva seus traços, penteado, tom de pele e roupa ao envelhecer. A fase Ancião tem cabelos grisalhos, marcas de expressão e quadros próprios de caminhada, corrida, arco e pesca (`assets/amazon_elders.webp`). Não existe enxada: o roçado nativo é plantado diretamente com **Mudas nativas**.

> No cooperativo, os sobreviventes compartilham a fase de vida da jornada. Ao amadurecer, cada personagem recupera a saúde e o vigor até os novos máximos.

---

## 5. Personagens e Multiplayer Cooperativo P2P

- **4 Personagens Jogáveis:** quatro protagonistas distintos (2 meninos e 2 meninas no início da jornada), cada um com paleta, traços e animações próprias ao longo das fases de crescimento.
- **Conexão Peer-to-Peer (P2P) com Anfitrião Autoritativo (1 a 4 jogadores):**
  - Qualquer jogador pode hospedar sua floresta diretamente (Listen-Server P2P via ENet UDP — e extensível a transporte relay/WebRTC P2P sem servidor dedicado).
  - Até 3 amigos conectam-se diretamente à sessão (com suporte a senha de sala privada e reconexão limpa).
  - **Cooperação real:** dividir exploração, manter a fogueira acesa na chuva, cozinhar para o grupo, escoltar um amigo envenenado até o Pajé e somar materiais para erguer o abrigo.
  - Desconexões preservam os itens carregados no depósito do abrigo para nunca travar o progresso coletivo.

---

## 6. Clima e Ritmo Amazônico

Substitui-se o calendário temperado de 4 estações (Verão/Outono/Inverno/Primavera) pelo **ciclo climático amazônico autêntico**:
- **Estação da Cheia (Inverno Amazônico / Chuvas):** pancadas de chuva frequentes (apagam fogueiras descobertas sem resina), igarapés cheios com maior fartura de peixes, maior atividade de anfíbios/lacraias/serpentes buscando terreno alto, brotação intensa de ervas.
- **Estação da Vazante / Seca (Verão Amazônico):** dias ensolarados mais longos, trilhas de várzea secas acessíveis, época de queda de castanhas e maturação de frutos de copa (açaí, cupuaçu, tucumã).
- **Ciclo Dia / Crepúsculo / Noite:** noites escuras e ricas em sons (sapos, corujas, insetos luminescentes), onde a luz da fogueira ou tocha de breu é essencial para caminhar com segurança.

## 7. Lógica de regra — Game Designer

Ao propor uma mecânica, o Game Designer descreve qual decisão ela oferece ao jogador, que pista no mundo permite tomá-la e como o jogador reconhece o resultado. Para ações com recompensa, explicita o custo, quem recebe o benefício no cooperativo e o que acontece na repetição. Um exemplo de sucesso e um caso em que o resultado deve mudar tornam a proposta verificável antes da implementação.

### Leitura das pegadas de javali

**Intenção.** A criança pode conhecer a fauna pela exploração. O barro revolvido e as marcas de casco na margem sul do barreiro da várzea convidam o jogador a se aproximar e examinar o chão. Examinar os rastros dispensa ferramentas e ingredientes. A pista continua legível mesmo quando o bando se afasta.

| Situação ao examinar | O que o jogador percebe | Efeito na jornada |
| --- | --- | --- |
| Fora de alcance | É preciso chegar perto das marcas. | Nenhuma descoberta. |
| Perto, antes de encontrar o Livro | A descrição chama atenção para os dois sulcos e a umidade do barro. | A pista pode ser revisitada depois. |
| Perto, com o Livro e espécie desconhecida | O personagem identifica o javali e confirma o registro. | O grupo recebe uma entrada no Livro e dois pontos de saber. |
| Perto, com o Livro e espécie conhecida | A releitura indica para onde seguem as pegadas. | O registro e a pontuação se mantêm, inclusive se outro sobrevivente examinar ou se a espécie já tiver sido descoberta pela caça. |

Os javalis saem do barreiro, circulam pela borda do pasto e retornam para fuçar na lama. A aproximação de um jogador interrompe o percurso. O bando volta a circular depois que o perigo se afasta.

Com o Livro em mãos, observar o mesmo javali vivo durante dois segundos também registra a espécie. O observador precisa permanecer parado, além da distância de fuga e perto o bastante para distinguir o animal (mais de 135 e até 210 px). Caminhar ou perder o animal interrompe a observação. Observar, examinar pegadas e caçar compartilham a mesma entrada.

**Critério de aceitação.** Na mesma jornada cooperativa, uma criança examina o barro antes de obter o Livro. Após encontrá-lo, um companheiro volta ao barreiro e identifica a espécie. Ambos consultam o mesmo registro. Uma nova visita preserva a pontuação alcançada.
