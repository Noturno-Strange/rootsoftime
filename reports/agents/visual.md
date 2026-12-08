# Relatório Visual - Roots of Time

## Visão Geral
Análise de assets, sprites, animações, interface, iluminação, clima e qualidade visual do projeto "Roots of Time" - jogo 2D com tema amazônico brasileiro.

## Proporções e Escalas de Sprites

### 1. Escala de Personagem (actor.gd)
- **Mecânica**: `life_stage` afeta altura via `Survival.LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]` (criança, jovem, adulto, ancião).
- **Proporção**: `ratio := target_h / 92.0` - âncora em 92.0 pixels para adulto.
- **Problema**: `life_stage 3 (ancião)` escala para 88.0 - ** menor que adulto!** Deveria ser >= 92.0 para refletir envelhecimento.
- **Evidência**: `survival.gd:6` `const LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]`
- **Correção**: Mudar para `[70.0, 82.0, 92.0, 102.0]` ou similar para envelhecimento visível.

### 2. Tamanho de Hitbox vs Sprite
- `actor.gd:50` - `rect.size = Vector2(22.0, 48.0)` hardcoded para setup collision.
- **Problema**: Relação hitbox/visual pode ficar desproporcional em life_stages diferentes.
- **Evidência**: `shadow_sprite` usa `34 * ratio` mas hitbox é fixo 22x48.
- **Arquivo**: `systems/actor.gd:48-53`
- **Solução**: Calcular hitbox baseada na escala: `rect.size = Vector2(24.0 * ratio, 48.0 * ratio)`

### 3. Animações de Fauna (wildlife.gd)
- `ANIM_FRAMES` definitions:
  - "javali": 4 frames, cycle curto
  - "onca": 4 frames, predator
  - "cutia", "mutum": 4 frames each
  - "jararaca", "lacraia": 2 frames (snap)
- **Problema**: "cobra_coral" e "surucucu" NÃO têm entrada em `ANIM_FRAMES` mas são processados em `sync_visuals()`.
- **Evidência**: `sync_visuals:989-1020` tem `else` branch que trata "sucuri", "surucucu", "cobra_coral" mas sem `ANIM_FRAMES` entries.
- **Arquivo**: `systems/wildlife.gd:7-14`
- **Correção**: Adicionar `["cobra_coral"] := ["cobra_coral_0", "cobra_coral_1"]` e similar para surucucu.

### 4. Sprite Ground Shadow Consistency
- `art.gd:88-93` - `ground_shadow(width, depth)` usa `shade.png` branca/transparente.
- **Problema**: Shadow color hardcoded `Color(0.06, 0.08, 0.04, 0.46)` em wildlife.gd:175, mas shadow asset é monocromático - depende de tinting para ficar correto em todos os tipos de fauna.
- **Evidência**: `contact_sh.modulate = Color(0.06, 0.08, 0.04, 0.46)` em wildlife.gd:175 aplicado sobre asset preto/e branco.
- **Solução**: Usar `modulate` baseado na cor do animal ou shadow asset compatível.

## Interface e Design Visual

### 1. Consistência da UI
- Assets de UI variam em estilo: alguns são watercolor/desenho, outros mais geometrizados.
- **Exemplos**:
  - `craft.webp`, `craft_extra.png` - estilo rascunho/desenho
  - `amazon_props.png` - estilo mais detalhado/colorido
  - `utensils_icons.png` - estilo ícone plano
- **Problema**: Falta de guideline visual unificado - mistura de estilos pode confundir jogador sobre o que é clicável/funcional.

### 2. Ícones de Herrbs e Ingredientes
- `amazon_herbs_icons.png` vs `brazilian_ingredients_icons.png` vs `utensils_icons.png`
- **Problema**: `sizes` diferentes, `color palettes` distintas.
- `amazon_herbs_icons`: verdes/terrosos
- `brazilian_ingredients_icons`: mais coloridos/varridos
- **Impacto**: jogador pode confundir ingredientes de árvore fruteira vs ervas medicinais.

### 3. Animações de Personagem (actor.gd pose function)
- **Walking**: `step` incrementado baseado em speed, `frame_idx = int(step) % 4` quando moving.
- **Running**: `sprinting` defined como `horiz_speed > 215.0`, usa texturas `run_key` se disponíveis.
- **Idle**: `breath_mult` com sin wave `idle_time * 2.1` - dá sensação de vida.
- **Sleeping**: animação de balanço suave `sin(sleep_time * 2.2) * 0.035`, `figure.rotation = PI * 0.46 + ...`
- **Fishing**: Animação específica `fishing_active/fishing_biting` com rotação de vara dinâmica.

### 4. Efeitos Climáticos (weather.gd)
- Partícula de chuva `amount = 240`, `lifetime = 0.85`, gravity `Vector2(-16, 110)` - direction realista para chuva de noroeste.
- **Problema**: `RAIN_WINDOWS := [[840, 960], [900, 940]]` - janelas fixas por dia, mas `season_index` altera behavior.
- **Evidência**: `rain_window(day)` usa `% SEASONS.size()` - apenas 2 estações: ["Cheia", "Vazante"].
- **Solução**: Adicionar variações visuais por estação (chuva mais leve na vazante, mais intensa na cheia).

### 5. Paleta de Cores
- **Dominante**: Terrosos (marrom, ocre, verde escuro) para clareira/terra, azuis/celestes para água/igarapé.
- **Acentes**: Vermelho (jambu/perigo), amarelo (tucupi, curcumina), verde brilhante (folhas novas).
- **Clima Noite**: `weather.gd:is_night` modifica `ambient_motes` color para `Color(0.92, 1.0, 0.44, 0.72)` - amarelado/doentio, adequado.

## Efeitos Visuais e Iluminação

### 1. Sistema de Sombras
- `silhouette_shadow.gdshader` usado para sombras de fauna (wildlife.gd:163-168).
- Parâmetros: `sprite_h`, `skew_x`, `squash_y`, `shadow_opacity`.
- **Problema**: `squash_y = 0.28` fixo - animais alongados (onca, jaguatirica) deveriam ter squash diferente.
- **Evidência**: wildlife.gd:172: `sh_w := float(cfg.height) * (1.15 if str(cfg.anim).begins_with("onca") or cfg.anim == "jaguatirica" else 0.78)` - tentativa de correção, mas shadow shader squash_y não considera isso.

### 2. Beams/Sunbeams
- `sunbeams.gdshader` system existe mas inspeção mostra uso limitado.
- **Oportunidade**: Melhorar efeito de sol atravessando copas de árvores, filtro de folhagem.

### 3. Partículas de Ambiente
- `ambient_motes` - partículas douradas flutuantes, mudam cor à noite (amarelado).
- `mosquito_clouds` - partículas escuras, mais ativas ao entardecer/noite.
- **Avaliação**: Ambos funcionam bem, atmosfera adequada.

## Animações de Personagem em Detalhe

### Estados de Movimento (actor.gd:76-233)
1. **Quieto (idle)**: `frame_idx = 1`, breath sway subtly, position sway_x `0.6 * ratio * sin(idle_time * 1.45)`
2. **Andando**: `frame_idx = int(step) % 4`, step incrementa com speed, bounce `3.6 * ratio` quando sprinting.
3. **Correndo (sprinting)**: `horiz_speed > 215.0`, step multiplier `0.048`, bounce `3.6 * ratio`, texturas run if available.
4. **Nadando (swimming)**: `swim_time` baseado em `sin`, ripple Line2D visível, rotation `dir_sign * (0.32 if moving else 0.04) + sin(swim_time) * (...)`, material shader aplicado.
5. **Arco/Pesca**: Animações específicas por atividade, reach calculation via `act_t`, frame selection nativa ou procedural.

### Transições de Life Stage
- `appearance` (0-3) determina conjunto de texturas `["kid", "kid", "adult", "elder"]`.
- `age_band` determina nomenclatura de keys de animação.
- **Problema**: Kid aparece duas vezes no array - `["kid", "kid", "adult", "elder"]` - pode ser intencional (duas sets de textura kid) ou bug.

### Problemas de Animação Identificados

1. **Elder (ancião) animation frames**: Pode faltar frames específicos para life_stage 3 em algumas animações. Verificar se todas as keys em `pose()` têm tratamento para `clampi(life_stage, 0, Survival.LIFE_SCALES.size() - 1)`.

2. **Fishing rod angle**: `fishing_active` rotation `dir_sign * (-0.03 + 0.025 * sin(float(Time.get_ticks_msec()) * 0.018))` - dependente do tick do sistema, pode parecer tremida em máquinas lentas. Considerar basar em `time` global em vez de `Ticks_msec`.

3. **Tool prop visibility**: `tool_prop.visible = true/false` baseado em activity - transições podem ser abruptas. Adicionar fade ou transição suave.

## Recomendações Visuais

### 1. Correção de Proporções
- `LIFE_SCALES`: ajustar ancião para > 92.0 para mostrar envelhecimento.
- Hitbox/colisão: escalar com ratio do personagem.

### 2. Unificação de Estilo Visual
- Definir palette guide para assets novos.
- Considerar estilo consistente para ícones de herbs/ingredients.
- Revisar shadows para todos os tipos de fauna cobrirem `ANIM_FRAMES` gaps.

### 3. Efeitos Climáticos Melhorados
- Adicionar variações departículas por estação.
- Refinar shader de sunbeams para integração com copas arbóreas 2D.

### 4. Animações de Fauna
- Preencher `ANIM_FRAMES` para todas as espécies (cobra_coral, surucucu, etc.).
- Ajustar parâmetros do silhouette shader baseados no tipo de animal.

### 5. Interface Consistente
- Auditando tamanhos e cores de UI assets.
- Considerar overlay/transparency rules para sobreposição de info.

## Conclusão Visual
O projeto tem uma identidade artística forte com tema brasileiro amazônico, com assets temáticos consistentes (frutas, peixes, ferramentas indígenas, fauna local). Os principais pontos de melhoria são: correção de proporções de vida/anciã, preenchimento de gaps de animações de fauna, e maior consistência visual na interface. O sistema 2D lateral está bem executado com good use of ratio scaling baseada em life_stage.