# Arquitetura Técnica — Edição Amazônica

## 1. Visão Arquitetural

O projeto utiliza **Godot 4.7.2 (GL Compatibility)** e **GDScript estaticamente tipado**, mantendo uma arquitetura enxuta, orientada a dados (`JSON`) e com **lógica única para solo e multiplayer P2P**.

### Modelo de Rede P2P (1 a 4 Jogadores)
- **Topologia:** Peer-to-Peer com Anfitrião Autoritativo (*Listen-Server* via `ENetMultiplayerPeer`, porta padrão `UDP 31842`).
- **Fluxo:** Clientes enviam intenções de movimento, uso de ferramenta/arco (`shoot_arrow`), consumo de alimento/remédio (`request_consume`) e interação física no cenário (`request_action`). O par anfitrião valida alcance, vigor, ferramenta equipada e estado do mundo, aplicando a mutação e replicando deltas confiáveis de estado (`push_delta`) + snapshots rápidos interpolados de posição para jogadores e fauna ativa (`push_wildlife`).
- **Persistência:** Salvamento atômico versionado (`version: 16`) com rotação `.bak` (`user://floresta_slot1..3.save`), preservando inventários ilimitados, estações/fogueiras dinâmicas, utensílios e casa em 6 estágios (`0..5`).

---

## 2. Triagem Realizada (Base Reaproveitada vs. Legado Removido)

### Reaproveitado e Adaptado
- **Rede P2P / ENet (`systems/village.gd`):** autenticação de sala com senha opcional, interpolação de até 4 jogadores, chat cooperativo, reconexão limpa e canais separados para estado confiável e pacotes de posição/animação.
- **Persistência Atômica (`systems/save.gd`):** gravação segura `.tmp` → `user://floresta_slot1..3.save` + `.bak` validando vitais, ferramentas construídas (`unlocked_tools`), estações erguidas (`built_stations`), fases de vida, abrigo, fogueiras e compêndio.
- **Navegação e Shaders (`systems/paths.gd`, `systems/terrain_blend.gdshader`, `systems/lane.gdshader`):** malha `AStarGrid2D`, mistura orgânica de terrenos equatoriais e transparência suave de telhado ao entrar na casa abandonada.
- **Pipeline de Atlas e Sombras (`systems/art.gd`, `content/atlas.json`, `assets/shade.png`):** carregamento de `AtlasTexture` ancorado na base dos pés (`Y-Sort`) com sombras projetadas para a direita e integração das pranchas amazônicas (`assets/amazon_props.png`, `assets/amazon_foods.png`, `assets/amazon_shelter.png`, `assets/amazon_fauna_anim.png`, `assets/amazon_title.webp`).
- **Áudio Sintetizado e Ambiental (`systems/sound.gd`, `systems/ambience.gd`, `systems/weather.gd`):** estalo de fogueira (`fire`), sibilar de serpente (`hiss`), disparo de arco (`bow`), dano (`hurt`), chuva equatorial e paisagem sonora de mata/igarapé.

### Removido Definitivamente
- **Módulos e pranchas obsoletas de fazenda/feira:** `systems/farm.gd`, `systems/market_booth.gd`, `systems/fenceline.gd`, `systems/serving_tray.gd`, `systems/villager_tint.gdshader`, `assets/title.webp`, `assets/feira.webp`, `assets/feirantes.webp`, `assets/visitantes*.png`, `assets/livestock_extra.png`, `assets/well_warehouse.png`, `assets/teacher.webp`, `assets/rooms.webp`, `assets/contacts.webp`, `assets/orchard_shade.webp`, `assets/windfall.webp`, `assets/bed.png` e `assets/pond_pier.png`.
- **Itens pré-prontos removidos do início:** o jogador inicia apenas com as próprias mãos/cesto (`unlocked_tools: [0]`), sem arco pronto, sem cabaça, sem vara de pesca, sem enxada, sem roçado pré-plantado, sem fogueiras montadas e sem estações de culinária prontas.

---

## 3. Mapa de Módulos Implementados

| Arquivo | Responsabilidade |
| --- | --- |
| `scenes/village.tscn` / `systems/village.gd` | Cena principal e loop de mundo: entradas físicas do jogador (`WASD`, ferramentas construídas `1–5`, consumo `R`, disparo de arco no clique, construção e interação `E/F`), câmera, iluminação dia/noite, halos de fogueira e sincronização P2P ENet. |
| `systems/survival.gd` | Estado autoritativo da sessão (`version: 16`): vitais (incluindo `illness`/Febre da Mata), 4 fases de vida, **construção progressiva de ferramentas** no Tronco de Criação (`craft_bench`), **construção física de fogueiras e estações artesanais**, restauração do abrigo (Estágios 0 a 5), coleta, pesca (7 espécies), culinária, compêndio completo e aldeia indígena. |
| `systems/wildlife.gd` | IA, comportamento reativo ao ambiente (noite/chuva/aproximação), descoberta por observação e animação multi-quadros das 49+ espécies da fauna amazônica nas 3 zonas: predadores, animais de caça, arborícolas, aves, aquáticos, peixes submersos (incluindo poraquê com descarga elétrica), peçonhentos, insetos e anfíbios, com descarte fora da zona ativa. |
| `systems/placement.gd` | Construção espacial contínua das 3 zonas conectadas por saídas nas trilhas (`ZONE_EXITS`), ponte rústica sobre o igarapé na Zona 1 (`wooden_bridge`), trapiches na clareira e na foz (`foz_pier`), aldeia indígena com espaço do pajé, cultivos/pastagem/barreiro na várzea, salina costeira, poças sazonais sincronizadas ao `flood_level` (`Cheia`/`Vazante`) e 16 marcos integrados de construção. |
| `systems/actor.gd` | Renderização e animação dos 4 protagonistas escalados dinamicamente pela fase de vida (`70 px` → `82 px` → `92 px` → `88 px`), animações de coleta, construção, arco indígena, pesca e tinturas de veneno/ferimento. |
| `systems/weather.gd` | Ciclo hidrológico amazônico (**Cheia** vs. **Vazante**), chuvas tropicais que apagam fogueiras desprotegidas e transição dia/noite (`is_night`). |
| `systems/actor.gd` | Sobrevivente jogável: mesmo personagem (`surv0..3`) em todas as fases — forma jovem em Criança/Jovem e forma adulta em Adulto e quadros próprios em Ancião (`assets/amazon_elders.webp`); ações usam o sprite próprio com adereço na mão (sem enxada). |
| `systems/save.gd` | Salvamento atômico `user://floresta_slot1..3.save` (`version: 16`) com validação de integridade e fallback automático para `.bak`. |
| `ui/journal.gd` | Tela inicial amazônica, HUD enxuta de sobrevivência (Saúde, Nutrição, Vigor, alertas de Veneno/Ferimento, Idade/Abrigo/Estação, barra de 6 ferramentas) e **Livro da Floresta** (*Floresta*, *Receitas*, *Jornada*, *P2P Co-op*, *Opções*). |
| `content/recipes.json` | Cadeia física da mandioca (lavagem, ralador, tipiti, peneira), assados de fogueira, culinária amazônica (*Tacacá*, *Caldeirada de tambaqui*, *Tigela de açaí*, *Beiju de folha*, *Farinha d'água*, *Elixir de guaraná*, *Pirarucu na brasa*) e remédios naturais (*Chá antiveneno*, *Bálsamo de copaíba*, *Antídoto da floresta*). |
| `content/atlas.json` | Regiões `AtlasTexture` verificadas (358 entradas) sem cortes nem sangramento. |

---

## 4. Suíte de Verificação Automatizada (`tests/`)

- `tests/run.sh` — Importa ativos headless e executa em sequência as baterias lógica e de rede:
  - `tests/rules.gd` — Valida prólogo do Livro da Floresta, coleta amazônica, fogueira + breu contra chuva da Cheia, culinária e remédios, veneno de jararaca/lacraia, cura e trocas na aldeia indígena, caça/fuga de onça, restauração do abrigo (0→3), envelhecimento (Criança→Ancião) e persistência `save.gd`.
  - `tests/hunt.gd` — Valida o disparo, o abate, a queda física da carne, a coleta e a persistência.
  - `tests/network.gd` — Valida sessões P2P ENet de 2 e 4 jogadores, recusa do 5º par e sincronização de coleta, fogueira e Livro da Floresta.
  - `tests/reconnect.gd` — Valida sala P2P com senha, rejeição de senha incorreta e preservação de itens de par desconectado no cesto do abrigo.
- `tests/visual.gd` — Percurso gráfico renderizado gerando capturas em `reports/` para inspeção dos 26 critérios de direção de arte.
