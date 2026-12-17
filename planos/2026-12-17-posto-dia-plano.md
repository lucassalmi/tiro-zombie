# Posto avançado e o dia passando — Plano de implementação (plano 4 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** a arena vira um posto militar com os modelos do Sketchfab que o Lucas baixou, e a hora do dia muda de fase em fase, do fim de tarde até o amanhecer.

**Arquitetura:**
- **Peças:** cada pacote do Sketchfab traz várias peças num arquivo só. O `PostoKit` (`scripts/arena/posto_kit.gd`) separa as peças na hora de montar, seguindo uma tabela que diz quais pedaços de cada arquivo formam cada peça, em que escala e em que posição.
- **Posto:** a `ArenaLayout` continua sendo a única tabela de onde fica cada coisa. As linhas do posto dizem `"piece"` (um nome do `PostoKit`) no lugar de `"model"` (um caminho de arquivo).
- **Hora:** as 7 horas do dia ficam numa tabela (`DayCycle`). A `ArenaLighting` aplica uma hora, na hora ou aos poucos. O `main` só diz qual hora e quando.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Prints e o teste de estresse precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"Posto avançado, helipad e o dia passando"**. Leia a seção inteira antes de começar.
- As fotos dos modelos, tiradas no Godot, estão em `C:\Zombie\saidas\posto\modelos\`.
- A arena de hoje, vista de cima e com os 4 obstáculos marcados, está em `C:\Zombie\saidas\posto\arena_hoje\arena_hoje_marcada.png`.

## Estado atual e como continuar
- **Este plano só começa depois do plano 3 (loja e dinheiro)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- Crie o ramo `posto-dia` a partir do ramo `loja-dinheiro`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- Faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - do plano 1: `main.start_phase(n)`, `Campaign.BREAK_TIME` e `campaign.phase`
  - do plano 3: `main.close_shop()`, `main.start_at_shop(n)`, `main.open_shop()` e o jeito de "fechar a fase" do `test_shop_game.gd`
  - do jogo de hoje: `Arena`, `ArenaLayout`, `ArenaLighting`, `ArenaNavigation`, o `Pickup` de munição, `tools/arena_shots.gd` e `tools/stress_test.gd`
- **Os modelos** estão em `C:\Zombie\downloads\posto-sketchfab\`, uma pasta por modelo, cada uma com `scene.gltf`, `scene.bin`, `textures\` e `license.txt`.
- **Paradas para o Lucas aprovar** (só olhar, sem jogar):
  - as prints do posto, na Tarefa 2
  - as prints das 7 horas, na Tarefa 4
  - pare, mostre e espere o "ok" antes de seguir
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - as peças (pacote, pedaços, escala): só no `PostoKit.PIECES`
    - onde cada peça fica: só na `ArenaLayout`
    - as horas: só no `DayCycle.HOURS`
    - nenhum outro arquivo repete esses números nem pergunta `if id == "sacos"`: lê a tabela
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo.
  - **Nada de código morto:** nem `print` esquecido, nem função que ninguém chama, nem modelo velho que ninguém usa.
- **O barril vermelho nunca entra** (pedido do Lucas). Ele é o nó `pCylinder4` do pacote `barreira-de-concreto`, com o material `lambert7`. Nenhuma peça lista esse nó.
- **Fora deste plano** (pedido do Lucas): torre de vigia, barraca, o helipad e o posto pequeno com helipad (ele vai procurar depois). O lado de fora do muro fica como está.
- **Pouca colisão** (pedido do Lucas): continuam **4 obstáculos**, 2 altos e 2 baixos, nos mesmos lugares de hoje. A barricada do muro não tem colisão.
- **Licenças** (cada linha vai no `assets/CREDITS.txt`, com o link do `license.txt` de cada pasta):

  | Pasta | Autor | Licença |
  |---|---|---|
  | `sacos-de-areia` | G4AGamingLabs | CC BY 4.0 |
  | `barreira-de-concreto` | Myjato | CC BY 4.0 |
  | `cerca-arame` | FrodoUndead | CC BY 4.0 |
  | `caixas-barris-militar` | Mateusz Woliński (jeandiz) | CC BY 4.0 |
  | `caixa-municao` | Console Art Cybernetic | Standard do Sketchfab (pode usar no jogo, até vendendo; não pode repassar o arquivo solto) |

- **Texturas:** os pacotes trazem texturas de até 4096 px. Todas as texturas de `assets/models/posto/` são importadas com no máximo **2048 px** (`process/size_limit=2048` no `.import` de cada uma), para não pesar na placa de vídeo.
- **Horas do dia** (tabela do desenho; a troca acontece na contagem de 6 s que começa quando a loja fecha):

  | Fase | Hora | Luzes (postes e as 5 do meio) |
  |---|---|---|
  | 1 | fim de tarde | apagadas |
  | 2 | pôr do sol | apagadas |
  | 3 | anoitecendo | **acendem** na pausa antes da fase 3 |
  | 4 | noite | acesas: **é a noite de hoje, sem mudança nenhuma** |
  | 5 | noite alta | acesas |
  | 6 | noite fechada | acesas; o poste que falha continua falhando |
  | 7 | amanhecer | acesas (apagar no resgate fica para o plano do helicóptero) |

- **Lanterna do soldado:** continua como está, sempre acesa.

## Review Focus
1. **Infectado preso numa peça nova:** a parede de sacos e a fila de barreiras são compridas e finas. O infectado contorna e chega ao soldado, sem ficar parado na quina. Coberto pela Tarefa 2 (`test_arena_navigation.gd`: caminhos de 8 pontos de nascimento até o meio, todos sem atravessar obstáculo e sem volta exagerada).
2. **Colisão do tamanho do que se vê:** nada de parede invisível nem de soldado atravessando uma peça. Coberto pela Tarefa 2 (`test_arena_obstacles.gd`, colisão contra caixa do modelo).
3. **Troca de hora interrompida:**
   - Esc no meio da troca congela a luz.
   - Uma troca nova no meio de outra parte da luz que está na tela, sem pulo.
   - O `Jogar fase.bat` começa na hora certa.
   - Coberto pela Tarefa 4 (`test_day_game.gd`).
4. **Peso:** com várias cópias dos sacos de areia (20 mil triângulos cada), o jogo não pode ficar lento. Coberto pela Tarefa 2 (teste de estresse antes e depois: depois ≥ 90% do antes).
5. **A noite de hoje não muda, e o poste que falha não pisca de dia:** a fase 4 tem exatamente as cores e forças de hoje, e com as luzes apagadas o poste que falha fica apagado. Coberto pela Tarefa 3 (`test_day_cycle.gd` e `test_arena_lighting.gd`).

---

### Tarefa 0: Ramo e plano
- [ ] **Passo 1:** `git checkout loja-dinheiro` (ou `main`, se o Lucas já juntou) e `git checkout -b posto-dia`.
- [ ] **Passo 2:** `git add planos/2026-12-17-posto-dia-plano.md planos/2026-12-16-campanha-fases-design.md` e `git commit -m "Posto: plano 4 e desenho do posto e do dia"`.

---

### Tarefa 1: Peças do posto (`PostoKit`)

**Arquivos:**
- Criar:
  - `assets/models/posto/<pasta>/`: as 5 pastas copiadas inteiras de `C:\Zombie\downloads\posto-sketchfab\`, com os mesmos nomes
  - `scripts/arena/posto_kit.gd`
  - `tools/posto_inspect.gd`: a ferramenta que mostra os pedaços de cada pacote, com nome
- Modificar: `assets/CREDITS.txt`
- Teste: `tools/tests/test_posto_kit.gd` (novo)

**Interfaces:**
- Produz `class_name PostoKit extends RefCounted`:
  - `const DIR := "res://assets/models/posto/"` e `const RED_BARREL := "pCylinder4"`
  - `const PIECES: Dictionary`: nome da peça → `{"parts": [...]}`. Cada parte é `{"pack": "<pasta>", "nodes": [<nomes>], "scale": float, "offset": Vector3, "rot_y": float}`.
    - `nodes` vazio = o pacote inteiro
    - `offset` em metros, já na escala
  - `static func make(id: String) -> Node3D`:
    - para cada parte, instancia `DIR + pack + "/scene.gltf"` e fica só com os nós de `nodes` (e os filhos deles), na posição que tinham no pacote
    - aplica `scale`, `rot_y` e `offset`
    - centraliza a peça: o meio da caixa em x e z fica no 0, e a base em y = 0
    - devolve um `Node3D` com `name = id`
  - `static func size(id: String) -> Vector3`: o tamanho da caixa da peça pronta; guarda o resultado para não montar de novo
- **As peças** (os nomes dos nós do pacote da barreira saem da Tarefa 1, Passo 1):

  | Peça | De onde vem | Escala | Tamanho esperado (m) |
  |---|---|---|---|
  | `sacos` | `sacos-de-areia`, inteiro | 1,0 | comprimento 4,4–4,8; altura 0,9–1,1 |
  | `concreto` | `barreira-de-concreto`: uma barreira de concreto sozinha, sem painel | 100,0 (o arquivo está em centímetros) | altura 0,7–1,2 |
  | `concreto_painel` | `barreira-de-concreto`: a barreira de concreto com o painel de obra em cima | 100,0 | altura 1,8–2,3 |
  | `cerca` | `cerca-arame`: o trecho reto mais comprido (`Cube_002_0` ou `Cylinder_007_4`, o que for reto) | 0,32 | altura 2,0–2,4 |
  | `pilha_caixotes` | `caixas-barris-militar`: `Crate`, `Crate_001`, `Crate_002` e `Cloth` no chão, mais 2 caixotes (`Crate`) por cima | 1,0 | altura 1,8–2,1 |
  | `barris_rede` | `caixas-barris-militar`: `Barrel`, `Barrel_001`, `Barrel_002` e `Cloth2` | 1,0 | altura 0,9–1,2 |
  | `municao` | `caixa-municao`, inteiro | 1,0 | comprimento 0,24–0,28 |

- [ ] **Passo 1: Copiar as 5 pastas e escrever `tools/posto_inspect.gd`.**
  - Copie as 5 pastas para `assets/models/posto/`.
  - Rode `--headless --import`. Depois, em cada `.import` de textura de `assets/models/posto/`, ponha `process/size_limit=2048` e importe de novo.
  - **A ferramenta** (`extends SceneTree`, com janela; uso no topo: `godot --path . -s res://tools/posto_inspect.gd -- <pasta_saida>`):
    - para cada pacote, uma print de cima e uma de lado de cada nó do primeiro nível que tem malha, com o nome do nó escrito na imagem
    - saída em `C:\Zombie\saidas\posto\pedacos\`
  - Olhando as prints do pacote `barreira-de-concreto`, anote quais nós formam a `concreto` e quais formam a `concreto_painel`. Confira que o `pCylinder4` é o barril vermelho.
- [ ] **Passo 2: Escrever `tools/tests/test_posto_kit.gd`.** Verificações:
  - as 7 peças da tabela existem em `PIECES`, e `make(id)` devolve um nó com malha para cada uma
  - `size(id)` de cada peça fica dentro do "tamanho esperado" da tabela
  - cada peça centralizada: a caixa dela tem `position.y` entre −0,01 e 0,01, e o meio em x e z entre −0,01 e 0,01
  - **sem barril vermelho:**
    - nenhuma parte de nenhuma peça lista `RED_BARREL`
    - `make("concreto")` e `make("concreto_painel")` não têm nenhum nó chamado `pCylinder4`
    - nenhuma malha delas usa um material chamado `lambert7`
  - **texturas:** toda textura usada pelas 7 peças tem largura e altura ≤ 2048
  - **créditos:** o nome de cada pasta de `assets/models/posto/` aparece no `assets/CREDITS.txt`, e cada pasta tem `license.txt`
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: erro, porque o `PostoKit` ainda não existe.
- [ ] **Passo 4: Implementar** o `PostoKit` e as linhas do `CREDITS.txt`. Ajuste os `offset` dos 2 caixotes de cima da `pilha_caixotes` olhando uma print da peça pronta: eles ficam apoiados na fileira de baixo, sem flutuar nem entrar nela.
- [ ] **Passo 5: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 6: Commit.** `git add assets/models/posto scripts/arena/posto_kit.gd tools/posto_inspect.gd tools/tests/test_posto_kit.gd assets/CREDITS.txt` (e os `.uid` e `.import`) e `git commit -m "Posto: peças dos modelos do Sketchfab (sem o barril vermelho)"`

---

### Tarefa 2: A arena vira posto

**Arquivos:**
- Modificar: `scripts/arena/arena_layout.gd`, `scripts/arena/arena.gd` e `scripts/pickup.gd`
- Criar: `tools/posto_shots.gd`
- Teste: acertar `tools/tests/test_arena_obstacles.gd`, `tools/tests/test_arena_assets.gd` e `tools/tests/test_arena_navigation.gd`; criar `tools/tests/test_ammo_box.gd`

**Interfaces:**
- Consome: `PostoKit.make(id)` e `PostoKit.size(id)` (Tarefa 1).
- **Linhas com peça:** em `OBSTACLES` e `BARRICADE`, uma linha pode ter `"piece": "<nome>"` no lugar de `"model": "<caminho>"`. O resto da linha é igual (`pos`, `rot_y`, `scale`, `extras`...).
- **Em `Arena`:** `func _instance(row: Dictionary) -> Node3D`. Ela chama `PostoKit.make(row["piece"])` se a linha tem `"piece"`; senão, carrega `row["model"]`, como hoje. O `_add_model` e o `_build_obstacles` passam a usar ela.
- **`OBSTACLES`:** os 4 de hoje saem e entram estes, com a mesma posição e o mesmo giro:

  | id | Peça | pos | rot_y | Altura | Forma |
  |---|---|---|---|---|---|
  | `barreira` | `concreto_painel`, em fila (`extras` ao longo do comprimento), cobrindo os 5,2 m da caminhonete de hoje | (5, 0, −18) | 20 | `tall` | `box` |
  | `barris` | `barris_rede` | (18, 0, 5) | 0 | `low` | `box` |
  | `caixotes` | `pilha_caixotes` | (−5, 0, 18) | 0 | `tall` | `box` |
  | `sacos` | `sacos`, uma parede reta | (−18, 0, −5) | 90 | `low` | `box` |

  - `"size"` de cada um é a pegada medida da peça (com os `extras`), arredondada para cima em 0,1 m.
  - `"overgrowth"`: mantenha o `"ring"` de hoje de cada lugar e ponha `"top": 0` em todos. As plantas no teto leem `"model"`, e essas peças são militares, com manutenção.
- **`BARRICADE`:** as 16 posições de hoje ficam.
  - onde hoje é `PlasticBarrier` entra `"piece": "sacos"`
  - onde é `TrafficBarrier_2` entra `"piece": "concreto"`
  - mais 8 linhas de `"piece": "cerca"`, uma ao lado de cada `concreto`, alinhada com o muro e em cima dele (y = 1,4)
  - o comprimento das peças corre ao longo do muro: ajuste o `rot_y` pelas prints
- **`INSIDE_DECOR` fica como está** (pedido do Lucas, 17/12): a caixa de munição não é enfeite de chão. Ela só troca a caixa que cai dos infectados.
- **Modelos que saem:** os modelos de `assets/models/arena/` que nenhuma linha usa mais (`Vehicle_Pickup`, `Container_Green`, `Barrel`, `Wheels_Stack`, `TrafficBarrier_2` e `PlasticBarrier`) saem do projeto, com os `.import` e as linhas no `CREDITS.txt`.
  - Antes de apagar cada arquivo, confira com `grep` que nenhum script, teste ou outro `.gltf` que fica usa ele.
  - Uma textura (`*_Atlas.png`) só sai se nenhum `.gltf` que fica aponta para ela. O `Container_Red` e o `Vehicle_Truck` continuam: estão do lado de fora.
- **Munição que cai (`Pickup`, `kind == "ammo"`):**
  - a caixa verde e a faixa amarela feitas em código saem
  - entra `PostoKit.make("municao")` com `const AMMO_BOX_SCALE := 1.9` (uns 50 cm de comprimento)
  - **o brilho fica exatamente como hoje** (pedido do Lucas): a `OmniLight3D` amarela, `Color(1.0, 0.85, 0.3)`, energia 1,0, alcance 2,2, a 0,6 m de altura
  - a caixa continua subindo, descendo e girando como hoje, e some depois de 25 s
  - a granada que cai não muda

- [ ] **Passo 1: Medir o jogo de hoje.** Rode o `tools/stress_test.gd` (como o topo dele explica) e anote a média de quadros por segundo. Ela entra no Passo 8.
- [ ] **Passo 2: Acertar e escrever os testes.**
  - `test_arena_obstacles.gd`:
    - continua: 4 obstáculos, 2 altos e 2 baixos, as folgas do muro e das luzes, o tiro batendo nos altos e passando por cima dos baixos, e nenhum nascimento dentro de obstáculo
    - os `id` são `["barreira", "barris", "caixotes", "sacos"]`
    - **colisão do tamanho do que se vê:**
      - na arena montada, a caixa do modelo de cada obstáculo (no chão, em x e z) cabe dentro da pegada de colisão aumentada 0,3 m
      - e a pegada de colisão cabe dentro da caixa do modelo aumentada 0,5 m
    - a caixa do modelo dos `tall` tem altura ≥ 1,8, e a dos `low` tem altura ≤ 1,25 (o tiro sai a 1,35 m)
  - `test_arena_assets.gd`:
    - cada linha das tabelas tem um `"model"` que existe **ou** uma `"piece"` que existe em `PostoKit.PIECES` (isso troca a verificação "obstáculo tem modelo")
    - a decoração continua sem colisão
  - `test_arena_navigation.gd`:
    - onde hoje usa "o carro", passa a usar o obstáculo `barreira`, com as mesmas verificações
    - **novo:** de 8 pontos de nascimento, um em cada direção (a 2,5 m do muro, nos cantos e no meio de cada lado), o caminho até o centro do mapa existe, nenhum ponto dele fica dentro de um obstáculo, e o comprimento dele é menor que 1,6 vez a reta
  - `test_ammo_box.gd`, um `Pickup` com `kind = "ammo"`:
    - não tem nenhum `BoxMesh`
    - tem a peça `municao`
    - a caixa visual tem o lado maior entre 0,45 e 0,55 m
    - **o brilho de hoje:** tem uma `OmniLight3D` com cor `(1.0, 0.85, 0.3)`, energia 1,0 e alcance 2,2
    - depois de 1 s de quadros, a caixa girou e mudou de altura (continua subindo, descendo e girando)
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: falhas nos `id`, nas peças e na caixa de munição.
- [ ] **Passo 4: Implementar** o que está nas Interfaces.
- [ ] **Passo 5: Rodar** `test_arena_obstacles.gd`, `test_arena_assets.gd`, `test_arena_navigation.gd`, `test_arena_vegetation.gd`, `test_arena_base.gd`, `test_ammo_box.gd` e `test_posto_kit.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Escrever e rodar `tools/posto_shots.gd`** (com janela, 1600×900, saída em `C:\Zombie\saidas\posto\prints\`):
  - `cima.png`: a arena inteira de cima, como o `arena_shots.gd` faz
  - `jogo.png`: a vista do jogo, com o soldado no meio
  - `barreira.png`, `barris.png`, `caixotes.png` e `sacos.png`: cada obstáculo de perto, em 3/4, com a câmera do jogo a uns 8 m
  - `muro.png`: um trecho do muro com sacos, concreto e cerca
- [ ] **Passo 7: Olhar as prints:** nada flutuando, nada atravessando o muro, a cerca na altura certa e o barril vermelho em lugar nenhum. **Mande as 7 ao Lucas e espere o "ok".** Se ele pedir mudança, ajuste só a tabela e mande de novo.
- [ ] **Passo 8: Teste de estresse de novo.** A média de quadros por segundo tem que ser **pelo menos 90%** da anotada no Passo 1. Se não for:
  - primeiro tire a sombra da barricada do muro (`_no_shadows`, como a decoração de fora)
  - depois diminua as cópias de `sacos` no muro (troque por `concreto`)
- [ ] **Passo 9: Commit.** `git add scripts/arena/arena_layout.gd scripts/arena/arena.gd scripts/pickup.gd tools/posto_shots.gd tools/tests/test_arena_obstacles.gd tools/tests/test_arena_assets.gd tools/tests/test_arena_navigation.gd tools/tests/test_ammo_box.gd assets/CREDITS.txt` e os arquivos apagados (`git add -A assets/models/arena`), e `git commit -m "Posto: a arena vira posto militar (sacos de areia, concreto, cerca, caixotes, barris e caixa de munição)"`

---

### Tarefa 3: As horas do dia (`DayCycle` e `ArenaLighting`)

**Arquivos:**
- Criar: `scripts/arena/day_cycle.gd`
- Modificar: `scripts/arena/arena_lighting.gd` e `scripts/arena/arena.gd` (só para entregar o material do muro à luz)
- Teste: `tools/tests/test_day_cycle.gd` (novo); acertar `tools/tests/test_arena_lighting.gd`

**Interfaces:**
- **Produz `class_name DayCycle extends RefCounted`:**
  - `const HOURS: Array[Dictionary]`, 7 linhas (o índice é `fase - 1`), cada uma com:
    - `"sky"`: a cor do fundo
    - `"ambient"` e `"ambient_energy"`
    - `"sun_color"`, `"sun_energy"` e `"sun_rot"` (graus)
    - `"fog"` e `"fog_density"`
    - `"lamps"`: 0,0 ou 1,0
    - `"wall_tint"`: a cor da pedra do muro
  - `const DEFAULT_PHASE := 4`
  - `static func hour(phase: int) -> Dictionary`: a linha de `clampi(phase, 1, 7) - 1`
  - `static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary`: mistura cada chave (`lerp` nas cores, nos números e no `sun_rot`) com `t` entre 0 e 1
- **A linha 4 (noite) é o jogo de hoje**, com as constantes que estão hoje na `ArenaLighting` e na `Arena`:
  - `sky` = `BACKGROUND`, `ambient` = `AMBIENT_COLOR`, `ambient_energy` = `AMBIENT_ENERGY`
  - `sun_color` = `MOON_COLOR`, `sun_energy` = `MOON_ENERGY`, `sun_rot` = `MOON_ROTATION`
  - `fog` = `FOG_COLOR`, `fog_density` = `FOG_DENSITY`
  - `lamps` = 1,0 e `wall_tint` = `WALL_TINT`
  - essas constantes passam a morar **só** na tabela e saem dos dois arquivos
- **Valores de partida das outras linhas** (o acerto fino vem das prints da Tarefa 4):

  | Fase | sky | ambient / energia | sun_color / energia | sun_rot | fog / densidade | lamps | wall_tint |
  |---|---|---|---|---|---|---|---|
  | 1 fim de tarde | (0.55, 0.45, 0.35) | (0.75, 0.68, 0.60) / 0.70 | (1.0, 0.78, 0.55) / 1.3 | (−24, 60, 0) | (0.50, 0.42, 0.35) / 0.006 | 0 | branco |
  | 2 pôr do sol | (0.45, 0.25, 0.20) | (0.60, 0.45, 0.42) / 0.55 | (1.0, 0.55, 0.35) / 0.9 | (−10, 70, 0) | (0.35, 0.20, 0.18) / 0.007 | 0 | branco |
  | 3 anoitecendo | (0.08, 0.08, 0.14) | (0.42, 0.42, 0.60) / 0.50 | (0.55, 0.55, 0.85) / 0.4 | (−40, −20, 0) | (0.08, 0.08, 0.13) / 0.008 | 1 | (1.0, 1.03, 1.12) |
  | 5 noite alta | como a 4 | como a 4 / 0.42 | como a 4 / 0.42 | como a 4 | como a 4 / 0.009 | 1 | como a 4 |
  | 6 noite fechada | (0.012, 0.015, 0.022) | como a 4 / 0.36 | como a 4 / 0.30 | como a 4 | (0.03, 0.04, 0.06) / 0.011 | 1 | como a 4 |
  | 7 amanhecer | (0.40, 0.42, 0.50) | (0.62, 0.62, 0.70) / 0.60 | (1.0, 0.82, 0.70) / 0.9 | (−15, −110, 0) | (0.45, 0.45, 0.52) / 0.009 | 1 | branco |

- **Produz em `ArenaLighting`:**
  - `var sun: DirectionalLight3D` (a lua de hoje, agora guardada), `var env: Environment`, `var center_lights: Array[OmniLight3D]` e `var wall_material: StandardMaterial3D` (a `Arena` entrega antes do `build`)
  - `var lamps := 1.0` (o quanto as luzes estão acesas agora) e `var current: Dictionary` (a hora que está na tela)
  - `func apply(h: Dictionary) -> void`:
    - põe a hora no `env`, no `sun` e no `wall_material` (se não for nulo)
    - luzes do meio com energia `LAMP_ENERGY * lamps` e `visible = lamps > LAMP_OFF`
    - postes com `POST_LIGHT_ENERGY * lamps`
    - vaga-lumes com `emitting = lamps >= 0.5`
    - `const LAMP_OFF := 0.01`
  - `func set_hour(phase: int) -> void`: aplica `DayCycle.hour(phase)` na hora e cancela a troca em andamento
  - `func go_to_hour(phase: int, duration: float) -> void`:
    - troca aos poucos, de `current` até `DayCycle.hour(phase)`, em `duration` segundos, com `smoothstep`
    - chamada no meio de outra troca, começa do que está na tela (`current`), sem pulo
  - `func is_changing() -> bool`
  - a troca anda no `_process`, que já existe. A `ArenaLighting` fica dentro do `world` (pausável), então o Esc congela a troca sozinho.
  - **poste que falha:** a energia dele vira `POST_LIGHT_ENERGY * lamps * falha * zumbido`. Com as luzes apagadas, fica apagado.
  - o `build` termina com `set_hour(DayCycle.DEFAULT_PHASE)`: até alguém pedir outra hora, a arena tem a noite de hoje

- [ ] **Passo 1: Escrever `tools/tests/test_day_cycle.gd`.** Verificações:
  - 7 linhas, todas com as 10 chaves
  - `lamps` das 7 `== [0, 0, 1, 1, 1, 1, 1]`
  - **a linha 4 é a noite de hoje:** `sky (0.02, 0.025, 0.035)`, `ambient (0.38, 0.44, 0.58)`, `ambient_energy 0.46`, `sun_color (0.62, 0.72, 0.95)`, `sun_energy 0.5`, `sun_rot (−58, −35, 0)`, `fog (0.045, 0.060, 0.085)`, `fog_density 0.008` e `wall_tint (1.0, 1.05, 1.2)`
  - escurece até a noite e clareia no amanhecer: `ambient_energy` da 6 < da 4 < da 1, e da 7 > da 6
  - `hour(0)` é a linha 1 e `hour(9)` é a linha 7
  - `blend(a, b, 0.0) == a`, `blend(a, b, 1.0) == b`, e no 0,5 o `ambient_energy` é a média
- [ ] **Passo 2: Acertar `test_arena_lighting.gd`.**
  - **primeira linha nova do teste:** `arena.lighting.set_hour(4)`. Depois da Tarefa 4 o jogo começa na hora 1, e as verificações de hoje são as da noite.
  - continua: as 5 luzes do meio com posição, cor, energia e alcance de hoje; uma luz por poste; exatamente 1 falhando; o poste normal não pisca; partículas sem sombra e sem colisão
  - **novo:**
    - `set_hour(1)`: `env.background_color` é o `sky` da linha 1; as 5 luzes do meio estão `visible == false`; a energia de todos os postes é 0, **inclusive o que falha**, por 2 s de quadros; os vaga-lumes não estão `emitting`
    - `set_hour(4)` de novo: tudo volta ao que era
    - `go_to_hour(3, 6.0)` a partir da hora 2: depois de 3 s, `lamps` fica entre 0,2 e 0,8; depois de mais 3,2 s, `lamps == 1.0`, `is_changing() == false` e o fundo é o `sky` da linha 3
    - **troca dentro da troca:** começa `go_to_hour(1, 6.0)` a partir da 4; em 2 s, chama `go_to_hour(4, 6.0)`. No quadro seguinte, o `ambient_light_energy` muda menos de 0,02 em relação ao quadro anterior: sem pulo.
    - `wall_material.albedo_color` segue o `wall_tint` da hora
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: erro, porque o `DayCycle` e as funções novas ainda não existem.
- [ ] **Passo 4: Implementar** o que está nas Interfaces.
- [ ] **Passo 5: Rodar** `test_day_cycle.gd`, `test_arena_lighting.gd`, `test_arena_base.gd`, `test_arena_ground.gd` e `test_flashlight.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.** `git add scripts/arena/day_cycle.gd scripts/arena/arena_lighting.gd scripts/arena/arena.gd tools/tests/test_day_cycle.gd tools/tests/test_arena_lighting.gd` (e os `.uid`) e `git commit -m "Posto: as 7 horas do dia e a troca de luz aos poucos"`

---

### Tarefa 4: A hora muda no jogo

**Arquivos:**
- Modificar: `scripts/main.gd`
- Criar: `tools/day_shots.gd`
- Teste: `tools/tests/test_day_game.gd` (novo)

**Interfaces:**
- Consome: `ArenaLighting.set_hour`, `go_to_hour`, `is_changing`, `lamps` e `current` (Tarefa 3).
- **Produz em `main.gd`:**
  - `start_phase(n)`: chama `arena.lighting.set_hour(n)`. Isso vale para o começo do jogo, para o `--fase=N` e para depois de morrer (a cena recarrega e começa na 1).
  - `close_shop()`: chama `arena.lighting.go_to_hour(campaign.phase, Campaign.BREAK_TIME)`. O `campaign.phase` já é a fase que vai começar.
  - `start_at_shop(n)`: chama `arena.lighting.set_hour(n - 1)`. A loja abre com a hora da fase que acabou; ao fechar, a luz troca para a hora da fase `n`.
  - nenhuma outra mudança: na fase 7 (`"won"`) não tem loja, então a hora não muda

- [ ] **Passo 1: Escrever `tools/tests/test_day_game.gd`.**
  - Monta o `main.tscn` e mantém o soldado vivo.
  - "Fechar a fase" do mesmo jeito do `test_shop_game.gd`.
  - **Verificações:**
    - **Começo:** logo depois do `_ready`, `arena.lighting.current` é a hora 1, e as luzes do meio estão apagadas. É o mesmo caminho de quando o soldado morre: morrer recarrega a cena, e o `_ready` chama `start_phase(1)`.
    - **Espera e loja não mudam a hora:** feche a fase 1, espere a loja abrir: a hora continua a 1.
    - **Fechar a loja troca a hora:**
      - `close_shop()`: `is_changing() == true`
      - 6,2 s de quadros depois: `current` é a hora 2 e `is_changing() == false`
    - **Esc no meio da troca:** feche a fase 2 (`start_phase(2)` e o resto), abra e feche a loja, espere 2 s e pause (`get_tree().paused = true`) por 3 s de quadros. O `lamps` não muda durante a pausa. Depois de soltar e esperar mais 4,5 s, `current` é a hora 3 e `lamps == 1.0`.
    - **Fase direta:** `start_phase(6)`: `current` é a hora 6 no mesmo quadro, sem troca (`is_changing() == false`).
    - **`Jogar fase.bat`:**
      - `start_at_shop(4)`: `current` é a hora 3
      - `close_shop()` e 6,2 s depois: a hora 4
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: falha na hora do começo (hoje a arena começa na noite).
- [ ] **Passo 3: Implementar** o que está nas Interfaces.
- [ ] **Passo 4: Rodar** `test_day_game.gd`, `test_arena_lighting.gd`, `test_shop_game.gd`, `test_phases_game.gd`, `test_intro.gd` e `test_hud_hooks.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Escrever e rodar `tools/day_shots.gd`** (com janela, 1600×900, saída em `C:\Zombie\saidas\posto\horas\`):
  - para cada fase de 1 a 7: `set_hour(n)`, 30 quadros e a vista do jogo, com o soldado no meio. Arquivo `hora<n>_jogo.png`.
  - vista de cima nas horas 1, 4 e 7: `hora<n>_cima.png`
- [ ] **Passo 6: Acertar as cores olhando as prints**, mexendo só no `DayCycle.HOURS`:
  - de dia (1, 2 e 7), dá para ver bem os infectados, o chão e as peças do posto, sem nada estourado de claro
  - a noite (4) fica igual à de hoje; a 5 é um pouco mais escura e a 6 é a mais escura, mas os infectados continuam visíveis perto das luzes e na lanterna
  - se alguma outra cor "de noite" aparecer nas prints de dia (o chão ou o mato, por exemplo), ela entra no `HOURS` como chave nova, do mesmo jeito do `wall_tint`, com o valor de hoje na linha 4
  - rode o `test_day_cycle.gd` a cada ajuste: a linha 4 não pode mudar
- [ ] **Passo 7: O Lucas aprova.** Mande as 10 prints para ele e espere o "ok". Ajuste só o que ele apontar.
- [ ] **Passo 8: Commit.** `git add scripts/main.gd scripts/arena/day_cycle.gd tools/day_shots.gd tools/tests/test_day_game.gd` e `git commit -m "Posto: a hora do dia muda entre as fases"`

---

### Tarefa 5: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.** Na Estrutura, acrescente:
  - `scripts/arena/posto_kit.gd` → peças do posto, separadas dos modelos do Sketchfab
  - `scripts/arena/day_cycle.gd` → as 7 horas do dia
  - `assets/models/posto/` → modelos do posto (Sketchfab; licenças no CREDITS.txt)
- [ ] **Passo 2: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`.
- [ ] **Passo 3: Rodar o `tools/hud_shots.gd`** (1600×900) e conferir que o HUD continua legível na hora 1, a mais clara.
- [ ] **Passo 4: Jogo de verdade, rápido.** Rode o `tools/playtest.gd` do jeito que o topo dele explica e confira que não aparece erro no console.
- [ ] **Passo 5: Commit.** `git add LEIA-ME.md` e `git commit -m "Posto: LEIA-ME"`
- [ ] **Passo 6: Lembrar o Lucas da revisão** (obrigatório, pedido dele). Ainda **não** peça para ele jogar. Diga a ele exatamente isto:
  > Terminei a parte 4 (posto avançado e o dia passando), no ramo `posto-dia`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo posto-dia procurando bugs, seguindo o plano planos/2026-12-17-posto-dia-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.
- **Testes do Lucas:**
  - pelo `Jogar.bat`: jogar as fases 1 e 2 e ver o fim de tarde virar pôr do sol na contagem depois da loja
  - pelo `Jogar fase.bat`, abrir a loja da fase 3 e ver as luzes acenderem na contagem
  - nas fases 4 e 6, conferir que a noite está boa e que os infectados continuam visíveis
  - andar em volta das 4 peças do posto, se proteger atrás delas e conferir que os infectados não ficam presos nelas
  - pegar uma caixa de munição nova, que cai dos infectados, e ver se o brilho continua o mesmo
- **Perguntas:**
  - As peças do posto estão boas?
  - As horas estão bonitas?
  - Algum ponto da arena ficou apertado?
  - **A lanterna deve acompanhar o escuro?** Ou seja, acender ao anoitecer e apagar de dia. Hoje ela fica sempre acesa. Essa é a sugestão do Opus que ainda está sem resposta.
- **Ajustes:**
  - **peças e lugares:** só na `ArenaLayout` e no `PostoKit.PIECES`
  - **cores das horas:** só no `DayCycle.HOURS` (a linha 4 fica)
  - depois de mexer, rode `test_arena_obstacles.gd`, `test_arena_navigation.gd` e `test_day_cycle.gd`
  - commit com `git commit -m "Posto: ajuste depois de jogar"`
- **Quando ele aprovar:** a próxima parte é o zumbi realista (plano 5): `planos/2026-12-17-zumbi-realista-plano.md`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-zumbi-realista-plano.md". A ordem completa está em "Ordem dos planos", no desenho.

## Mudança pedida pelo Lucas em 17/12 (depois das fotos da Tarefa 2)

- A caminhonete e o container voltaram aos lugares de antes. A barreira de concreto foi para (9, −9) e a pilha de caixotes para (−8, 9). São **6 obstáculos** (4 altos, 2 baixos), em vez dos 4 da tabela acima.
- A caminhonete foi repintada em **camuflado preto**, com o desenho da farda (`assets/models/arena/Vehicle_Pickup.glb`). O helicóptero também: o plano 9 usa `saidas/resgate/helicoptero/uh1y_preto.glb`, no lugar do azul. Os scripts estão em `saidas/posto/_como_foi_feito/`.
- `test_arena_navigation.gd`: o teste da horda atrás da caminhonete voltou a ser o de antes; entrou a checagem de que ninguém fica preso na barreira e nos caixotes.
