# Avaliação independente de jogabilidade

Uma sessão solo nova confirmou a descoberta do Livro, a coleta de recursos, a fabricação de cuia, barbante e vara, a pesca, a culinária na fogueira, o consumo do alimento e a restauração do abrigo. A criança recebeu uma picada de jararaca no cenário e o Pajé a tratou após receber copaíba. O reteste com a cena principal e a física do Godot passou pelos cinco estágios de obra, até “Lar restaurado da floresta”.

## Sessão gráfica

Godot 4.7.2 oficial, Linux, OpenGL Compatibility, Mesa 26.2.7 e Radeon RX 6600. A automação enviou eventos de teclado e roda à árvore da cena principal. Em duas janelas concorrentes, o jogo ignorou movimento na janela sem foco. A execução com foco mediu 61,2 px andando com D e 101,2 px correndo com seta e Shift no mesmo intervalo de 0,4 s. A criança entrou e saiu pela porta, e o tronco de criação impediu a travessia frontal.

| Ação | Evidência observada |
| --- | --- |
| Descobrir e consultar | Espaço recolheu o Livro. O arquivo de salvamento já continha a descoberta ao ser relido. J abriu e fechou o Livro e I abriu a mochila. |
| Coletar e fabricar | F colheu duas mandiocas. A criança recolheu lenha, pedra, cipó e coco da foz. No tronco, o cipó equipado produziu dois barbantes. O coco permitiu fabricar a cuia, seguida da vara com madeira, barbante e pedra. |
| Pescar | A tecla 3 equipou a vara, a roda trocou a ferramenta e E lançou a linha no trapiche. Ao fim do tempo da fisgada, outro E acrescentou um peixe à mochila. |
| Cozinhar e comer | B abriu a construção. A prévia da fogueira foi confirmada no terreno com Espaço. E acendeu o fogo, iniciou o assado e retirou a macaxeira pronta. R consumiu a porção e recuperou nutrição. |
| Sobreviver | A jararaca se aproximou e aplicou veneno. Entregar uma copaíba ao Pajé removeu a condição e abriu o diálogo. |
| Restaurar | Duas aplicações físicas de material escoraram a casa na sessão gráfica. A sessão headless posterior continuou coletando pedra até concluir todas as cinco obras. |

## Defeitos encontrados e retestados

- Espaço falhava na descoberta do Livro e J não abria sua consulta. Ambos responderam após a correção.
- O personagem caminhou 74,7 px em 0,5 s com a oficina aberta. No reteste com foco, o desvio foi 0,0 px.
- O salvamento imediato precedia a descoberta do Livro. A leitura do slot imediatamente após a interação confirmou a descoberta após a correção.
- Iniciar nova jornada após uma anterior com culinária podia deixar na cena um indicador cuja fogueira já havia sido liberada. Isso gerava erro de script em todos os quadros subsequentes. O reteste de troca de jornada confirmou o descarte do indicador.

## Alcance e reprodução

Os deslocamentos longos entre pontos de interesse foram abreviados por reposicionamento do personagem. Os materiais vieram das coletas da própria partida. O teste selecionou ingredientes pelo sinal da mochila e definiu a posição da prévia de construção antes da confirmação. No reteste headless, o tronco também produziu o arco e o clique esquerdo disparou com consumo de vigor. A avaliação de colisões cobre a porta e a aproximação frontal ao tronco. Permanecem fora desta sessão o percurso integral a pé entre biomas, a varredura de colisões de toda a mata e as combinações de todas as receitas.

Para reproduzir em Linux, use um diretório temporário exclusivo e mantenha a janela do jogo em foco. Acrescente `--headless` para repetir a simulação sem janela.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --audio-driver Dummy --max-fps 60 --script res://tests/audit_play.gd
```

O arquivo [jogabilidade-grafica.log](jogabilidade-grafica.log) reúne os resultados funcionais e a contagem de erros de indicador da sessão gráfica anterior à correção. O [reteste headless final](jogabilidade-headless.log) registra o disparo do arco, as cinco obras e a troca de jornada. O processo terminou com código 0, sem falhas funcionais ou erros de script. A [execução gráfica sem foco](jogabilidade-sem-foco.log) completou as cinco obras, mas falhou nas quatro verificações de deslocamento e porta.

## Melhorias e revalidação de jogabilidade (v1.0.28)

Em sessão automatizada adicional (1280 × 720 via `gamescope --backend headless`, GPU `AMD Radeon RX 6600`), 14 sondagens interativas de deslocamento, colisão, transição de zonas, combate e sobrevivência foram concluídas com estado `OK`:

- Transições bidirecionais entre Zonas 1–2 (`zone_1_to_2`, `zone_2_to_1`) e Zonas 2–3 (`zone_2_to_3`, `zone_3_to_2`) validadas sem travamentos.
- Caminhada a pé sem nadar sobre o cais da Clareira (`clearing_pier_walk`, `target = "pier"`), ponte da Zona 1 (`bridge_walk_z1`) e trapiche da Foz (`foz_pier_dry_walk`, `dist_anchor = 3,42 px`, `target = "foz_pier"`).
- Colisão de paredes frontais e leste da casa e entrada física pela porta com `[E]` (`house_front_wall_collision`, `house_east_wall_collision`, `house_door_E_entry`).
- Combate/evasão contra predador com repulsão de `28 px` (`predator_onca_encounter`), exposição sazonal de mosquitos (Vazante meio-dia `illness = 0.0` vs Cheia noite `illness = 27.39`) e desmaio letal por veneno em vida baixa (`poison_lethal_faint`).
- Sincronização P2P compactada em `PackedInt32Array` (`serialize_net_packed` / `apply_net_packed`) em `systems/wildlife.gd` e `systems/village.gd`, eliminando estouros de MTU ENet (`> 1392` bytes).
- Nomenclaturas PT-BR e autenticidade cultural alinhadas entre `systems/survival.gd`, `content/culinary.json` e `ui/journal.gd` (incluindo separação entre `Infusão de andiroba` e `Chá antiveneno`, uso específico do `Tipiti indígena` para mandioca, `Prensa de madeira` para óleos, `Foice e Cavadeira`, `Viveiro de peixes` e nomes consistentes dos moradores `Anciã Jaci`, `Caçador Arari` e `Artesão Rudá`).

### Limitações desta rodada
- As sondagens de telemetria em `explore_and_record.gd` utilizam eventos de teclado simulados no display isolado e alternam hora/estação para cobrir Cheia, Vazante, chuva e noite em menos de 1 minuto.
- Preservaram-se `LIFE_SCALES`, o fluxo `[B]` de oficina, os 20 pratos tradicionais + `Javali`, `farinha_dagua` em `forno_lenha`, `"fish_pen"` e `"Curral"` segundo `docs/GAME_DESIGN.md`, `docs/ART_DIRECTION.md` e `tests/rules.gd`.
