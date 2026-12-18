# Os túneis nos muros — Plano de implementação (plano 8 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** um túnel em cada muro da arena, e os infectados normais nascendo no chão perto deles, sempre fora da tela.
- **a boca:** um portal de concreto colado no muro, com uma escada descendo num poço aberto até a porta, lá embaixo
- **os efeitos:** grade arrebentada, luz amarela que falha, fungo verde, esporos e névoa saindo, e um gemido com eco quando nasce alguém perto
- **o nascer:** quem joga entende de onde a horda vem, e ninguém aparece do nada na tela

**Arquitetura:**
- **`ArenaLayout`** ganha a tabela `TUNNELS` e as medidas da boca. A conta de "bloqueado" (`is_blocked`) passa a contar as bocas, então o nascer, o mato, as nuvens do Rei e a chegada do Abominação já ficam longe delas.
- **`TunnelMouth`** (um por túnel) monta a boca:
  - o modelo pronto do Opus
  - a colisão: um painel alto e um poço baixo
  - as duas luzes, com a falha numa peça reaproveitada da luz do poste (`LampFlicker`)
  - o fungo, os esporos e a névoa (as mesmas partículas do `SporeFog` do Rei, mais fracas)
  - o gemido, no máximo um a cada 4 s
- **`ArenaGround`** abre o buraco do poço no desenho do chão.
- **`SpawnPicker`** escolhe onde cada infectado nasce:
  - perto da boca de um túnel, com mais chance para os túneis mais perto do soldado
  - sempre fora da tela e a pelo menos 13 m do soldado
  - o `main` usa ele no lugar do sorteio de hoje

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`. Os testes que dizem `--fixed-fps 60` levam essa opção.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Fotos e o `stress_test.gd` precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"Túneis nos muros (plano 8)"**. Leia a seção inteira antes de começar.
- O modelo aprovado: `C:\Zombie\saidas\tuneis\boca_tunel.glb`, com as medidas no `LEIA-ME.txt` e as fotos em `fotos\` da mesma pasta.

## Estado atual e como continuar
- **Este plano só começa depois do plano 7 (o Rei dos Esporos)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- **Pedido do Lucas (17/12): o jogo passa a usar DirectX 12 no Windows**, antes dos túneis. É a **Tarefa 0b**. Na sua placa (GTX 1060), o Vulkan, que o jogo usa hoje, borra a tela quando várias explosões aparecem juntas, e o DirectX 12 não borra. O porquê e as medidas estão no desenho, seção "O bombardeio, em detalhe", itens "Vulkan × DirectX 12" e "Desempenho".
- **Ramo:** crie o ramo `tuneis` a partir do `rei-dos-esporos`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- **Commits:** faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - **do plano 4:**
    - `ArenaLighting.set_hour(phase)`: a fase 1 é de dia, e a fase 6 é a noite fechada
    - `ArenaLayout.OBSTACLES` e `BARRICADE` com as peças do posto
    - os 8 pontos de nascimento do `test_arena_navigation.gd`
    - `tools/stress_test.gd`
  - **do plano 6:**
    - `BossScreen.on_screen(cam, pos, margin)` e `Fx.soft_texture()`
    - `ArenaGround.material` e o `instance uniform bool rest_xz`
  - **do plano 7:**
    - `main._make_zombie(pos)` e `main.spawn_extra(pos)`
    - `SporeFog` (os fiapos e os esporos) e `HudStyle.SPORE`
    - `ReiDosEsporos.pick_cloud_points(center, count, rng)`
- **Arquivos de fora do projeto** (pré-requisitos; a Tarefa 0 confere):
  - **o modelo:** `C:\Zombie\saidas\tuneis\boca_tunel.glb`, 11.308 triângulos, já em metros. Medido pelo Opus no espaço da boca, com a origem no chão, no meio do portal, encostada na face de dentro do muro. O `x` corre ao longo do muro e o `+Z` aponta para dentro da arena:

    | O quê | Medida |
    |---|---|
    | pegada no chão (painel + poço) | `x` de −1,56 a 1,56; `z` de 0 a 3,45 |
    | painel colado no muro | `z` de 0 a 0,38 (com a capa), até 1,44 m de altura |
    | poço aberto | `x` de −1,1 a 1,1; `z` de 0,3 a 3,3; muretas com 0,7 m de altura |
    | porta lá embaixo | 1,8 m × 1,95 m, de y = −2,0 a −0,05 |
    | corredor | vai até `z` = −4,5 (embaixo do muro e do chão de fora), com o teto em y = −0,04 |
    | ponto `PontoLuzEntrada` | (0; 0,55; 0,6): a lâmpada com grade, em cima da porta |
    | ponto `PontoLuzCorredor` | (0,6; −0,4; −2,4): a lâmpada do corredor |

    - **nós:** `Painel`, `Muretas`, `Poco`, `Escada`, `Corredor`, `Fundo`, `Faixa`, `Grade`, `PortaAberta`, `PortaCaida`, `Lampada`, `LampadaCorredor`, `Fungo`, `Entulho`, `PontoLuzEntrada` e `PontoLuzCorredor`
    - **materiais:** `Concreto`, `Degrau`, `Metal`, `Faixa`, `FungoBrilho` (brilha), `Escuro` e `LuzLampada` (brilha). As texturas já vão dentro do `.glb`.
    - o entulho passa até 0,85 m na frente da pegada, no chão: é enfeite, sem colisão
  - **os 4 gemidos** em `C:\Zombie\saidas\sons\tuneis\`: `tunnel_groan_1.ogg` a `tunnel_groan_4.ogg`, de 3,4 a 4,0 s, feitos pelo Opus a partir dos `groan_1` a `groan_4` do jogo
  - **o Lucas aprovou** o modelo (as fotos) e os gemidos em 17/12
- **Paradas para o Lucas** (pare, mostre e espere o "ok"):
  - na Tarefa 0, se faltar algum arquivo
  - na Tarefa 0b, se o jogo não abrir com DirectX 12, ou se ele ficar abaixo de 80% dos quadros por segundo do Vulkan
  - na Tarefa 4, para aprovar as fotos tiradas no jogo (só olhar, sem jogar)
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - onde ficam os túneis e as medidas da boca: só no `ArenaLayout` (`TUNNELS` e `TUNNEL_*`)
    - luzes, falha, fungo, partículas e gemido da boca: só no `TunnelMouth`
    - a regra de onde o infectado nasce: só no `SpawnPicker`
    - "bloqueado" (obstáculo ou boca): só no `ArenaLayout.is_blocked`
    - ninguém escreve `if id == "tunel_norte"`: os 4 túneis passam pelo mesmo código
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo. Os shaders ficam em `const` dentro do `.gd`, como no `arena_ground.gd`.
  - **Nada de código morto:** nada de `print` esquecido nem de função que ninguém chama. O `_pick_spawn_point` de hoje sai.
  - **Sem cópia:**
    - a falha da lâmpada é uma peça só (`LampFlicker`), usada pelo poste e pelo túnel
    - os fiapos e os esporos saem das mesmas funções do `SporeFog`, usadas pelo Rei e pelo túnel
    - a criação de um infectado continua sendo o `main._make_zombie`
- **O resto não muda:**
  - o muro, os obstáculos, os postes, as luzes do meio e a hora do dia
  - quantos infectados nascem e o ritmo
  - a chegada dos bosses, e os extras do Rei nascendo perto dele
  - os testes dos planos anteriores continuam passando. Neles só pode mudar o que este plano diz (os pontos do meio dos muros de cima e de baixo no `test_arena_navigation.gd`, e contas de quantos corpos ou nós a arena tem).
  - **a barricada do plano 4** (o desenho manda): peça em cima do muro, ao lado ou acima da boca, fica natural. Ela fica no meio da largura do muro, e o painel fica na face de dentro, então as duas não se tocam.
- **Nenhum texto novo na tela.**
- **Fora deste plano:**
  - infectado saindo de dentro do túnel, entrar no túnel e abrir ou fechar a grade
  - o resgate de helicóptero (plano 9) e o menu principal
- **Conta como falha, mesmo se "funcionar"** (do desenho):
  - **o nascer:**
    - um infectado aparecendo do nada na tela, ou nascendo a menos de 13 m do soldado
    - um infectado nascendo dentro da boca, no poço ou fora da arena
    - os bosses ou os extras do Rei mudando de jeito de nascer
  - **a boca:**
    - tiro batendo no ar em cima do poço, ou atravessando o painel
    - granada caindo na escada ou sumindo no chão
    - infectado preso na quina da boca
    - mato, flor ou enfeite em cima da boca, ou peça da barricada atravessando o painel
    - o chão piscando em cima do poço, ou o chão de fora piscando em cima do corredor
  - **os efeitos:**
    - as luzes do túnel apagando de tarde, quando os postes apagam
    - um coro de gemidos: mais de um a cada 4 s por túnel
  - **o peso:** a média de quadros do `stress_test.gd` caindo mais de 5%, comparada com a medida **com DirectX 12** da Tarefa 0b
  - **o DirectX 12:** o jogo abrindo com Vulkan no PC do Lucas, ou qualquer mudança no visual além da troca (o modo de desenhar continua o Forward+, e o MSAA continua 2x)

## Review Focus
Cinco casos que o desenho não descreve e que mais podem pegar quem joga. Cada um ganhou um teste na tarefa dona do código.
1. **O soldado parado na boca de um túnel, ou andando junto do muro perto dela:** ninguém aparece na tela nem a menos de 13 m. Aquele túnel fica de fora e a horda vem dos outros. Coberto pela Tarefa 3 (`test_tunnel_game.gd`, "parado na boca").
2. **Granada jogada dentro do poço:** fica em cima do poço, na altura das muretas, e explode normal. Não cai na escada nem atravessa o chão. Coberto pela Tarefa 2 (`test_tunnel_mouth.gd`, "granada no poço").
3. **Infectado correndo atrás do soldado pela frente de uma boca:** contorna a boca e não fica preso na quina. Coberto pela Tarefa 2 (`test_arena_navigation.gd`, "contorno") e pela Tarefa 3 (`test_tunnel_game.gd`, "contorna a boca").
4. **Esc durante a espera do gemido ou a falha da lâmpada:** tudo congela, e a espera de 4 s conta só tempo de jogo. Coberto pela Tarefa 2 (`test_tunnel_mouth.gd`, "pausa").
5. **Granada mata um infectado do lado da boca:** a metade rastejando para na beira e não rasteja por cima do buraco. Coberto pela Tarefa 3 (`test_tunnel_game.gd`, "rastejando").

---

### Tarefa 0: Ramo, arquivos e plano

**Arquivos:**
- Commit: `planos/2026-12-17-tuneis-plano.md`, `planos/2026-12-17-rei-dos-esporos-plano.md` e `planos/2026-12-16-campanha-fases-design.md`

- [ ] **Passo 1: Conferir os arquivos de fora.** Existem:
  - `C:\Zombie\saidas\tuneis\boca_tunel.glb` e o `LEIA-ME.txt` da mesma pasta
  - os 4 `tunnel_groan_*.ogg` de `C:\Zombie\saidas\sons\tuneis\`

  **Se faltar algo, pare e avise o Lucas.**
- [ ] **Passo 2: Criar o ramo.** `git checkout rei-dos-esporos` e `git checkout -b tuneis`.
- [ ] **Passo 3: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`. Se algum falhar, pare: o ramo de partida precisa estar limpo.
- [ ] **Passo 4: Medir o jogo de hoje, ainda com Vulkan.** Rode o `tools/stress_test.gd` **duas vezes**, com janela e **sem o limite da tela**, para a medida não parar em 60:
  ```bash
  "<godot console>" --path . --disable-vsync -s res://tools/stress_test.gd -- "C:/Zombie/saidas/tuneis/stress_vulkan_1.txt"
  "<godot console>" --path . --disable-vsync -s res://tools/stress_test.gd -- "C:/Zombie/saidas/tuneis/stress_vulkan_2.txt"
  ```
  - **No console** (não no `.txt`), a linha logo depois de `Godot Engine v4.7.2...` tem que dizer `Vulkan ... - Forward+ - ...`.
  - Anote como **"Vulkan"** a média do `fps_media` das duas rodadas, e o menor `fps_min`. Os dois entram na Tarefa 0b. Neste PC, duas rodadas iguais já variam uns 5%; por isso cada medida deste plano usa mais de uma rodada.
  - Todas as medidas deste plano usam esse mesmo comando, mudando só o nome do arquivo.
- [ ] **Passo 5: Commit.**
```bash
git add planos/2026-12-17-tuneis-plano.md planos/2026-12-17-rei-dos-esporos-plano.md planos/2026-12-16-campanha-fases-design.md
git commit -m "Túneis: plano 8 e desenho"
```

---

### Tarefa 0b: DirectX 12 no Windows (pedido do Lucas)

**Arquivos:**
- Modificar: `project.godot` (uma linha, na seção `[rendering]`)
- Criar: `tools/tests/test_render_driver.gd`

**Interfaces:**
- Não usa nem cria nada para as outras tarefas, só a medida **"DirectX 12"** do Passo 6, que a Tarefa 4 usa.

- [ ] **Passo 1: Escrever o teste que falha.** `tools/tests/test_render_driver.gd`:
```gdscript
extends "res://tools/tests/test_base.gd"
## Testa os gráficos: no Windows o jogo usa DirectX 12 (pedido do Lucas, 17/12), com as trocas automáticas ligadas e o resto igual.

const RD := "rendering/rendering_device/"

func _initialize() -> void:
	check(ProjectSettings.get_setting(RD + "driver.windows") == "d3d12", "no Windows o jogo usa DirectX 12")
	check(ProjectSettings.get_setting(RD + "fallback_to_vulkan") == true, "PC sem DirectX 12 abre com Vulkan")
	check(ProjectSettings.get_setting(RD + "fallback_to_opengl3") == true, "PC sem DirectX 12 e sem Vulkan abre no modo Compatibilidade")
	check(ProjectSettings.get_setting("application/config/features").has("Forward Plus"), "o modo de desenhar continua o Forward+")
	check(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") == 2, "o MSAA continua 2x")
	finish()
```
- [ ] **Passo 2: Rodar e ver falhar.** `"<godot console>" --headless --path . -s res://tools/tests/test_render_driver.gd`. Esperado: `FALHOU: no Windows o jogo usa DirectX 12` e `FALHAS: 1 de 5 verificações`.
- [ ] **Passo 3: Trocar.** No `project.godot`, na seção `[rendering]`, logo abaixo de `anti_aliasing/quality/msaa_3d=2`, ponha só esta linha:
  ```
  rendering_device/driver.windows="d3d12"
  ```
  - Não escreva `fallback_to_vulkan` nem `fallback_to_opengl3`: as duas trocas automáticas já vêm ligadas, e o teste confere.
  - Nada mais muda no `project.godot`.
  - O Opus já testou a linha e o teste no Godot 4.7.2 do PC do Lucas: com ela o teste dá `OK`, sem ela dá a falha do Passo 2, e o jogo abre com `D3D12 12_0 - Forward+`.
- [ ] **Passo 4: Rodar os testes.** O `test_render_driver.gd` dá `OK: 5 verificações`. Depois rode todos os de `tools/tests/`, com `--fixed-fps 60` nos que pedem: todos `OK`.
- [ ] **Passo 5: Medir com DirectX 12.** Rode o `stress_test.gd` **três vezes**, com o comando da Tarefa 0 e a saída em `C:/Zombie/saidas/tuneis/stress_dx12_1.txt`, `_2.txt` e `_3.txt`. A primeira não vale: nela o DirectX 12 ainda prepara os desenhos e pode engasgar.
  - **No console** (não no `.txt`), a linha logo depois de `Godot Engine v4.7.2...` tem que dizer `D3D12 12_0 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce GTX 1060 5GB`. **Se disser Vulkan, pare:** a troca não pegou.
- [ ] **Passo 6: Comparar com a medida "Vulkan" da Tarefa 0.**
  - **Esperado:** o DirectX 12 um pouco abaixo. Na cena do bombardeio, o Opus mediu uns 13% a menos com a arena calma e um empate na hora pesada.
  - Faça a média do `fps_media` das rodadas 2 e 3 e pegue o menor `fps_min` das duas.
  - **Se essa média ficar abaixo de 80% da média "Vulkan", PARE:** mostre os números ao Lucas e espere ele decidir.
  - Se não, anote os dois como **"DirectX 12"**. Essa é a medida que a Tarefa 4 usa para a regra dos 5%.
- [ ] **Passo 7: Commit.**
```bash
git add project.godot tools/tests/test_render_driver.gd*
git commit -m "Jogo usa DirectX 12 no Windows (pedido do Lucas)"
```

---

### Tarefa 1: A tabela dos túneis e o "bloqueado"

**Arquivos:**
- Modificar: `scripts/arena/arena_layout.gd` e `scripts/arena/arena_vegetation.gd`
- Teste: criar `tools/tests/test_tunnels_layout.gd`; acrescentar no `tools/tests/test_arena_vegetation.gd`

**Interfaces:**
- **Produz, no `ArenaLayout`:**
  - `const TUNNEL_MODEL := "res://assets/models/tuneis/boca_tunel.glb"`
  - `const TUNNELS: Array[Dictionary]`, uma linha por muro. `"pos"` é o meio da boca, no chão, na face de dentro do muro. `"rot_y"` vira o `+Z` do modelo para dentro da arena:

    | id | pos | rot_y |
    |---|---|---|
    | `tunel_norte` | (0, 0, −28) | 0 |
    | `tunel_sul` | (0, 0, 28) | 180 |
    | `tunel_oeste` | (−28, 0, 3,5) | 90 |
    | `tunel_leste` | (28, 0, 3,5) | −90 |

  - **as medidas do modelo:**
    - `const TUNNEL_WIDTH := 3.12`
    - `const TUNNEL_DEPTH := 3.45`
    - `const TUNNEL_PANEL_DEPTH := 0.38`
    - `const TUNNEL_PIT_HEIGHT := 0.7`
    - `const TUNNEL_HOLE := Rect2(-1.12, 0.28, 2.24, 3.04)`: o poço no espaço da boca (`x` e `z`), com 2 cm a mais de cada lado, que ficam embaixo das muretas e do painel
  - `static func tunnel_dir(t: Dictionary) -> Vector3`: `Basis(Vector3.UP, deg_to_rad(t["rot_y"])) * Vector3.BACK`, a direção para dentro da arena
  - `static func tunnel_mouth(t: Dictionary) -> Vector3`: o meio da beira da frente, `t["pos"] + tunnel_dir(t) * TUNNEL_DEPTH`
  - `static func tunnel_footprint(t: Dictionary) -> Dictionary`: uma linha no formato de `OBSTACLES`, para o `in_footprint`:
    - `"pos"`: o centro da pegada, `t["pos"] + tunnel_dir(t) * TUNNEL_DEPTH / 2`
    - `"rot_y"`: o da linha
    - `"shape": "box"`
    - `"size": Vector3(TUNNEL_WIDTH, 0, TUNNEL_DEPTH)`
  - `static func tunnel_hole_rect(t: Dictionary) -> Rect2`: o `TUNNEL_HOLE` levado para o `x`/`z` do mundo. Os giros são múltiplos de 90°, então é o retângulo que contém os 4 cantos.
  - `static func in_any_tunnel(pos: Vector3, margin: float) -> bool`: `in_footprint(tunnel_footprint(t), pos, margin)` para algum túnel
  - **`is_blocked(pos, margin)`** passa a ser "dentro de um obstáculo **ou** de uma boca"
  - **`INSIDE_DECOR`:** a pedra `RockPath_Square_Wide` de (−0,8; 0; −24,7) fica dentro da boca do norte e passa para (−0,8; 0; −21,6), 3 m na frente dela, como um caminho de pedras chegando no túnel
- **Produz, no `ArenaVegetation`:**
  - `const TUNNEL_PLANT_MARGIN := 0.3`
  - `wall_positions()` pula as plantas com `ArenaLayout.in_any_tunnel(q, TUNNEL_PLANT_MARGIN)`
  - o `grass_positions()` já fica longe pelo `is_blocked`

- [ ] **Passo 1: Escrever `test_tunnels_layout.gd`** (sem cena, só as tabelas):
  - **Um por muro:** 4 linhas com `id` diferentes. Em cada uma, um dos dois (`|pos.x|` ou `|pos.z|`) é `HALF_SIZE` (± 0,001) e o outro é no máximo `HALF_SIZE − 8`. Os 4 ficam em 4 muros diferentes.
  - **Para dentro:** `tunnel_dir` tem tamanho 1, é perpendicular ao muro (um dos componentes é ±1) e `tunnel_dir(t).dot(-t["pos"]) > 0`.
  - **A boca:** `tunnel_mouth(t)` é `pos + dir × 3,45` (± 0,001).
  - **A pegada.** Chame de `side` o `dir` girado 90° (`Vector3(dir.z, 0, -dir.x)`):
    - dentro: `pos + dir × 0,1`, e `pos + dir × 3,4 + side × 1,5`
    - fora: `pos + dir × 3,5`, e `pos + dir × 1,0 + side × 1,6`
  - **Bloqueado:** `is_blocked(tunnel_footprint(t)["pos"], 0.0)` é verdadeiro. `is_blocked(tunnel_mouth(t) + dir × 1,2, 0.0)` é falso.
  - **O buraco:**
    - `tunnel_hole_rect(t)` contém o `x`/`z` de `pos + dir × 1,8`
    - os 4 cantos dele passam em `in_footprint(tunnel_footprint(t), canto, 0.0)`
  - **Longe do resto:**
    - **obstáculos:** para cada um, a distância (em `x`/`z`) entre o centro da pegada da boca e o do obstáculo é pelo menos `footprint_radius` dos dois somados + 2,0
    - **luzes do meio:** cada `CENTER_LIGHTS` fica a pelo menos `footprint_radius` da boca + `LIGHT_CLEARANCE`
    - **postes:** para cada poste na linha do mesmo muro, a distância ao longo do muro até `pos` é pelo menos `TUNNEL_WIDTH / 2 + 0,5`
    - **cantos (o helicóptero do plano 9):** `tunnel_mouth` fica a pelo menos 12 m de cada um dos 4 pontos (±20, 0, ±20)
  - **Enfeite fora:** nenhuma linha de `INSIDE_DECOR` com `in_any_tunnel(pos, 0.5)`.
- [ ] **Passo 2: Em `test_arena_vegetation.gd`, acrescente:** nenhuma posição de `grass_positions()` nem de `wall_positions()` com `ArenaLayout.in_any_tunnel(p, 0.25)`.
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: falha por `TUNNELS` e as funções não existirem.
- [ ] **Passo 4: Implementar** o que está nas Interfaces.
- [ ] **Passo 5: Rodar** `test_tunnels_layout.gd`, `test_arena_vegetation.gd`, `test_arena_obstacles.gd`, `test_arena_assets.gd` e `test_arena_navigation.gd`. Esperado: os quatro primeiros `OK`.
  - O `test_arena_navigation.gd` pode falhar só nos pontos do meio dos muros de cima e de baixo, que agora caem dentro da boca. Isso se acerta na Tarefa 2.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/arena/arena_layout.gd scripts/arena/arena_vegetation.gd tools/tests/test_tunnels_layout.gd* tools/tests/test_arena_vegetation.gd
git commit -m "Túneis: tabela das bocas e o bloqueado contando elas"
```

---

### Tarefa 2: A boca na arena (`TunnelMouth`, `LampFlicker`, o buraco no chão)

**Arquivos:**
- Criar:
  - `scripts/arena/tunnel_mouth.gd` e `scripts/arena/lamp_flicker.gd`
  - `assets/models/tuneis/boca_tunel.glb`, copiado de `C:\Zombie\saidas\tuneis\boca_tunel.glb`, com as opções de importação padrão. Importe (abra o projeto no Godot ou rode `--headless --import`) e faça commit do `.import`.
- Modificar:
  - `scripts/arena/arena.gd`, `scripts/arena/arena_ground.gd` e `scripts/arena/arena_lighting.gd`
  - `scripts/fx/spore_fog.gd`: só tirar os fiapos e os esporos para funções estáticas
  - `assets/CREDITS.txt`: `- tuneis/boca_tunel.glb : boca do túnel feita pelo Opus (Claude) no Blender, por script, para este jogo (texturas próprias)`
- Teste: criar `tools/tests/test_lamp_flicker.gd` e `tools/tests/test_tunnel_mouth.gd` (`--fixed-fps 60`); acrescentar no `test_arena_ground.gd`, no `test_arena_navigation.gd` e no `test_spore_fx.gd`

**Interfaces:**
- **Consome:** `ArenaLayout.TUNNELS` e as funções `tunnel_*` (Tarefa 1).
- **Produz:**
  - **`class_name LampFlicker extends RefCounted`** (`scripts/arena/lamp_flicker.gd`): a falha da lâmpada, que hoje fica dentro do `ArenaLighting`
    - `func _init(gap_min: float, gap_max: float, burst_min: float, burst_max: float, low_max: float) -> void`
    - `func step(delta: float) -> float`: devolve 1,0 com a lâmpada acesa. Durante uma falha, devolve um valor sorteado de 0 a `low_max`, o mesmo a falha toda.
      - a primeira falha vem depois de um sorteio entre `gap_min` e `gap_max`
      - cada falha dura um sorteio entre `burst_min` e `burst_max`
      - a próxima vem depois de outro sorteio entre `gap_min` e `gap_max`
      - é a conta que o `ArenaLighting._process` faz hoje, sem mudar nada
    - `var failures: int`: quantas falhas já começaram
  - **`ArenaLighting`:** o poste que falha usa um `LampFlicker` com as `FLICKER_*` de hoje, no lugar da conta própria. O que se vê não muda, e o `test_arena_lighting.gd` continua igual.
  - **`SporeFog`:**
    - `static func wisp_emitter(amount: int, alpha_scale := 1.0) -> CPUParticles3D`
    - `static func spore_emitter(amount: int, alpha_scale := 1.0) -> CPUParticles3D`
    - devolvem os fiapos e os esporos que a névoa do Rei já usa: a mesma textura, o mesmo material, a mesma cor e o mesmo tamanho, com `local_coords = false`
    - `alpha_scale` multiplica o alfa da `color` das partículas
    - quem chama escolhe de onde elas saem (a forma), a direção, a velocidade e a vida
    - o `SporeFog` passa a montar as partículas dele com estas duas, com `alpha_scale = 1.0`, e continua escolhendo a forma, a direção e o resto como hoje. O Rei não muda nada.
  - **`class_name TunnelMouth extends Node3D`** (`scripts/arena/tunnel_mouth.gd`):
    - **nomes no modelo:** `const ENTRANCE_POINT := "PontoLuzEntrada"`, `DEEP_POINT := "PontoLuzCorredor"`, `BULB_NODE := "Lampada"`, `BULB_MATERIAL := "LuzLampada"`, `FUNGUS_NODE := "Fungo"` e `NO_SHADOW_NODES := ["Fungo", "Entulho"]`
    - **luzes:**
      - `const LIGHT_COLOR := Color(1.0, 0.70, 0.36)`
      - `const ENTRANCE_ENERGY := 1.4` e `ENTRANCE_RANGE := 4.0`
      - `const DEEP_ENERGY := 1.2` e `DEEP_RANGE := 3.5`
    - **falha (só a lâmpada da entrada):** `const FLICKER_GAP_MIN := 3.0`, `FLICKER_GAP_MAX := 9.0`, `FLICKER_BURST_MIN := 0.06`, `FLICKER_BURST_MAX := 0.4` e `FLICKER_LOW_MAX := 0.25`
    - **fungo:** `const FUNGUS_GLOW := 1.0`, que multiplica o brilho do fungo do modelo
    - **névoa:** `const MIST_AMOUNT := 8`, `MIST_POS := Vector3(0, -1.6, 0.9)`, `MIST_BOX := Vector3(0.8, 0.3, 0.5)`, `MIST_DIR := Vector3(0, 0.6, 1.0)`, `MIST_SPEED_MIN := 0.3`, `MIST_SPEED_MAX := 0.5`, `MIST_LIFETIME := 6.0` e `MIST_ALPHA := 0.5`
    - **esporos:** `const SPORE_AMOUNT := 12`, `SPORE_POS := Vector3(0, -1.0, 1.8)`, `SPORE_BOX := Vector3(1.0, 0.9, 1.4)`, `SPORE_SPEED_MIN := 0.1`, `SPORE_SPEED_MAX := 0.25`, `SPORE_LIFETIME := 6.0` e `SPORE_ALPHA := 0.6`
    - **gemido:** `const GROAN_SOUND := "tunnel_groan"`, `GROAN_GAP := 4.0`, `GROAN_DB := -8.0` e `GROAN_POINT := Vector3(0, -1.0, 0.6)`, na porta, lá embaixo
    - `var row: Dictionary`, `var body: StaticBody3D`, `var entrance_light: OmniLight3D` e `var deep_light: OmniLight3D`
    - `func setup(p_row: Dictionary) -> void`: posição e giro da linha, e monta o resto (veja "Como fica")
    - `func try_groan(sfx: Node) -> bool`: toca `GROAN_SOUND` com `sfx.play_at(GROAN_SOUND, groan_position(), GROAN_DB)` se já passaram `GROAN_GAP` s **de jogo** desde o último gemido (ou se nunca gemeu). Devolve se tocou.
    - `func groan_position() -> Vector3`: o `GROAN_POINT` no mundo
    - `func flicker_factor() -> float`: o último valor do `LampFlicker` (1,0 aceso)
  - **`Arena`:**
    - `var tunnels: Array[TunnelMouth] = []`
    - `func _build_tunnels() -> void`: um `TunnelMouth` por linha de `ArenaLayout.TUNNELS`, com `name = row["id"]`
    - o `build()` chama ela depois do mato e **antes** do `navigation.bake_now()`, para o mapa dos caminhos desviar das bocas
  - **`ArenaGround`:**
    - `const MAX_HOLES := 4`
    - no `SHADER`: `uniform vec4 holes[%MAXH%];` e `uniform int hole_count;`, com cada buraco como (`x` mínimo, `z` mínimo, `x` máximo, `z` máximo)
    - no começo do `fragment()`, só com `rest_xz` desligado: se `wpos.xz` está dentro de algum buraco, `discard`
    - o `build()` enche os buracos com `ArenaLayout.tunnel_hole_rect(t)` de cada túnel
- **Como fica** (o desenho manda; aqui estão as decisões de código):
  - **o modelo:** uma instância do `ArenaLayout.TUNNEL_MODEL`, filha do `TunnelMouth`, sem mudar a posição
  - **a colisão:** um `StaticBody3D` com `collision_layer = Arena.WALL_COLLISION_LAYER`, `collision_mask = 0` e `set_meta("surface", "stone")` (o tiro faz poeira e lascas), com duas caixas no espaço da boca:
    - **o painel:** tamanho `(TUNNEL_WIDTH, WALL_HEIGHT + Arena.WALL_COLLISION_EXTRA_HEIGHT, TUNNEL_PANEL_DEPTH)`, com o pé no chão e encostado no muro. Segura tiro e granada, como o muro.
    - **o poço:** tamanho `(TUNNEL_WIDTH, TUNNEL_PIT_HEIGHT, TUNNEL_DEPTH − TUNNEL_PANEL_DEPTH)`, com o pé no chão, do painel até a beira da frente
      - é um obstáculo baixo: o tiro sai a 1,35 m e passa por cima
      - segura o soldado, os infectados e a granada
  - **as luzes:** `OmniLight3D` nos pontos `ENTRANCE_POINT` e `DEEP_POINT` do modelo, com `LIGHT_COLOR`, as energias e os alcances acima, atenuação 1,0 e **sem sombra**
    - ficam acesas sempre, de dia e de noite: não dependem do `ArenaLighting`
    - **a lâmpada da entrada falha:** no `_process`, `entrance_light.light_energy = ENTRANCE_ENERGY × flicker`
      - a superfície `BULB_MATERIAL` do nó `BULB_NODE` ganha uma cópia própria do material, uma por boca
      - o `emission_energy_multiplier` da cópia é o do modelo × `flicker`, para a lâmpada apagar junto
    - a do corredor não falha
  - **o fungo:** o nó `FUNGUS_NODE` ganha uma cópia própria do material, com o `emission_energy_multiplier` do modelo × `FUNGUS_GLOW`
  - **sem sombra:** os nós de `NO_SHADOW_NODES` ficam com `cast_shadow` desligado
  - **as partículas** (filhas do `TunnelMouth`, posicionadas antes de entrar na cena, sem sombra):
    - **`"Nevoa"`:** `SporeFog.wisp_emitter(MIST_AMOUNT, MIST_ALPHA)` em `MIST_POS`, saindo de uma caixa (`emission_box_extents = MIST_BOX`), com `direction = MIST_DIR.normalized()`, as velocidades e a vida acima e `preprocess` igual à vida
      - sai do pé da escada, sobe pelo poço e se desfaz na frente da boca
    - **`"Esporos"`:** `SporeFog.spore_emitter(SPORE_AMOUNT, SPORE_ALPHA)` em `SPORE_POS`, saindo de uma caixa (`emission_box_extents = SPORE_BOX`), subindo devagar (`direction = Vector3.UP`), com as velocidades e a vida acima e `preprocess` igual à vida
  - **pausa:** a espera do gemido e a falha andam no `_process` do `TunnelMouth`, que fica dentro do `world` pausável. Com o Esc, param.

- [ ] **Passo 1: Escrever `test_lamp_flicker.gd`** (sem cena), com `LampFlicker.new(3.0, 9.0, 0.06, 0.4, 0.25)` e `step(1.0 / 60.0)` por 600 s de passos:
  - nenhuma falha antes de 3,0 s
  - `failures` entre 50 e 210
  - fora das falhas, sempre 1,0; dentro, sempre de 0 a 0,25
  - cada falha dura de 0,06 a 0,4 s (± 1 passo)
- [ ] **Passo 2: Escrever `test_tunnel_mouth.gd`** (`--fixed-fps 60`, cena do jogo, `start_phase(1)` com `pending = 0`):
  - **Montada:**
    - `main.arena.tunnels.size() == 4`
    - cada um está na `pos` e no `rot_y` da sua linha (± 0,001)
    - tem o nó `Painel` e os pontos `PontoLuzEntrada` e `PontoLuzCorredor`
  - **Colisão:**
    - `body.collision_layer == 1`, com a marca `"surface" == "stone"`
    - duas caixas, de `(3,12; 3,4; 0,38)` e `(3,12; 0,7; 3,07)` (± 0,001)
  - **Tiro** (com 2 quadros de física antes). Chame de `side` o `dir` girado 90°:
    - os raios usam máscara 1
    - um raio a 1,35 m de altura, paralelo ao muro, de `pos + dir × 2 − side × 5` a `pos + dir × 2 + side × 5`, **não** bate na boca
    - o mesmo raio a 0,4 m de altura bate no `body` da boca
    - um raio a 1,35 m, de `pos + dir × 6` até `pos − dir × 0,3`, bate primeiro no `body` da boca, a `TUNNEL_PANEL_DEPTH` (± 0,02) do muro
  - **Luzes:**
    - `entrance_light` e `deep_light` ficam nos pontos do modelo (± 0,01), sem sombra, com a cor e os alcances das `const`
    - por 30 s de quadros, `deep_light.light_energy` fica sempre em `DEEP_ENERGY`
  - **Falha.** Por 60 s de quadros:
    - `flicker_factor()` fica abaixo de 0,5 em pelo menos um quadro, e em 1,0 em pelo menos 80% deles
    - em todo quadro, `entrance_light.light_energy == ENTRANCE_ENERGY × flicker_factor()`
    - a lâmpada acompanha: o material da lâmpada de `tunnels[0]` não é o mesmo objeto que o de `tunnels[1]`
  - **Na hora clara:** com `main.arena.lighting.set_hour(1)` (fim de tarde, postes apagados), por 2 s de quadros, `deep_light.light_energy == DEEP_ENERGY`, e `entrance_light` continua acesa fora das falhas.
  - **Sem sombra:** `Fungo` e `Entulho` com `cast_shadow` desligado.
  - **Partículas:** os filhos `Nevoa` e `Esporos` são `CPUParticles3D`, `emitting`, com `local_coords == false` e sem sombra.
  - **Gemido:**
    - o primeiro `try_groan(main.sfx)` devolve `true`, e o sinal `sfx.played` sai com `"tunnel_groan"`
    - logo em seguida, devolve `false`
    - depois de 239 quadros, ainda `false`; depois de 241 quadros (4,0 s), `true`
  - **Pausa (Review Focus 4):**
    - logo depois de um gemido, com `get_tree().paused = true` por 300 quadros, o `try_groan` continua `false`
    - o `flicker_factor()` não muda nesses quadros
    - com o jogo de volta, o gemido volta a sair 4,0 s de jogo depois do último
  - **Granada no poço (Review Focus 2):**
    - `main.spawn_grenade(pos + dir × 1,9 + Vector3(0, 3, 0), Vector3.ZERO)` no túnel do norte
    - em todo quadro de física até ela explodir, a altura dela é pelo menos `TUNNEL_PIT_HEIGHT − 0,1`
    - ela explode em até `FUSE + 0,5` s
- [ ] **Passo 3: Acrescentar nos testes que já existem:**
  - **`test_arena_ground.gd`:**
    - `hole_count == 4`
    - cada `holes[i]` é o `tunnel_hole_rect` do túnel `i` (± 0,001)
    - o código do shader tem `discard`, e `MAX_HOLES >= ArenaLayout.TUNNELS.size()`
  - **`test_arena_navigation.gd`:**
    - nos 8 pontos de nascimento do plano 4, os do meio dos muros de cima e de baixo passam para `z = ±(HALF_SIZE − TUNNEL_DEPTH − 1,5)`, que é ±23,05: os de hoje caem dentro da boca
    - **até o centro:** para cada túnel, o caminho de `tunnel_mouth(t) + dir × 3` até o centro do mapa existe e mede menos de 1,6 vez a reta
    - **contorno (Review Focus 3):** para cada túnel, o caminho de `pos + dir × 2 − side × 4` até `pos + dir × 2 + side × 4`:
      - existe
      - nenhum ponto dele passa em `in_any_tunnel(p, 0.0)`
      - mede menos de 15 m
  - **`test_spore_fx.gd`:**
    - `SporeFog.wisp_emitter(8, 0.5)` tem `amount == 8` e `local_coords == false`
    - `wisp_emitter(8, 0.5).color.a` é a metade de `wisp_emitter(8, 1.0).color.a` (± 0,001)
    - o mesmo para `spore_emitter`
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar.**
- [ ] **Passo 6: Rodar** `test_lamp_flicker.gd`, `test_tunnel_mouth.gd`, `test_arena_ground.gd`, `test_arena_navigation.gd`, `test_arena_lighting.gd`, `test_arena_assets.gd`, `test_arena_base.gd`, `test_spore_fx.gd`, `test_rei.gd` e `test_ground_break.gd`. Esperado: todos `OK`.
  - Se algum teste conta quantos corpos ou nós a arena tem, some os 4 túneis. Não mude nenhuma outra verificação.
- [ ] **Passo 7: Commit.**
```bash
git add assets/models/tuneis assets/CREDITS.txt scripts/arena/tunnel_mouth.gd* scripts/arena/lamp_flicker.gd* scripts/arena/arena.gd scripts/arena/arena_ground.gd scripts/arena/arena_lighting.gd scripts/fx/spore_fog.gd tools/tests/test_lamp_flicker.gd* tools/tests/test_tunnel_mouth.gd* tools/tests/test_arena_ground.gd tools/tests/test_arena_navigation.gd tools/tests/test_spore_fx.gd
git commit -m "Túneis: a boca na arena, com colisão, luzes, fungo, esporos e o buraco no chão"
```

---

### Tarefa 3: Nascer perto dos túneis, o gemido e a metade rastejando

**Arquivos:**
- Criar:
  - `scripts/spawn_picker.gd`
  - `assets/sounds/tunnel_groan_1.ogg` a `tunnel_groan_4.ogg`, copiados de `C:\Zombie\saidas\sons\tuneis\`
- Modificar:
  - `scripts/main.gd` e `scripts/zombie.gd` (só o `_crawl`)
  - `assets/CREDITS.txt`: uma linha por arquivo novo, no formato `- tunnel_groan_1.ogg : feito pelo Opus a partir do groan_1.ogg (mesma origem), mais grave, abafado e com eco`, e assim para o 2, o 3 e o 4
  - `tools/tests/test_sound_files.gd`
- Teste: criar `tools/tests/test_spawn_picker.gd` e `tools/tests/test_tunnel_game.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:**
  - `ArenaLayout.TUNNELS`, `tunnel_dir`, `tunnel_mouth`, `in_any_tunnel` e `is_blocked` (Tarefa 1)
  - `Arena.tunnels` e `TunnelMouth.try_groan` (Tarefa 2)
  - `BossScreen.on_screen` (plano 6)
- **Produz:**
  - **`class_name SpawnPicker extends RefCounted`** (`scripts/spawn_picker.gd`):
    - **constantes:**
      - `const MIN_SOLDIER_DISTANCE := 13.0`: o número que hoje está solto no `main`
      - `const RING_MIN := 2.0` e `RING_MAX := 8.0`: a distância da beira da frente da boca
      - `const NEAR_DISTANCE := 8.0`: abaixo disso, a chance do túnel para de crescer
      - `const SPOT_TRIES := 12`: tentativas por túnel
      - `const FALLBACK_TRIES := 40`: tentativas em qualquer lugar fora da tela
      - `const OLD_RULE_TRIES := 30`: a regra de hoje, quando nada fica fora da tela
      - `const SCREEN_SLACK := 0.05`: a folga da borda, em fração da tela
      - `const HEAD_HEIGHT := 1.8`
    - `static func pick(rng: RandomNumberGenerator, soldier: Vector3, is_hidden: Callable) -> Dictionary`: devolve `{"pos": Vector3, "tunnel": int}`, com `tunnel = -1` quando não veio de túnel. `is_hidden.call(p) -> bool` diz se o ponto do chão está fora da tela.
    - `static func hidden(cam: Camera3D, p: Vector3) -> bool`: verdadeiro se os pés (`p`) e a cabeça (`p + Vector3(0, HEAD_HEIGHT, 0)`) passam em `not BossScreen.on_screen(cam, q, -SCREEN_SLACK)`. A margem negativa aumenta a tela para fora, então a folga fica do lado de fora da borda.
    - `static func tunnel_weight(soldier: Vector3, t: Dictionary) -> float`: `1 / maxf(d, NEAR_DISTANCE)²`, com `d` a distância em `x`/`z` do soldado até `tunnel_mouth(t)`
    - `static func ring_point(t: Dictionary, rng: RandomNumberGenerator) -> Vector3`:
      - ângulo: o de `tunnel_dir(t)` mais um sorteio de −90° a 90°
      - raio: `sqrt(rng.randf_range(RING_MIN², RING_MAX²))`, para espalhar por igual na área
      - o ponto é `tunnel_mouth(t)` + essa direção × esse raio, com `y = 0`
    - `static func spot_ok(p: Vector3, soldier: Vector3, is_hidden: Callable) -> bool`, que exige tudo isto:
      - dentro de `HALF_SIZE − SPAWN_WALL_MARGIN` nos dois eixos
      - `not ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN)`
      - pelo menos `MIN_SOLDIER_DISTANCE` do soldado, em `x`/`z`
      - `is_hidden.call(p)`
  - **Como o `pick` escolhe:**
    1. sorteia um túnel com chance proporcional ao `tunnel_weight`, entre os que ainda não foram descartados
    2. tenta `SPOT_TRIES` pontos `ring_point` dele; o primeiro que passa em `spot_ok` sai, com o índice do túnel
    3. se nenhum passar, descarta o túnel e volta ao 1
    4. sem túnel que sirva: até `FALLBACK_TRIES` pontos sorteados em qualquer lugar da arena (dentro de `HALF_SIZE − SPAWN_WALL_MARGIN`). O primeiro que passa em `spot_ok` sai, com `tunnel = -1`.
    5. sem nada fora da tela: a regra de hoje (`OLD_RULE_TRIES` sorteios, o primeiro a `MIN_SOLDIER_DISTANCE` e fora dos obstáculos; senão, o último), com `tunnel = -1`
  - **`main`:**
    - `var _spawn_rng := RandomNumberGenerator.new()`, com `randomize()` no `_ready`
    - `func _is_hidden(p: Vector3) -> bool`: `SpawnPicker.hidden(cam, p)`
    - **`_spawn_zombie()`:**
      - pega o ponto com `SpawnPicker.pick(_spawn_rng, player.global_position, _is_hidden)`
      - cria o infectado com `_make_zombie` e liga o `killed` ao `_on_zombie_killed`, como no plano 7
      - se `tunnel >= 0`, chama `arena.tunnels[tunnel].try_groan(sfx)`
    - o `_pick_spawn_point()` sai
  - **`Zombie`:**
    - `const CRAWL_TUNNEL_MARGIN := 0.2`
    - no `_crawl`, a metade só anda se o próximo ponto não passa em `ArenaLayout.in_any_tunnel(proximo, CRAWL_TUNNEL_MARGIN)`. Se passa, fica parada na beira, e o resto (o tempo, o afundar e o sumir) segue igual.

- [ ] **Passo 1: Escrever `test_spawn_picker.gd`** (sem cena; `is_hidden` de mentira):
  - **Regras do ponto:** 200 sementes, soldado em (0, 0, 0) e `is_hidden` sempre verdadeiro. Em todas:
    - `tunnel >= 0`
    - `pos` dentro de `HALF_SIZE − SPAWN_WALL_MARGIN` e fora de `is_blocked(pos, SPAWN_OBSTACLE_MARGIN)`
    - a pelo menos 13 m do soldado
    - a distância até `tunnel_mouth` do túnel entre 2 e 8 m
    - `(pos − tunnel_mouth).dot(tunnel_dir) >= −0,001`
  - **Mais chance perto:** soldado em (−20, 0, −20) e `is_hidden` sempre verdadeiro, 2000 sorteios:
    - norte e oeste juntos dão pelo menos 70%
    - sul e leste aparecem, cada um com mais de 2%
  - **No meio:** soldado em (0, 0, 0) e `is_hidden` sempre verdadeiro, 2000 sorteios: cada túnel fica entre 18% e 32%.
  - **Só onde não se vê:** `is_hidden = p.z > 0`, soldado em (0, 0, 0), 300 sorteios:
    - nenhum vem do `tunel_norte`
    - todo `pos.z > 0`
  - **Nenhum túnel serve:** `is_hidden = |p.x| < 15 e |p.z| < 15`, soldado em (25, 0, 25), 20 sementes. Nenhum ponto de anel passa (todos ficam a mais de 16 m do meio). Em todas:
    - `tunnel == -1`
    - `is_hidden(pos)` verdadeiro, a pelo menos 13 m e fora dos obstáculos
  - **Nada fora da tela:** soldado em (0, 0, 0) e `is_hidden` sempre falso, 20 sementes:
    - volta sem travar, com `tunnel == -1`
    - o ponto fica a pelo menos 13 m e fora dos obstáculos
  - **Mesma semente, mesmo ponto.**
  - **Peso:** `tunnel_weight` com o soldado a 4 m da boca é igual ao com o soldado a 8 m; a 16 m é ¼ dele.
- [ ] **Passo 2: Escrever `test_tunnel_game.gd`** (`--fixed-fps 60`, cena do jogo, `start_phase(1)`, soldado parado e sem infectados nascendo sozinhos, com `pending = 0`; espere 60 quadros para a câmera assentar):
  - **Margem negativa:**
    - ache o ponto do chão no pixel (1,02 × largura, metade da altura), com `cam.project_ray_origin` e `cam.project_ray_normal`
    - `BossScreen.on_screen(cam, p)` é falso, e `on_screen(cam, p, -0.05)` é verdadeiro
    - se não for, ajuste o `BossScreen.on_screen` para aceitar margem negativa (a imagem cresce para fora), sem mudar o resultado com margem positiva
  - **Nasce perto de um túnel e fora da tela:** soldado em (0, 0, 0), 40 chamadas de `main._spawn_zombie()`. Cada infectado novo:
    - fica a no máximo 8,01 m da `tunnel_mouth` de algum túnel
    - fica fora de `in_any_tunnel(p, 0.0)` e a pelo menos 13 m do soldado
    - `BossScreen.on_screen(cam, p)` e `on_screen(cam, p + Vector3(0, 1.8, 0))` falsos
  - **Parado na boca (Review Focus 1):**
    - soldado em `tunnel_mouth(norte) + dir × 1,0`; espere 60 quadros para a câmera chegar
    - 40 chamadas de `_spawn_zombie()`: nenhum infectado a menos de 13 m nem na tela, e nenhum a menos de 8 m da boca do norte
  - **Gemido sem coro:**
    - 20 chamadas de `_spawn_zombie()` no mesmo quadro tocam no máximo 4 `"tunnel_groan"` (um por túnel), contando pelo sinal `sfx.played`
    - depois de 4,0 s de jogo, mais uma chamada toca de novo
  - **Rei na boca:** para cada túnel e 20 sementes, nenhum ponto de `ReiDosEsporos.pick_cloud_points(tunnel_mouth(t) + dir × 1,0, 3, rng)` passa em `in_any_tunnel(p, 0.5)`. Os extras nascem nesses pontos.
  - **Contorna a boca (Review Focus 3):**
    - no túnel do oeste, soldado parado em `pos + dir × 2 + side × 4`
    - um infectado `_make_zombie(pos + dir × 2 − side × 4)`
    - depois de subir do chão, em até 20 s de jogo ele chega a 2 m do soldado
    - em nenhum quadro ele passa em `in_any_tunnel(p, 0.0)`
  - **Rastejando (Review Focus 5):**
    - no túnel do norte, soldado parado em `pos + dir × 2 − side × 4`
    - um infectado `_make_zombie(pos + dir × 2 + side × 2,4)`; espere ele terminar de subir (`state` sair de `"rise"`)
    - morto com `explode_damage(hp + 1, side)`: vira a metade rastejando
    - em nenhum quadro, até ela sumir, ela passa em `in_any_tunnel(p, 0.0)`
  - **Horda igual:** os infectados de `_spawn_zombie` continuam fora do grupo `"boss_extras"`, com o `killed` ligado a `_on_zombie_killed`.
- [ ] **Passo 3: Em `test_sound_files.gd`:**
  - `"tunnel_groan": 4` em `MIN_VARIATIONS`
  - cada `tunnel_groan_*.ogg` dura de 3,2 a 4,2 s
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar** e copiar os sons, com os créditos.
- [ ] **Passo 6: Rodar** `test_spawn_picker.gd`, `test_tunnel_game.gd`, `test_sound_files.gd`, `test_sfx.gd`, `test_boss_extras.gd`, `test_phases_game.gd`, `test_rei.gd`, `test_rei_fight.gd`, `test_abominacao.gd` e `test_boss_game.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/spawn_picker.gd* scripts/main.gd scripts/zombie.gd assets/sounds/tunnel_groan_* assets/CREDITS.txt tools/tests/test_spawn_picker.gd* tools/tests/test_tunnel_game.gd* tools/tests/test_sound_files.gd
git commit -m "Túneis: infectados nascem perto das bocas, fora da tela, com o gemido do túnel"
```

---

### Tarefa 4: Fotos para o Lucas (PARADA)

**Arquivos:**
- Criar: `tools/tunel_shots.gd` (com janela, 1600×900, saída em `C:\Zombie\saidas\tuneis\prints\`)

- [ ] **Passo 1: Escrever `tools/tunel_shots.gd`.** Uma foto por cena, com a câmera do jogo:
  - **`norte_dia.png`, `norte_noite.png`, `sul_dia.png`, `sul_noite.png`, `oeste_dia.png`, `oeste_noite.png`, `leste_dia.png` e `leste_noite.png`:**
    - soldado parado em `tunnel_mouth(t) + dir × 2,5`, com a câmera assentada
    - o dia é `set_hour(1)` (fim de tarde, a hora mais clara); a noite é `set_hour(6)`, a noite fechada
    - espere 2 s de quadros para a névoa e os esporos aparecerem
  - **`cima.png`:** a arena inteira de cima, como o `arena_shots.gd` faz, com os 4 túneis
  - **`horda.png`:** de cima, com o soldado no meio, 6 s depois do começo da fase 1, para ver os infectados chegando dos túneis
- [ ] **Passo 2: Rodar e olhar as fotos.** Confira:
  - **as bocas:**
    - nenhum mato, flor ou enfeite em cima de uma boca
    - nada piscando no chão em cima do poço nem do corredor
    - a faixa amarela do muro e o painel sem brigar
  - **as luzes, o fungo e as partículas:**
    - a luz da entrada iluminando o poço
    - o fungo aparecendo fraco
    - a névoa e os esporos saindo devagar, sem tapar a escada
  - **a barricada:** nenhuma peça atravessando o painel. Se alguma atravessar, pare e mostre ao Lucas antes de mexer: o desenho diz que a barricada do plano 4 não muda.

  O que estiver forte ou fraco, ajuste nas `const` do `TunnelMouth` e rode o `test_tunnel_mouth.gd` de novo.
- [ ] **Passo 3: Medir o peso.**
  - rode o `tools/stress_test.gd` **duas vezes**, com o comando da Tarefa 0 e a saída em `C:/Zombie/saidas/tuneis/stress_tuneis_1.txt` e `_2.txt`
  - faça a média do `fps_media` das duas e compare com a medida **"DirectX 12"** da Tarefa 0b
  - se caiu mais de 5%, olhe primeiro as partículas e as luzes do túnel
- [ ] **Passo 4: PARADA.** Mostre as fotos ao Lucas, com as três medidas de quadros por segundo (Vulkan, DirectX 12 e com os túneis), e espere o "ok". O que ele pedir de ajuste visual entra aqui, com os testes da Tarefa 2 rodando de novo.
- [ ] **Passo 5: Commit.**
```bash
git add tools/tunel_shots.gd*
git commit -m "Túneis: fotos das bocas de dia e de noite, de cima e da horda chegando"
```
(Se mudou alguma `const`, ponha o arquivo no mesmo commit.)

---

### Tarefa 5: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.**
  - Na "Estrutura", ponha:
    - em `scripts/arena/`: a boca do túnel e a falha da lâmpada
    - em `scripts/`: quem escolhe onde o infectado nasce
    - em `assets/models/tuneis/`: o modelo da boca
  - Em "Como jogar", diga que os infectados nascem perto dos túneis, fora da tela.
- [ ] **Passo 2: Rodar tudo.**
  - todos os testes de `tools/tests/`, com `--fixed-fps 60` nos que pedem
  - `tools/hud_shots.gd`
  - `tools/playtest.gd`

  Esperado: todos `OK`, e prints sem erro.
- [ ] **Passo 3: Commit.**
```bash
git add LEIA-ME.md
git commit -m "Túneis: LEIA-ME"
```
- [ ] **Passo 4: Lembrar o Lucas da revisão (obrigatório, pedido dele).** Ainda **não** peça para ele jogar. Diga a ele exatamente isto:

> Terminei a parte 8 (os túneis nos muros), no ramo `tuneis`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo tuneis procurando bugs, seguindo o plano planos/2026-12-17-tuneis-plano.md". Depois da revisão, você joga e aprova.

Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.

**Testes do Lucas:**
- **Pela campanha, da fase 1:**
  - ver a horda chegando dos lados dos túneis, em grupos
  - ver que ninguém aparece do nada na tela
- **Perto de um túnel:**
  - ficar parado na boca: a horda vem dos outros
  - andar junto do muro, passando na frente da boca
- **Tiro e granada:**
  - atirar rente ao muro, por cima do poço: o tiro passa
  - atirar no painel: faz poeira e lascas
  - jogar uma granada dentro do poço
- **Os efeitos:**
  - ouvir o gemido com eco quando nascem infectados perto
  - ver a luz da entrada falhando, o fungo, os esporos e a névoa
  - de tarde (fase 1) e na noite fechada (fase 6)
- **Pelo atalho 6b:** o Rei longe da tela chamando extras perto de um túnel: nenhum extra dentro do poço.
- **O DirectX 12:** o jogo com a mesma cara de antes, nas cores, na névoa, nas luzes e nas sombras, e sem faixa amarela nem borrão quando explodem várias granadas perto.

**Perguntas:**
- A horda está chegando rápido o bastante no começo da fase, ou ficou calmo demais? (de 2 a 8 m da boca; mais chance no túnel mais perto)
- O gemido está alto, baixo ou repetindo demais? (no máximo um a cada 4 s por túnel)
- A luz, o fungo, os esporos e a névoa estão bonitos, fracos ou fortes demais?
- O jogo ficou leve?

**Ajustes:**
- **onde nascem:** só nas `const` do `SpawnPicker` (`RING_MIN`, `RING_MAX` e `NEAR_DISTANCE`)
- **luzes, falha, fungo, partículas e gemido:** só nas `const` do `TunnelMouth`
- **depois de cada ajuste:** rode `test_spawn_picker.gd`, `test_tunnel_mouth.gd` e `test_tunnel_game.gd`
- **commit:** `"Túneis: ajuste depois de jogar"`

**Quando ele aprovar:** o próximo é o plano 9, o último: o resgate de helicóptero com a cena final. Ele ainda não está escrito. A subida no helicóptero e o bombardeio já foram aprovados em prévia. Antes de escrever o plano, o Opus faz dentro do Godot, com a arena de verdade, a prévia da cena final inteira, para o Lucas aprovar. Numa conversa nova com o Opus, o Lucas pede: "bora do plano 9, o resgate de helicóptero". A ordem completa está em "Ordem dos planos", no desenho.
