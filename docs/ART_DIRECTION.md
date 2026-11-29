# Direção de Arte — Amazônia Brasileira

## 1. Identidade Visual

**Roots of Time** adota ilustrações 2D pintadas à mão em alta definição (sem pixel art), com perspectiva fixa em três quartos elevada, texturas orgânicas ricas e atmosfera de floresta tropical úmida brasileira.

### Paleta e Atmosfera Amazônica
- **Dossel e Sub-bosque:** verdes profundos de mata úmida (`#1f3b24`, `#2f5630`), folhagens iluminadas pelo sol filtrado (`#6e9842`) e musgos naturais.
- **Terra, Raízes e Madeira:** solo de serrapilheira e barro amazônico (`#6d472b`, `#8c5d38`), troncos de castanheira e palafitas/taipa (`#5a3d28`), palha trançada dourada (`#c99c58`).
- **Águas de Igarapé:** tons translúcidos de rio amazônico / água preta e esverdeada (`#234d4a`, `#3c736b`) com reflexos suaves de copa.
- **Fogo, Resina e Urucum:** brasa viva e luz quente de fogueira (`#ff9c3b`, `#ffd275`), vermelhos naturais de urucum e guaraná (`#a63424`), roxo intenso de açaí (`#3b1c36`).
- **Interface do Livro da Floresta:** páginas de papel envelhecido levemente manchado pela umidade da mata (`#efe0c4`), tinta sépia escura (`#2b241d`) e ilustrações botânicas pintadas à mão.

### Iluminação, Clima e Fogueiras
- Durante o dia, feixes sutis de luz atravessam a copa das árvores; em tempestades da **Cheia**, a cena ganha tons azul-esverdeados úmidos e partículas diagonais de chuva tropical.
- À noite, a escuridão da floresta preserva o contorno legível das trilhas próximas, enquanto **fogueiras**, **tochas de breu** e a **fogueira central da aldeia indígena** criam ilhas quentes de luz e segurança.
- Telhados da casa abandonada/abrigo e das malocas indígenas tornam-se suavemente transparentes apenas para o jogador local que entra no ambiente.

---

## 2. Escala Humana ao Longo do Ciclo de Vida

O ponto de origem de todos os personagens, animais, árvores e estruturas permanece ancorado na **base de contato com o solo** (`Y-Sort`). A referência métrica universal do mundo é o **personagem Adulto = 92 px de altura**:

- **Criança (Fase 1):** `68–72 px`
- **Jovem (Fase 2):** `82 px`
- **Adulto (Fase 3):** `92 px` (referência universal de portas, bancadas e árvores)
- **Ancião (Fase 4):** `88 px`

Portas, redes, fogueiras, malocas, árvores de grande porte (castanheiras, samaúmas, açaizeiros) e animais (cutias, serpentes, lacraias, onças) devem respeitar estritamente a proporção relativa a essa escala humana.

---

## 3. Os 26 Critérios Permanentes de Cenário

Qualquer criação ou alteração visual no cenário deve cumprir obrigatoriamente os 26 critérios abaixo:

1. **Visual Consistency:** Consistência visual entre todos os elementos da floresta, abrigo e aldeia.
2. **Art Direction:** Direção artística unificada em pintura digital 2D artesanal.
3. **Visual Cohesion:** Harmonia cromática e tonal entre terreno, flora, fauna e construções.
4. **Art Style Consistency:** Preservação rigorosa do mesmo traço e acabamento pictórico (sem pixel art nem vetores chapados).
5. **Visual Language:** Linguagem visual própria do jogo (distinguindo claramente recursos coletáveis, plantas medicinais e perigos peçonhentos).
6. **Thematic Consistency:** Coerência integral com o bioma e a cultura tradicional da Amazônia brasileira.
7. **Environmental Storytelling:** Cenários que contam a história (a casa abandonada retomada pela mata, marcas de tempo, saberes indígenas na aldeia).
8. **Worldbuilding Consistency:** Coerência ecológica e cultural na distribuição de igarapés, árvores nativas, roçados e malocas.
9. **Color Palette Consistency:** Padronização da paleta amazônica natural em todos os ativos e interfaces.
10. **Material Consistency:** Texturas críveis de palha, cipó, madeira úmida, barro, cerâmica marajoara/indígena, folhas e pedra.
11. **Spatial Coherence:** Coerência espacial entre clareiras, trilhas de caça, margens de água e áreas densas.
12. **Consistent World Scale:** Escala universal consistente (Adulto = 92 px; Criança inicial = ~70 px).
13. **Realistic Proportions:** Proporções naturais de anatomia humana, botânica e fauna amazônica.
14. **Relative Scale Consistency:** Escala proporcional correta entre utensílios, fogueiras, frutos, animais, cabanas e grandes árvores.
15. **Human Scale Reference:** Uso permanente do personagem como régua visual para portas, móveis rústicos e abrigos.
16. **Metric Consistency:** Consistência de distâncias de alcance, corredores de fuga e larguras de trilha/ponte.
17. **Geometric Consistency:** Coerência geométrica das estruturas de madeira, telhados de palha e margens de rio.
18. **Perspective Consistency:** Preservação da mesma perspectiva três quartos elevada em todos os sprites.
19. **Ground Contact:** Contato firme e orgânico de pés, raízes, pedras, fogueiras e construções com o solo (sem objetos flutuando).
20. **Spatial Continuity:** Transições suaves entre serrapilheira da mata, clareira de terra batida, várzea úmida e areia/água do igarapé.
21. **Architectural Plausibility:** Estruturas arquitetonicamente plausíveis (casa cabocla/madeira restaurável e malocas indígenas autênticas).
22. **Depth Sorting:** Ordenação de profundidade exata por `Y-Sort` na linha dos pés/base, sem gambiarras de `z_index` individual.
23. **Seamless Asset Integration:** Integração sem costuras visíveis, bordas recortadas duras ou fundos residuais.
24. **Gameplay Readability:** Leitura imediata de trilhas, fogueiras acesas/apagadas, frutos maduros, ervas e alertas de animais perigosos, mesmo à noite ou na chuva.
25. **Lighting Consistency:** Iluminação coerente entre luz solar filtrada pelo dossel, penumbra noturna e brilho alaranjado das fogueiras.
26. **Shadow Direction Consistency:** Sombras de contato suaves e projetadas consistentemente na mesma direção (para a direita), reagindo de forma coerente às fontes locais.
