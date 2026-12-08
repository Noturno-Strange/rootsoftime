# Roots of Time — Arquitetura Técnica

**Versão**: 1.0.31  
**Engine**: Godot 4.7.2 (GL Compatibility)  
**Data**: 2026-12-08  

---

## 1. Visão Geral da Arquitetura

Roots of Time adota uma arquitetura baseada em nós Godot (`RefCounted`, `Node2D`, `CharacterBody2D`) com estado global centralizado na classe `Survival`. O nó mestre `village.gd` coordena multiplayer, input, HUD, câmera, áudio, placeamento e gerenciamento de entidades.

---

## 2. Módulos Principais

| Módulo | Arquivo | Responsabilidade | Linhas Aprox. |
|--------|---------|-----------------|---------------|
| Survival | `systems/survival.gd` | Estado global, vitais, inventário, culinária, crafting, quests, achievements | ~2790 |
| Actor | `systems/actor.gd` | Personagem, animação, física, estados de terreno | ~318 |
| Wildlife | `systems/wildlife.gd` | Fauna, IA, aggro, caça, rede de fauna | ~1032 |
| Village | `systems/village.gd` | Nó mestre, multiplayer P2P, HUD, RPCs, placement | ~2300 |
| Placement | `systems/placement.gd` | Zonas, colisão, água, colocação de objetos | ~1221 |
| Weather | `systems/weather.gd` | Clima, estações, ciclo dia/noite | ~105 |
| Art | `systems/art.gd` | Atlas, texturas, sprites, sombras | ~98 |
| Save | `systems/save.gd` | Persistência, versionamento de saves | ~217 |
| Sound | `systems/sound.gd` | Áudio procedural (SFX) | ~83 |
| Ambience | `systems/ambience.gd` | Ambiente sonoro por zona/estação | ~192 |
| Paths | `systems/paths.gd` | Caminhos, grid A* | ~103 |
| Journal | `ui/journal.gd` | HUD, inventário, Livro da Floresta, title screen | ~2433 |

---

## 3. Fluxo de Dados

### 3.1 Estado Global (`Survival.state`)
O dicionário `state` é a fonte única de verdade para:
- Vitals (HP, fome, sede, stamina, veneno, ferimento, febre)
- Inventário e barra de itens usáveis
- Progressão (XP, nível, ferramentas desbloqueadas)
- Questas e conquistas
- Buffs e estados de status
- Posições de fogueiras e estações colocadas
- Drops de caça
- Visão de zonas e visita à aldeia

### 3.2 Multiplayer P2P
- **Transporte**: ENetMultiplayerPeer sobre UDP, porta 31842
- **Modelo**: Host-autoritário (`SceneMultiplayer`, `server_relay = false`)
- **Máximo**: 4 jogadores (host + 3 clientes)
- **RPCs**: `@rpc("any_peer", "call_remote", "reliable")` para ações do cliente
- **Sincronização**: `receive_world` envia `farm.state` completo; `receive` envia posições de atores e fauna
- **Autenticação**: `room_secret` baseado em PIN compartilhado

### 3.3 Salvamento
- **Formato**: Binário Godot (`store_var`/`get_var`)
- **Slots**: 3 slots (`user://floresta_slot1/2/3.save`)
- **Versões**: v15 e v16 aceitas; migração v15→v16 em `Save.recover()`
- **Backup**: Rotação `.bak` antes de sobrescrever
- **Auto-save**: A cada 14 segundos durante o jogo
- **Gravação atômica**: `.tmp` → `rename` para o arquivo final

---

## 4. Renderização e Visuais

### 4.1 Shaders (8 GDShaders)
- `lane.gdshader`
- `painterly_grounding.gdshader`
- `roof_occlusion.gdshader`
- `silhouette_shadow.gdshader`
- `sunbeams.gdshader`
- `swim_water.gdshader`
- `terrain_blend.gdshader`
- `wind_sway.gdshader`

### 4.2 Atlas de Texturas
- `content/atlas.json`: 677 chaves em 52 planilhas/sheets
- Planilhas PNG em `assets/` (~38 MB no disco)
- Texturas sem compressão de formato de bloco (`compress/mode=0`)

### 4.3 Câmera
- `Camera2D` com smoothing speed 8
- Zoom fixo 1.32
- Y travado em 360 ao ar livre
- Limites por zona
- Shake por trauma (desativável)

---

## 5. Áudio

- **SFX**: Gerados proceduralmente por síntese (senos) em `sound.gd:_init()`
- **Música**: `terreiro.ogg` pré-carregado em `ambience.gd`
- **Ambiente**: 5 loops gerados proceduralmente em `ambience.gd` (WAV 2,5-4s a 22050 Hz mono)
- **Mixagem**: Por zona e estação

---

## 6. Testes

| Teste | Arquivo | O que cobre |
|-------|---------|-------------|
| Regras | `tests/rules.gd` | Sobrevivência, save/migração, crafting, culinária, caça, pesca, ciclo de vida, missões, conquistas, HUD |
| Caça | `tests/hunt.gd` | Balística de arco, drops de carne, fauna, observação |
| Rede | `tests/network.gd` | P2P 2 e 4 jogadores, coleta/reforma compartilhada, 5ª conexão recusada |
| Reconexão | `tests/reconnect.gd` | Senha de sala, reconexão, estado compartilhado |
| Visual | `tests/visual.gd` | Captura de 22 cenas-chave |
| Jogabilidade | `tests/audit_play.gd` | Input simulado (WASD, interações, fogueira, cura, abrigo, arco) |
| Desempenho | `tests/percurso.gd` | Benchmark de frametime, VRAM, p99 |

Execução: `bash tests/run.sh`

---

## 7. Configuração do Engine (`project.godot`)

| Seção | Parâmetro Chave | Valor |
|-------|-----------------|-------|
| application | `config/name` | "Roots of Time" |
| application | `config/version` | "1.0.31" |
| application | `run/main_scene` | "res://scenes/village.tscn" |
| display | `window/size/viewport_width` | 1280 |
| display | `window/size/viewport_height` | 720 |
| display | `window/stretch/mode` | "canvas_items" |
| display | `window/stretch/aspect` | "expand" |
| rendering | `renderer/rendering_method` | "gl_compatibility" |
| threading | `worker_pool/max_threads` | 2 |

---

## 8. Dependências Externas

- **Godot Engine 4.7.2-stable**: Engine principal
- **ENet**: Rede multiplayer P2P (integrada ao Godot)
- **NVIDIA FLUX (MCP)**: Geração de recursos gráficos (flux-images/)
- **Licenças de terceiros**: `docs/THIRD_PARTY_LICENSES.md`

---

## 9. Estrutura de Diretórios

```
rootsoftime/
├── assets/              # 164 arquivos de imagem/áudio (~38 MB)
├── build/               # Binários exportados (não versionados)
├── content/             # Dados JSON (atlas, culinary, recipes, riverbanks)
├── docs/                # Documentação (ART_DIRECTION, GAME_DESIGN, ARCHITECTURE)
├── export_presets.cfg   # Presets de exportação Linux/Windows
├── feature_profiles/    # Perfis de feature do Godot
├── flux-images/         # Recursos gerados via NVIDIA FLUX
├── project.godot        # Configuração do engine
├── qa/                  # Ferramentas de QA (captura, exploração, memória)
├── reports/             # Relatórios de análise e validação
├── scenes/              # Cena principal (village.tscn)
├── script_templates/    # Templates de script
├── systems/             # Lógica do jogo (15 arquivos .gd + 8 shaders)
├── tests/               # Testes automatizados (7 scripts + run.sh)
├── text_editor_themes/  # Temas do editor de texto
├── ui/                  # Interface (journal.gd)
└── .gitignore           # Arquivos ignorados pelo Git
```

---

## 10. Limitações Conhecidas

- `placement.gd` possui funções ausentes que impedem compilação completa em alguns ambientes
- Sem travessia de NAT para multiplayer online (requer porta UDP 31842 aberta)
- Auto-save síncrono a cada 14s pode causar micro-travamentos
- Sem teste de fumaça dos binários exportados no CI
- 118 artefatos `.gd.uid` / `*.import` versionados no Git