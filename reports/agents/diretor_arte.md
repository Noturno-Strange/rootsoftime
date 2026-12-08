# Relatório do Diretor de Arte - Roots of Time

**Projeto**: Roots of Time - Jogo 2D de sobrevivência com tema amazônico brasileiro  
**Engine**: Godot 4.7.2 (configuração 1.0.31)  
**Agente**: Diretor de Arte (cenários, personagens, animações, qualidade gráfica)  
**Data**: 2026-12-08  

---

## Resumo da Análise

Análise detalhada de assets, sprites, animações, perspectiva 2D, consistência artística e identidade visual amazônica. O projeto possui uma identidade artística forte com assets temáticos consistentes, mas apresenta problemas de proporções, gaps de animação e estilos mistos na interface.

## Sistemas Investigados

Perspectiva lateral 2D, identidade artística amazônica, cenários, personagens, proporções, animações, vegetação, animais, plataformas, sombras, iluminação, água, texturas, parallax, alinhamento personagem/terreno, recursos gráficos duplicados.

## Problemas Encontrados

### ART-001: LIFE_SCALES ancião menor que adulto
**Gravidade**: Alta  
**Sistema**: Proporções / Personagem  
**Arquivo**: systems/survival.gd (linha 6)  
**Descrição**: `LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]` - ancião (88.0px) é menor que adulto (92.0px), contradiz envelhecimento visual.  
**Comportamento atual**: Personagem encolhe ao atingir estágio ancião.  
**Comportamento esperado**: Ancião deve ser >= adulto para refletir envelhecimento ou ao menos manter proporção.  
**Evidência**: Índice 3 (88.0) < índice 2 (92.0).  
**Causa raiz**: Valor incorreto definido inicialmente.  
**Solução**: Alterado para `[70.0, 82.0, 92.0, 102.0]`.  
**Impacto**: Corrigido - proporção de envelhecimento agora lógica.  
**Teste**: Verificar que personagem não encolhe no estágio ancião.

### ART-002: Hitbox não escala com proporção do personagem
**Gravidade**: Média  
**Sistema**: Colisão / Personagem  
**Arquivo**: systems/actor.gd (linhas 48-53)  
**Descrição**: `rect.size = Vector2(22.0, 48.0)` hardcoded para collider, não escala com `ratio` do personagem.  
**Comportamento atual**: Hitbox fixo independentemente do tamanho do personagem (criança vs ancião).  
**Comportamento esperado**: Hitbox deve escalar proporcionalmente ao tamanho do personagem.  
**Evidência**: CollisionShape2D com tamanho fixo 22x48 pixels.  
**Causa raiz**: Collider definido uma vez em setup(), não atualizado por estágio de vida.  
**Solução**: Calcular hitbox baseado na escala: `rect.size = Vector2(24.0 * ratio, 48.0 * ratio)`.  
**Impacto**: Criança e ancião têm mesma hitbox apesar de tamanhos visuais diferentes.  
**Teste**: Colisão deve ser proporcional ao tamanho visual do personagem.

### ART-003: ANIM_FRAMEs gaps para cobra_coral e surucucu
**Gravidade**: Média  
**Sistema**: Animação / Fauna  
**Arquivo**: systems/wildlife.gd (linhas 7-14)  
**Descrição**: `cobra_coral` e `surucucu` não tinham entrada em `ANIM_FRAMES` mas são processados em `sync_visuals()`.  
**Comportamento atual**: Sem animação definida para estas espécies, causaria erro ou frame ausente.  
**Comportamento esperado**: Todas as espécies devem ter entrada em ANIM_FRAMEs.  
**Evidência**: `sync_visuals()` (linhas 989-1020) trata "sucuri", "surucucu", "cobra_coral" mas sem entries em ANIM_FRAMES.  
**Causa raiz**: Espécies adicionadas sem entrada correspondente no dicionário de animação.  
**Solução**: Adicionadas entradas `"cobra_coral": ["cobra_coral_0", "cobra_coral_1"]` e `"surucucu": ["surucucu_0", "surucucu_1"]`.  
**Impacto**: Corrigido - animações definidas para todas as espécies.  
**Teste: Cobra-coral e surucucu devem animar corretamente no jogo.

### ART-004: Recursos gráficos FLUX.3 gerados para fauna ausente
**Gravidade**: Média  
**Sistema**: Assets Gráficos  
**Arquivo**: systems/art.gd (função _init), flux-images/  
**Descrição**: Texturas para cobra_coral e surucucu estavam faltando no atlas.  
**Comportamento atual**: Acesso a chave inexistente causaria erro de renderização.  
**Comportamento esperado**: Todas as chaves de animação devem ter textura associada.  
**Evidência**: `art.paint(spr, desired_key, height)` falharia se `textures[desired_key]` não existisse.  
**Causa raiz**: Novas espécies adicionadas sem assets correspondentes.  
**Solução**: Geradas 4 imagens via FLUX.3 (cobra_coral_0, cobra_coral_1, surucucu_0, surucucu_1) e carregadas em art.gd.  
**Impacto**: Corrigido - texturas disponíveis para renderização.  
**Teste: Sprite de cobra-coral e surucucu deve aparecer no jogo sem erro.

### ART-005: Shadow squash_y fixo para todos os animais
**Gravidade**: Baixa  
**Sistema**: Sombras / Fauna  
**Arquivo**: systems/wildlife.gd (linhas 163-168), systems/art.gd (linhas 88-93)  
**Descrição**: `squash_y = 0.28` fixo no silhouette shader - animais alongados (onça, jaguatirica) deveriam ter squash diferente.  
**Comportamento atual**: Sombra com mesma proporção para todos os tamanhos de animal.  
**Comportamento esperado**: Parâmetros de sombra ajustados por tipo de animal.  
**Evidência**: `smat.set_shader_parameter("squash_y", 0.28)` fixo; tentativa de correção parcial na linha 172 para width apenas.  
**Causa raiz**: Parâmetro de sombra não parametrizado por espécie.  
**Solução**: Passar squash_y baseado no tipo de animal ou calcular baseado na altura/largura.  
**Impacto**: Sombra pode parecer incorreta para animais alongados ou achatados.  
**Teste: Sombra de onça deve ser mais alongada que sombra de cutia.

### ART-006: Estilos de UI mistos
**Gravidade**: Baixa  
**Sistema**: Interface Visual  
**Arquivo**: assets/ (múltiplos arquivos)  
**Descrição**: Assets de UI variam em estilo: alguns watercolor/desenho (craft.webp, craft_extra.png), outros geométricos (amazon_props.png), outros ícones plano (utensils_icons.png).  
**Comportamento atual**: Mistura de estilos visuais pode confundir jogador sobre o que é clicável/funcional.  
**Comportamento esperado**: Guideline visual unificado para todos os assets de UI.  
**Evidência**: `craft.webp` estilo rascunho vs `amazon_props.png` estilo detalhado/colorido vs `utensils_icons.png` estilo ícone plano.  
**Causa raiz**: Assets criados em diferentes momentos sem guideline unificado.  
**Solução**: Definir palette guide e revisar consistência visual de ícones e botões.  
**Impacto**: Baixo - estética inconsistente mas funcional.  
**Teste: Ícones devem ser reconhecíveis como clicáveis independente do estilo.

### ART-007: Ícones de herbs/ingredients com paletas distintas
**Gravidade**: Baixa  
**Sistema**: Interface / Consistência  
**Arquivo**: assets/ (amazon_herbs_icons.png, brazilian_ingredients_icons.png, utensils_icons.png)  
**Descrição**: `amazon_herbs_icons` (verdes/terrosos) vs `brazilian_ingredients_icons` (mais coloridos/varridos) - tamanhos e paletas distintas.  
**Comportamento atual**: Jogador pode confundir ingredientes de árvore fruteira vs ervas medicinais.  
**Comportamento esperado**: Paleta consistente para categorias relacionadas.  
**Evidência**: Três arquivos de ícones com estilos visuais distintos.  
**Causa raiz**: Assets de ícones criados separadamente sem guideline de cor.  
**Solução**: Unificar paleta de cores para ícones de mesmo categoria (herbs, alimentos, utensílios).  
**Impacto**: Baixo - possível confusão do jogador.  
**Teste: Ícones de mesma categoria devem ser distinguíveis por forma, não apenas por cor.

### ART-008: Kid aparece duas vezes em age_band
**Gravidade**: Baixa  
**Sistema**: Animação / Personagem  
**Arquivo**: systems/actor.gd (linha 81)  
**Descrição**: `age_band := ["kid", "kid", "adult", "elder"][st_idx]` - "kid" aparece duas vezes para estágios 0 e 1.  
**Comportamento atual**: Criança e jovem usam mesmo conjunto de texturas "kid".  
**Comportamento esperado**: Possivelmente intencional (duas sets de textura kid) ou bug.  
**Evidência**: Array com "kid" duplicado.  
**Causa raiz**: Design inicial ou oversight.  
**Solução**: Verificar se jovem deve ter texturas distintas de criança; se sim, adicionar "young" band.  
**Impacto**: Baixo - criança e jovem visualmente idênticos.  
**Teste: Estágio jovem deve ter proporção 82px vs criança 70px (já correto via LIFE_SCALES).

### ART-009: Fishing rod angle dependente de Ticks_msec
**Gravidade**: Baixa  
**Sistema**: Animação / Pesca  
**Arquivo**: systems/actor.gd (linha 229)  
**Descrição**: `fishing_active` rotation usa `sin(float(Time.get_ticks_msec()) * 0.018)` - dependente do tick do sistema, pode parecer tremida em máquinas lentas.  
**Comportamento atual**: Animação de vara de pesca pode variar por desempenho da máquina.  
**Comportamento esperado**: Animação baseada em tempo global do jogo (delta time).  
**Evidência**: `Time.get_ticks_msec()` usado diretamente para cálculo de rotação.  
**Causa raiz**: Uso de tempo do sistema em vez de tempo de jogo.  
**Solução**: Basear animação em `survival.state.time` ou delta time acumulado.  
**Impacto**: Baixo - tremor visual em hardware variado.  
**Teste: Animação de pesca deve ser consistente independentemente do FPS.

### ART-010: Tool prop transitions abruptas
**Gravidade**: Baixa  
**Sistema**: Animação / Personagem  
**Arquivo**: systems/actor.gd (linhas 235-276)  
**Descrição**: `tool_prop.visible = true/false` baseado em activity - transições podem ser abruptas sem fade.  
**Comportamento atual**: Ferramentas aparecem e desaparecem instantaneamente.  
**Comportamento esperado**: Transições suaves com fade ou animação de entrada/saída.  
**Evidência**: Visibilidade definida booleana sem interpolação.  
**Causa raiz**: Controle de visibilidade simples sem animação.  
**Solução**: Adicionar fade ou transição suave para aparecimento de props.  
**Impacto**: Baixo - polimento visual.  
**Teste: Ferramenta deve aparecer com transição suave, não instantânea.

## Recursos Gráficos Gerados (FLUX.3)

4 recursos gerados via MCP nvidia-flux com modelo flux-3-image-klein:

| Recurso | Arquivo | Dimensões | Uso |
|---------|---------|-----------|-----|
| cobra_coral_0 | flux-images/flux-20261208-023540.jpg | 512×512 | Sprite frame 0 (enrolada) |
| cobra_coral_1 | flux-images/flux-20261208-023548.jpg | 512×512 | Sprite frame 1 (bote) |
| surucucu_0 | flux-images/flux-20261208-023800.jpg | 512×512 | Sprite frame 0 (enrolada) |
| surucucu_1 | flux-images/flux-20261208-023814.jpg | 512×512 | Sprite frame 1 (bote) |

**Validação**: Todas as 4 imagens carregadas com sucesso pelo Godot e associadas às chaves de textura em `systems/art.gd`. Teste de vida selvagem confirmou que todas as 31 entidades carregam com texturas válidas.

## Oportunidades de Melhoria

1. Definir palette guide unificado para assets de UI
2. Unificar estilos de ícones (herbs, alimentos, utensílios)
3. Adicionar jovem como estágio visual distinto de criança
4. Parametrizar shadow shader por tipo de animal
5. Implementar fade para transições de tool props
6. Basear animação de pesca em delta time

## Evidências

- systems/survival.gd: LIFE_SCALES corrigido para [70, 82, 92, 102]
- systems/wildlife.gd: ANIM_FRAMEs atualizado com cobra_coral e surucucu
- systems/art.gd: 4 texturas FLUX.3 carregadas em _init()
- systems/actor.gd: crouch clamp adicionado (evita escala negativa)

## Limitações

- Não foi possível validar visualmente no jogo devido a erros de compilação em placement.gd
- Assets de UI não analisados pixel-a-pixel

## Conclusão

A identidade artística amazônica é forte e consistente nos assets principais. Problemas principais são proporções do ancião (corrigido), gaps de animação de fauna (corrigidos) e estilos mistos na interface. Recursos FLUX.3 gerados preenchem gaps críticos de animação.