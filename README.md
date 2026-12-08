# Roots of Time

Um jogo de plataforma 2D em visão lateral, de sobrevivência acolhedora, exploração, culinária tradicional e progressão de vida ambientado na **floresta amazônica brasileira**, pintado à mão em alta definição para **1 a 4 jogadores** em conexão **Peer-to-Peer (P2P)**.

## Premissa

Uma criança órfã vive sozinha na imensidão da floresta amazônica. Durante uma exploração pela mata, encontra uma antiga casa abandonada e descobre ali o **Livro da Floresta**, repleto de receitas culinárias e conhecimentos ancestrais sobre plantas, ervas medicinais, frutos e animais da Amazônia.

Guiado pelo livro, pela própria curiosidade e pelos ensinamentos do **Pajé Raoni** na aldeia indígena próxima, o jogador aprende a acender fogueiras, coletar frutos e raízes nativas, cozinhar pratos tradicionais, fugir de predadores e animais peçonhentos, aprimorar habilidades de caça com arco indígena, restaurar e ampliar seu abrigo e crescer — de **Criança** a **Jovem**, **Adulto** e **Ancião** — em harmonia com a floresta.

## Pilares da Experiência

- **Exploração da Biodiversidade Amazônica:** castanheiras, açaizeiros, cupuaçu, guaraná, mandioca, jambu, igarapés e ervas medicinais (copaíba, andiroba, capim-santo, pariri).
- **Livro da Floresta & Culinária Tradicional:** catalogação orgânica da flora/fauna e preparo físico no cenário de assados de fogueira, beiju, farinha d'água, tacacá, caldeirada de tambaqui, tigela de açaí e remédios naturais.
- **Sobrevivência, Fogueiras e Fauna:** manejo de saúde, nutrição, vigor, ferimentos e veneno de jararacas e lacraias; fogueiras com breu-branco para luz, calor e proteção noturna contra a onça-pintada; evolução de furtividade e caça.
- **Aldeia Indígena e Pajé:** entrega de ervas medicinais, cura imediata de peçonha/ferimentos e troca solidária de saberes e utensílios.
- **Abrigo Evolutivo e Ciclo de Vida:** restauração visual da casa abandonada em 6 estágios e amadurecimento físico pelos 4 estágios da vida (`70 px` → `82 px` → `92 px` → `88 px`).
- **Cooperativo P2P (1 a 4 Jogadores):** escolha entre quatro protagonistas distintos e sobreviva sozinho ou em grupo via conexão direta P2P (`UDP 31842`).

## Visão lateral (1.0.31)

A exploração agora acontece em um plano lateral: movimento horizontal, gravidade, pulos de altura variável, plataformas elevadas atravessáveis por baixo, pontes, trapiches e natação. A câmera acompanha o personagem horizontalmente, com antecipação na direção do movimento e fundos em parallax. Não há mais caminhada livre em quatro direções no solo.

O percurso exterior conecta três zonas por passagens sinalizadas nas extremidades: Clareira & Igarapé ↔ Várzea dos Cultivos & Engenho ↔ Foz dos Coqueirais & Dendê. O interior da casa é uma área separada. Sobrevivência, culinária, coleta, caça, pesca, progressão e cooperação continuam sendo os pilares do jogo.

## Controles Principais

- `A` / `D` ou setas esquerda/direita: caminhar; `Shift`: correr enquanto houver vigor.
- `W` / seta para cima / `Espaço`: pular; segure para ganhar altura. Na água, subir/nadar para a superfície.
- `S` / seta para baixo: descer de plataformas elevadas, mergulhar e entrar/sair da casa junto à porta.
- `E` (reconfigurável) / `F`: interagir com objetos e personagens próximos (coleta, fogueira, cozinha, Pajé, abrigo).
- `1`–`8` selecionam a barra reorganizável. A ordem inicial é mãos, cuia, vara, arco e quatro atalhos de itens.
- Com o arco equipado, clique no alvo para disparar. Aproxime-se para recolher a carne.
- `I` / `Tab`: Abrir a Mochila da Floresta (inventário empilhável nas folhas do Livro)
- `Roda do mouse`: Carrossel de itens e ferramentas; `Ctrl` + roda: zoom da câmera.
- `R`: Consumir alimento ou remédio/antídoto segurado nas mãos
- `B` abre a construção. Confirme a posição do objeto no cenário.
- `J` abre o Livro da Floresta após a descoberta na casa abandonada.

## Execução e Testes

Requer **Godot Engine 4.7.2-stable**:

```bash
bash tests/run.sh
```

## Documentação do Projeto

- [Design do Jogo (`docs/GAME_DESIGN.md`)](docs/GAME_DESIGN.md) — história, zonas da floresta, mecânicas de sobrevivência, culinária, caça, abrigo e fases de vida.
- [Direção de Arte (`docs/ART_DIRECTION.md`)](docs/ART_DIRECTION.md) — paleta amazônica, escalas por idade, composição lateral, parallax e legibilidade das plataformas.
- [Arquitetura Técnica (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md) — módulos, física lateral, câmera, zonas, P2P ENet, persistência e testes.
- [Licenças de Terceiros (`docs/THIRD_PARTY_LICENSES.md`)](docs/THIRD_PARTY_LICENSES.md) — avisos legais da Godot Engine 4.7.2 e componentes integrados.

## Licença

Roots of Time utiliza licença proprietária de uso definida em [LICENSE](LICENSE).
