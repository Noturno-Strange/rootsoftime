# Roots of Time

Um jogo 2D de sobrevivência acolhedora, exploração, culinária tradicional e progressão de vida ambientado na **floresta amazônica brasileira**, pintado à mão em alta definição para **1 a 4 jogadores** em conexão **Peer-to-Peer (P2P)**.

## Premissa

Uma criança órfã vive sozinha na imensidão da floresta amazônica. Durante uma exploração pela mata, encontra uma antiga casa abandonada e descobre ali o **Livro da Floresta**, repleto de receitas culinárias e conhecimentos ancestrais sobre plantas, ervas medicinais, frutos e animais da Amazônia.

Guiado pelo livro, pela própria curiosidade e pelos ensinamentos do **Pajé Raoni** na aldeia indígena próxima, o jogador aprende a acender fogueiras, coletar frutos e raízes nativas, cozinhar pratos tradicionais, fugir de predadores e animais peçonhentos, aprimorar habilidades de caça com arco indígena, restaurar e ampliar seu abrigo e crescer — de **Criança** a **Jovem**, **Adulto** e **Ancião** — em harmonia com a floresta.

## Pilares da Experiência

- **Exploração da Biodiversidade Amazônica:** castanheiras, açaizeiros, cupuaçu, guaraná, mandioca, jambu, igarapés e ervas medicinais (copaíba, andiroba, capim-santo, pariri).
- **Livro da Floresta & Culinária Tradicional:** catalogação orgânica da flora/fauna e preparo físico no cenário de assados de fogueira, beiju, farinha d'água, tacacá, caldeirada de tambaqui, tigela de açaí e remédios naturais.
- **Sobrevivência, Fogueiras e Fauna:** manejo de saúde, nutrição, vigor, ferimentos e veneno de jararacas e lacraias; fogueiras com breu-branco para luz, calor e proteção noturna contra a onça-pintada; evolução de furtividade e caça.
- **Aldeia Indígena e Pajé:** entrega de ervas medicinais, cura imediata de peçonha/ferimentos e troca solidária de saberes e utensílios.
- **Abrigo Evolutivo e Ciclo de Vida:** restauração visual da casa abandonada em 4 estágios e amadurecimento físico pelos 4 estágios da vida (`70 px` → `82 px` → `92 px` → `88 px`).
- **Cooperativo P2P (1 a 4 Jogadores):** escolha entre quatro protagonistas distintos e sobreviva sozinho ou em grupo via conexão direta P2P (`UDP 31842`).

## Controles Principais

- `WASD` / Setas: Caminhar pela mata (`Shift`: correr / fugir de predadores)
- `E` / `F` / `Espaço`: Interagir fisicamente no cenário (coletar, acender fogueira, cozinhar, falar com o Pajé, restaurar abrigo)
- `1`–`5`: Equipar ferramenta construída (`1` Mãos/Cesto, `2` Cabaça d'água, `3` Mudas nativas — plantio direto, sem enxada, `4` Vara de pesca, `5` Arco indígena)
- `Clique Esquerdo` (com Arco `[6]`): Disparar flecha na direção do cursor
- `I` / `Tab`: Abrir a Mochila da Floresta (inventário empilhável nas folhas do Livro)
- `Roda do mouse`: Carrossel de ícones (itens e ferramentas) acima da cabeça do personagem
- `R`: Consumir alimento ou remédio/antídoto segurado nas mãos
- `Q`: Alternar semente/muda de plantio amazônico
- `Tab` / `J`: Abrir o **Livro da Floresta** (após descobri-lo na casa abandonada)

## Execução e Testes

Requer **Godot Engine 4.7.2-stable**:

```bash
bash tests/run.sh
```

## Documentação do Projeto

- [Design do Jogo (`docs/GAME_DESIGN.md`)](docs/GAME_DESIGN.md) — história, zonas da floresta, mecânicas de sobrevivência, culinária, caça, abrigo e fases de vida.
- [Direção de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md) — paleta amazônica, escalas por idade e os 26 critérios permanentes de cenário.
- [Arquitetura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md) — módulos implementados, modelo P2P ENet, persistência e suíte de testes.
- [Licenças de Terceiros (`docs/THIRD_PARTY_LICENSES.md`)](docs/THIRD_PARTY_LICENSES.md) — avisos legais da Godot Engine 4.7.2 e componentes integrados.

## Licença

Roots of Time utiliza licença proprietária de uso definida em [LICENSE](LICENSE).
