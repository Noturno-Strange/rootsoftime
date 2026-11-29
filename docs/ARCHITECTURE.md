# Arquitetura Técnica — Edição Amazônica

## 1. Visão Arquitetural

O projeto utiliza **Godot 4.7.2 (GL Compatibility)** e **GDScript estaticamente tipado**, mantendo uma arquitetura enxuta, orientada a dados (`JSON`) e com **lógica única para solo e multiplayer P2P**.

### Modelo de Rede P2P (1 a 4 Jogadores)
- **Topologia:** Peer-to-Peer com Anfitrião Autoritativo (*Listen-Server* via `ENetMultiplayerPeer`, porta padrão `UDP 31842`).
- **Fluxo:** Clientes enviam intenções de movimento, uso de ferramenta/arco (`shoot_arrow`), consumo de alimento/remédio (`request_consume`) e interação física no cenário (`request_action`). O par anfitrião valida alcance, vigor, ferramenta equipada e estado do mundo, aplicando a mutação e replicando deltas confiáveis de estado (`push_delta`) + snapshots rápidos interpolados de posição para jogadores e fauna ativa (`push_wildlife`).
- **Persistência:** Salvamento atômico versionado (`version: 10`) com rotação `.bak` (`user://floresta.save`), preservando inventários de pares desconectados no cesto do abrigo (`offline_items`).

---

## 2. Triagem Realizada (Base Reaproveitada vs. Legado Removido)

### Reaproveitado e Adaptado
- **Rede P2P / ENet (`systems/village.gd`):** autenticação de sala com senha opcional, interpolação de até 4 jogadores, chat cooperativo, reconexão limpa e canais separados para estado confiável e pacotes de posição.
- **Persistência Atômica (`systems/save.gd`):** gravação segura `.tmp` → `user://floresta.save` + `.bak` validando vitais, fases de vida, abrigo, fogueiras e compêndio.
- **Navegação e Shaders (`systems/paths.gd`, `systems/terrain_blend.gdshader`, `systems/lane.gdshader`):** malha `AStarGrid2D`, mistura orgânica de terrenos equatoriais e transparência suave de telhado ao entrar na casa abandonada.
- **Pipeline de Atlas e Sombras (`systems/art.gd`, `content/atlas.json`, `assets/shade.png`):** carregamento de `AtlasTexture` ancorado na base dos pés (`Y-Sort`) com sombras projetadas para a direita e integração das novas pranchas amazônicas (`assets/amazon_props.png`, `assets/amazon_foods.png`, `assets/amazon_shelter.png`, `assets/amazon_title.webp`).
- **Áudio Sintetizado e Ambiental (`systems/sound.gd`, `systems/ambience.gd`, `systems/weather.gd`):** estalo de fogueira (`fire`), sibilar de serpente (`hiss`), disparo de arco (`bow`), dano (`hurt`), chuva equatorial e paisagem sonora de mata/igarapé.

### Removido Definitivamente
- **Módulos obsoletos de fazenda/feira:** `systems/farm.gd`, `systems/market_booth.gd`, `systems/fenceline.gd` e toda a documentação legada da vila agrícola.
- **Sistemas fora do escopo amazônico:** escola rural, escolta de 4 filhos NPCs, feira comercial por moedas, pecuária europeia, moinho de vento e vinhedo temperado.

---

## 3. Mapa de Módulos Implementados

| Arquivo | Responsabilidade |
| --- | --- |
| `scenes/village.tscn` / `systems/village.gd` | Cena principal e loop de mundo: entradas físicas do jogador (`WASD`, ferramentas `1–6`, consumo `R`, disparo de arco no clique, interação `E/F`), câmera, iluminação dia/noite, halos de fogueira e sincronização P2P ENet. |
| `systems/survival.gd` | Estado autoritativo da sessão: Saúde (`hp`), Nutrição (`hunger`), Vigor (`stamina`), Ferimento (`wound`), Veneno (`poison`), 4 fases de vida (Criança → Jovem → Adulto → Ancião), coleta biodiversa, fogueiras, culinária, restauração do abrigo (Estágios 0 a 3), pesca/água no igarapé e curas/trocas na aldeia indígena. |
| `systems/wildlife.gd` | IA da fauna amazônica: peçonhentos de bote (*Jararaca*, *Lacraia*), predador territorial (*Onça-pintada*) e presas ariscas (*Cutia*, *Paca*, *Ave-da-mata*), com repulsão por fogueiras acesas e aldeia, projéteis de arco e serialização P2P. |
| `systems/placement.gd` | Construção espacial da floresta amazônica (clareira da casa abandonada/restaurada, interior com o Livro da Floresta, aldeia indígena com Pajé, igarapé, bosques de açaí/castanha/cupuaçu/guaraná, pilhas de lenha/breu/abrigo, ervas medicinais e mata densa perimetral). |
| `systems/actor.gd` | Renderização e animação dos 4 protagonistas escalados dinamicamente pela fase de vida (`70 px` → `82 px` → `92 px` → `88 px`), animações de coleta, arco indígena, pesca, preparo e tinturas visuais de veneno/ferimento. |
| `systems/weather.gd` | Ciclo hidrológico amazônico (**Cheia** vs. **Vazante**), chuvas tropicais que apagam fogueiras desprotegidas e transição dia/noite (`is_night`). |
| `systems/save.gd` | Salvamento atômico `user://floresta.save` (`version: 10`) com validação de integridade e fallback automático para `.bak`. |
| `ui/journal.gd` | Tela inicial amazônica, HUD enxuta de sobrevivência (Saúde, Nutrição, Vigor, alertas de Veneno/Ferimento, Idade/Abrigo/Estação, barra de 6 ferramentas) e **Livro da Floresta** (*Floresta*, *Receitas*, *Jornada*, *P2P Co-op*, *Opções*). |
| `content/recipes.json` | Cadeia física da mandioca (lavagem, ralador, tipiti, peneira), assados de fogueira, culinária amazônica (*Tacacá*, *Caldeirada de tambaqui*, *Tigela de açaí*, *Beiju de folha*, *Farinha d'água*, *Elixir de guaraná*, *Pirarucu na brasa*) e remédios naturais (*Chá antiveneno*, *Bálsamo de copaíba*, *Antídoto da floresta*). |
| `content/atlas.json` | Regiões `AtlasTexture` verificadas (358 entradas) sem cortes nem sangramento. |

---

## 4. Suíte de Verificação Automatizada (`tests/`)

- `tests/run.sh` — Importa ativos headless e executa em sequência as baterias lógica e de rede:
  - `tests/rules.gd` — Valida prólogo do Livro da Floresta, coleta amazônica, fogueira + breu contra chuva da Cheia, culinária e remédios, veneno de jararaca/lacraia, cura e trocas na aldeia indígena, caça/fuga de onça, restauração do abrigo (0→3), envelhecimento (Criança→Ancião) e persistência `save.gd`.
  - `tests/network.gd` — Valida sessões P2P ENet de 2 e 4 jogadores, recusa do 5º par e sincronização de coleta, fogueira e Livro da Floresta.
  - `tests/reconnect.gd` — Valida sala P2P com senha, rejeição de senha incorreta e preservação de itens de par desconectado no cesto do abrigo.
- `tests/visual.gd` — Percurso gráfico renderizado gerando capturas em `reports/` para inspeção dos 26 critérios de direção de arte.
