# Roots of Time — Game Design Document

**Versão**: 1.0.31  
**Projeto**: Roots of Time — Jogo 2D de sobrevivência com tema amazônico brasileiro  
**Data**: 2026-12-08  

---

## 1. Premissa

Uma criança órfã vive sozinha na imensidão da floresta amazônica. Durante uma exploração pela mata, encontra uma antiga casa abandonada e descobre ali o **Livro da Floresta**, repleto de receitas culinárias e conhecimentos ancestrais sobre plantas, ervas medicinais, frutos e animais da Amazônia.

Guiado pelo livro, pela própria curiosidade e pelos ensinamentos do **Pajé Raoni** na aldeia indígena próxima, o jogador aprende a acender fogueiras, coletar frutos e raízes nativas, cozinhar pratos tradicionais, fugir de predadores e animais peçonhentos, aprimorar habilidades de caça com arco indígena, restaurar e ampliar seu abrigo e crescer — de Criança a Jovem, Adulto e Ancião — em harmonia com a floresta.

---

## 2. Pilares da Experiência

| Pilar | Descrição |
|-------|-----------|
| **Exploração da Biodiversidade Amazônica** | castanheiras, açaizeiros, cupuaçu, guaraná, mandioca, jambu, igarapés e ervas medicinais (copaíba, andiroba, capim-santo, pariri) |
| **Livro da Floresta & Culinária Tradicional** | catalogação orgânica da flora/fauna e preparo físico no cenário de assados de fogueira, beiju, farinha d'água, tacacá, caldeirada de tambaqui, tigela de açaí e remédios naturais |
| **Sobrevivência, Fogueiras e Fauna** | manejo de saúde, nutrição, vigor, ferimentos e veneno de jararacas e lacraias; fogueiras com breu-branco para luz, calor e proteção noturna contra a onça-pintada; evolução de furtividade e caça |
| **Aldeia Indígena e Pajé** | entrega de ervas medicinais, cura imediata de peçonha/ferimentos e troca solidária de saberes e utensílios |
| **Abrigo Evolutivo e Ciclo de Vida** | restauração visual da casa abandonada em 6 estágios e amadurecimento físico pelos 4 estágios da vida (70 px → 82 px → 92 px → 88 px) |
| **Cooperativo P2P (1 a 4 Jogadores)** | escolha entre quatro protagonistas distintos e sobreviva sozinho ou em grupo via conexão direta P2P (UDP 31842) |

---

## 3. Zonas da Floresta

### 3.1 Mata (Clareira & Igarapé)
- Zona inicial, ponto de spawn do jogador
- Casa abandonada, bancada de criação, florestas frutíferas (banana, açaí, castanha)
- Igarapé com ponte rústica, aldeia indígena com palafitas
- Saída para a Várzea (x ≈ 5060-5200)

### 3.2 Várzea (Cultivos & Engenho)
- Zona de agricultura e cultivo
- Canavial, arrozal, feijoal, aboboral, milharal
- Saída para a Foz dos Coqueirais (x ≈ 10260-10400)

### 3.3 Costa (Foz dos Coqueirais & Dendê)
- Zona costeira com coqueiros e dendê
- Salina, matapi de camarão, viveiro de peixes
- Zona final do mapa (x ≈ 11200-14800)

### 3.4 Interior da Casa
- Zona interna da casa abandonada
- Mesa com o Livro da Floresta, cama, fogão
- Acesso pela porta da casa na Mata

---

## 4. Mecânicas de Sobrevivência

### 4.1 Vitais
| Vital | Inicial | Decaimento | Efeito ao zerar |
|-------|---------|------------|-----------------|
| HP (Saúde) | 80-120 (por estágio) | Veneno, febre, ferimento, mordidas | Desmaio |
| Fome | 100 | 0.12-0.15 /s | Desmaio |
| Sede | 85 | 0.16 /s | Desmaio |
| Stamina (Vigor) | 80-120 (por estágio) | Ações, corrida, caça, pesca | Exaustão temporária |
| Veneno | 0 | - | Dano contínuo de HP |
| Ferimento | 0 | - | Dano contínuo de HP |
| Febre | 0 | - | Dano contínuo de HP |

### 4.2 Estágios de Vida
| Estágio | Dias | Escala (px) | HP Máx | Stamina Máx |
|---------|------|-------------|--------|-------------|
| Criança | 0-4 | 70 | 80 | 80 |
| Jovem | 4-8 | 82 | 95 | 100 |
| Adulto | 8-13 | 92 | 115 | 120 |
| Ancião | 13+ | 88 | 120 | 100 |

### 4.3 Ciclo Dia/Noite
- Noite: minuto 1110 (18:30) até 330 (05:30)
- Predadores noturnos mais ativos
- Mosquitos transmitem febre na Cheia/entardecer

### 4.4 Estações
| Estação | Dias | Efeito |
|---------|------|--------|
| Cheia | 1-30 | Pesca e ervas +35%; chuva mais intensa |
| Vazante | 31-60 | Frutos +35%; chuva mais leve |

---

## 5. Culinária

### 5.1 Receitas
O jogo contém 50+ pratos tradicionais brasileiros e amazônicos, cada um com:
- Ingredientes necessários
- Estação de cocção (fogueira, panela de barro, forno de lenha, etc.)
- Tempo de preparo
- Utensílios necessários
- Valores nutricionais (fome, stamina, HP, sede)
- Buffs temporários (vigor, fortitude, agilidade)

### 5.2 Buffs de Refeição
| Buff | Duração | Efeito | Pratos |
|------|---------|--------|--------|
| Vigor da Mata | 120s | -30% gasto vigor, +35% recuperação | Queijo, açaí, cupuaçu, guaraná, etc. |
| Corpo Forte | 140s | -40% queda nutrição, regenera HP | Feijoada, pirarucu, peixe moqueado, etc. |
| Agilidade Ribeirinha | 120s | +14% velocidade, -35% queda hidratação | Moqueca, tacacá, caldeirada, etc. |

### 5.3 Estações Culinárias
Fogueira, panela de barro, forno de lenha, forno de farinha, defumador, tacho de cobre, pilão, moinho, tipiti, prensa, peneira, ralador, batedor, cuscuzeira, moenda, esteira.

---

## 6. Caça e Pesca

### 6.1 Caça (Arco Indígena)
- Alcançe: 230-320 px (por nível)
- Custo: 6 vigor por tiro
- Interseção elíptica para detecção de acerto
- Crianças não podem matar onça-pintada
- Drops de carne no chão após abate

### 6.2 Pesca (Vara e Rede)
- Vara: custo 6 vigor, 1 peixe, 4s
- Rede: custo 10 vigor, 2 peixes, 5s
- Fisgada "no ponto ★" para bônus
- Espécies variam por zona e hora do dia

---

## 7. Construção e Abrigo

### 7.1 Reformar a Casa
6 estágios:
1. Casa em ruínas
2. Estrutura escorada
3. Telhado remendado
4. Paredes rebocadas
5. Casa caiada
6. Lar restaurado da floresta

Custos progressivos: 4, 10, 16, 24, 34 unidades de materiais.

### 7.2 Estaçõ
es Culinárias
Cada estação tem custo de materiais e tipo térmico (ou não). Podem ser colocadas no mundo e usadas para preparo de receitas específicas.

---

## 8. Inventário

- 12 slots base (expande automaticamente)
- Pilhas efetivamente ilimitadas (MAX_STACK = 999999)
- Barra de 4 itens usáveis
- Carrossel de 5 ícones acima da cabeça do personagem
- Consumo com tecla R

---

## 9. Livro da Floresta

Descoberto na casa abandonada. Contém:
- Herbário e compêndio de 49 espécies (flora e fauna)
- Descoberta por observação estática (2s) ou avistamento
- Receitas culinárias
- Missões e conquistas
- Ciclo de vida e controles

---

## 10. NPCs e Missões

| NPC | Papel | Localização |
|-----|-------|-------------|
| Pajé Raoni | Cura de veneno/ferimentos | Aldeia indígena |
| Anciã Jaci | Encomenda diária culinária | Aldeia indígena |
| Caçador Arari | Arco e caça | Aldeia indígena |
| Artesão Rudá | Oficina e trocas | Aldeia indígena |

12 missões principais + 8 encomendas diárias cíclicas. Sistema de confiança (0/2/5/9/14/20).

---

## 11. Multiplayer (P2P)

- Até 4 jogadores (host + 3 clientes)
- Porta UDP 31842
- Autoridade centralizada no host
- RPCs confiáveis para ações do jogador
- Sincronização de estado via `receive_world`
- Sem travessia de NAT (requer porta aberta ou port forwarding)

---

## 12. Controles

| Tecla | Ação |
|-------|------|
| WASD / Setas | Caminhar |
| Shift | Correr |
| Espaço | Pular / interagir |
| E | Interagir fisicamente |
| F | Interagir alternativo |
| R | Consumir item segurado |
| I / Tab | Abrir mochila |
| J | Abrir Livro da Floresta |
| B | Abrir construção/oficina |
| 1-8 | Selecionar slot da barra |
| Roda do mouse | Carrossel de ferramentas |
| Esc | Sair de menus / cancelar ação |

---

## 13. Execução e Testes

Requer **Godot Engine 4.7.2-stable**:

```bash
bash tests/run.sh
```

---

## 14. Licença

Roots of Time utiliza licença proprietária de uso definida em [LICENSE](LICENSE).