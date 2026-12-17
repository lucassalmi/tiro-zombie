# O Abominação — Plano de implementação (plano 6 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** quando cai o centésimo infectado da fase 3, a terra se abre dentro da tela e sobe **O ABOMINAÇÃO**, um boss de 2,7 m com investida. A fase só fecha quando ele morre.

**Arquitetura:**
- **O boss é um tipo novo** (`Abominacao`), separado do `Zombie`, com o visual próprio (`AbominacaoLook`) e as 8 animações dele do Mixamo.
- **A luta é montada por um nó só** (`BossFight`). Ele escolhe o ponto, abre a terra, solta o boss, enche a munição e avisa o `main` quando o boss morre.
- **A terra se abrindo** (`GroundBreak`) é gerada por código a cada vez. Tem três partes:
  - placas de Voronoi com o mesmo shader do chão
  - um buraco desenhado por shader
  - rachaduras numa textura gerada na hora
- **A campanha ganha o estado `"boss"`**, entre o último kill e a morte do boss.
- **O soldado ganha um empurrão** (`Player.push`).

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`. Os testes que dizem `--fixed-fps 60` levam essa opção.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Fotos precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"O Abominação, o boss da fase 3 (plano 6)"**, com a parte "A terra se abrindo". Leia a seção inteira antes de começar.
- Folha das 8 animações, conferidas pelo Opus no Blender: `C:\Zombie\saidas\zumbi\abominacao_animacoes.png`.

## Estado atual e como continuar
- **Este plano só começa depois do plano 5 (zumbi realista)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- **Ramo:** crie o ramo `abominacao` a partir do `zumbi-realista`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- **Commits:** faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - **do plano 1:**
    - `Campaign` (`on_kill`, `tick`, `done_phase`) e `Phases.TABLE` / `Phases.get_phase(n)`
    - `main.start_phase(n)`, `parse_phase_arg`, `has_phase_arg` e `HudScreens.death_subtitle`
  - **do plano 2:** `Player.give_primary(id)` e a tabela `Weapons`
  - **do plano 3:**
    - os estados `"shop"` e `"break"` e `main._phase_done()` (o antigo `_begin_break`)
    - `main.start_at_shop(n)`, `main.shop`, `Shop.ready_to_open(waited, crawlers)` e `Hud.notify(t, duration)`
  - **do plano 4:** `main.arena.lighting.set_hour(n)` (a fase 3 é "anoitecendo") e os 4 obstáculos do posto em `ArenaLayout.OBSTACLES`
  - **do plano 5:** `ZombieLook.RENDER_LAYER` e as regras de importação de textura
- **Arquivos de fora do projeto** (pré-requisitos; a Tarefa 0 confere):
  - `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\boss_grandao.fbx`: o modelo com o esqueleto do Mixamo.
    - 57 ossos `mixamorig`, sem os mindinhos
    - 30 mil triângulos
    - 1,9 m no arquivo
  - `C:\Zombie\downloads\mixamo abominacao\`: as 8 animações, baixadas pelo Lucas no próprio modelo.
    - Todas têm os mesmos 57 ossos.
    - O andar e a corrida vieram no lugar (o quadril anda menos de 3 cm).
    - A morte anda 1,26 m para trás.
  - `C:\Zombie\downloads\zumbis\bloodthirsty_zombie_monster\textures\material_0_baseColor.png`: a pele (1024×1024, só cor).
  - `C:\Zombie\saidas\sons\abominacao\`: os 15 sons tratados pelo Opus (tabela na Tarefa 1).
- **Paradas para o Lucas** (pare, mostre e espere o "ok"):
  - na Tarefa 0:
    - se faltar algum arquivo
    - se o desenho ainda não disser que o Lucas aprovou os sons no ouvido
  - na Tarefa 7, para aprovar as fotos (só olhar, sem jogar)
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - números do boss só no `Abominacao`
    - textos do boss: `Abominacao.TITLE`, `BAR_NAME` e `ARRIVAL_TEXT`
    - animações e modelo: só no `AbominacaoLook`
    - números da terra se abrindo: só no `GroundBreak`
    - qual fase tem boss: só em `Phases.TABLE` (chave `"boss"`)
    - ninguém escreve `if phase == 3`
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo. Os shaders ficam em `const` dentro do `.gd`, como no `tracer.gd` e no `arena_ground.gd`.
  - **Nada de código morto:** nada de `print` esquecido nem de função que ninguém chama.
  - **Sem cópia:**
    - o caminho do `Zombie` vira o `ChasePath`, usado pelos dois
    - a medida de altura do modelo é uma só (`ZombieLook.model_height`)
- **Textos exatos:**
  - faixa: `"O ABOMINAÇÃO CHEGOU"`
  - barra: `"ABOMINAÇÃO"`
  - morte: `"FASE 3 · FALTAVA O ABOMINAÇÃO"`
  - nenhum texto novo usa a palavra "zumbi"
- **Fora deste plano:**
  - o Rei dos Esporos (plano 7), os túneis e o helicóptero (plano 8)
  - mudar a horda, as armas, a loja, as horas do dia ou a câmera
- **Conta como falha, mesmo se "funcionar"** (do desenho):
  - **o boss:**
    - preso numa quina, ou atravessando muro e obstáculo na investida
    - a investida pegando o soldado duas vezes
    - nascendo dentro de obstáculo ou em cima do soldado
    - animação torta, ou pé escorregando no andar, na corrida e na investida
  - **a fase:**
    - fechando antes de o boss morrer
    - infectado nascendo durante a luta
    - a munição não enchendo na chegada, ou a vida enchendo
  - **a tela:**
    - a barra de vida que não acompanha o dano
    - a terra se abrindo fora da tela, ou a investida começando fora dela
  - **a terra se abrindo:**
    - uma placa ou a cratera prendendo, empurrando ou fazendo alguém parecer flutuar
    - placas ou rachaduras com cor ou brilho diferentes do chão em volta

## Review Focus
Cinco casos que o desenho não descreve e que mais podem pegar quem joga. Cada um ganhou um teste na tarefa dona do código.
1. **O boss morre depois do soldado** (granada no ar quando o soldado cai): a fase **não** fecha e nada muda na tela de morte. Coberto pela Tarefa 6 (`test_boss_game.gd`, "morte depois do soldado").
2. **Dano duplo na hora da morte** (duas granadas juntas, ou granada mais tiro no mesmo quadro): o boss morre **uma vez só**, e a granada que cai enquanto ele sobe não faz nada. Coberto pela Tarefa 4 (`test_abominacao.gd`, "morre uma vez" e "imune subindo").
3. **Esc no meio da terra se abrindo ou da investida:** tudo congela e continua igual ao voltar. Coberto pela Tarefa 6 (`test_boss_game.gd`, "pausa").
4. **Empurrão contra o muro:** a investida joga o soldado contra o muro ou um obstáculo, e ele não atravessa nem sai da arena. Coberto pela Tarefa 3 (`test_player_push.gd`, "empurrão no muro").
5. **Trocar de fase no meio da luta** (testes e ferramentas chamam `start_phase`): o boss, a terra aberta e o mato escondido voltam ao normal. Coberto pela Tarefa 6 (`test_boss_game.gd`, "troca de fase").

---

### Tarefa 0: Ramo, arquivos e plano

**Arquivos:**
- Commit: `planos/2026-12-17-abominacao-plano.md` e `planos/2026-12-16-campanha-fases-design.md`

- [ ] **Passo 1: Conferir os arquivos de fora.** Existem:
  - o `boss_grandao.fbx`
  - os 8 `.fbx` da pasta `mixamo abominacao`, com os nomes da tabela da Tarefa 1
  - a `material_0_baseColor.png`
  - os 15 `.ogg` de `C:\Zombie\saidas\sons\abominacao\`
  
  A seção do desenho diz que o Lucas aprovou os sons. **Se faltar algo, pare e avise o Lucas.**
- [ ] **Passo 2: Criar o ramo.** `git checkout zumbi-realista` e `git checkout -b abominacao`.
- [ ] **Passo 3: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`. Se algum falhar, pare: o ramo de partida precisa estar limpo.
- [ ] **Passo 4: Commit.**
```bash
git add planos/2026-12-17-abominacao-plano.md planos/2026-12-16-campanha-fases-design.md
git commit -m "Abominação: plano 6 e desenho"
```

---

### Tarefa 1: Modelo, animações, sons e créditos (`AbominacaoLook`)

**Arquivos:**
- Criar:
  - `assets/models/bosses/abominacao/abominacao.fbx`, copiado de `boss_grandao.fbx`
  - `assets/models/bosses/abominacao/pele_cor.png`, copiado de `material_0_baseColor.png`
  - `assets/models/bosses/abominacao/anims/<nome>.fbx`: as 8 animações, copiadas e renomeadas pela tabela abaixo
  - `assets/sounds/<nome>_<n>.ogg`: os 15 sons, copiados de `C:\Zombie\saidas\sons\abominacao\`
  - `scripts/boss/abominacao_look.gd`
- Modificar:
  - `scripts/zombie_look.gd`: `_model_height` passa a ser pública, como `model_height`
  - `assets/CREDITS.txt`
  - `tools/tests/test_sound_files.gd` e `tools/tests/test_sfx.gd`
- Teste: `tools/tests/test_abominacao_look.gd`

| Arquivo do Lucas (`mixamo abominacao`) | Copiar como (`anims/`) | Nome no jogo |
|---|---|---|
| `Mutant Idle.fbx` | `parado.fbx` | `Idle` |
| `Mutant Walking.fbx` | `andar.fbx` | `Walk` |
| `Zombie Run.fbx` | `correr.fbx` | `Run` |
| `Roar.fbx` | `rugido.fbx` | `Roar` |
| `Mutant Swiping.fbx` | `soco.fbx` | `Swipe` |
| `Dizzy Idle.fbx` | `tonto.fbx` | `Dizzy` |
| `Zombie Reaction Hit.fbx` | `dor.fbx` | `HitReact` |
| `Dying Backwards.fbx` | `morte.fbx` | `Death` |

| Som (`assets/sounds/`) | Variações | Uso |
|---|---|---|
| `boss_roar_long` | 1 | chegada |
| `boss_roar` | 6 | aviso da investida |
| `boss_hit` | 1 | investida ou soco pegando o soldado |
| `boss_pain` | 3 | dor (granada; e tiro, às vezes) |
| `boss_death` | 1 | morte |
| `boss_crash` | 1 | investida batendo no muro ou num obstáculo |
| `ground_rumble` | 1 | o chão rachando |
| `ground_burst` | 1 | o chão estourando |

**Interfaces:**
- **Produz:**
  - `class_name AbominacaoLook extends RefCounted`
    - `const MODEL := "res://assets/models/bosses/abominacao/abominacao.fbx"`, `SKIN_TEXTURE := ".../pele_cor.png"` e `ANIM_DIR := ".../anims/"`
    - `const TARGET_HEIGHT := 2.7`, `ROUGHNESS := 0.8`, `LIB := "ab"` e `MIXAMO_ANIM := "mixamo_com"`
    - `const CULL_MARGIN := 1.5`: folga da caixa de visibilidade de cada malha. Assim ele nunca some de repente perto da borda da tela quando a animação estica o corpo para fora da pose de descanso (investida, soco e morte para trás). Pergunta do Lucas, 17/12: enquanto ele está na tela, aparece inteiro.
    - `const ANIMS := {"Idle": "parado", "Walk": "andar", "Run": "correr", "Roar": "rugido", "Swipe": "soco", "Dizzy": "tonto", "HitReact": "dor", "Death": "morte"}`
    - `const LOOPED := ["Idle", "Walk", "Run", "Dizzy"]`
  - `static func build() -> Node3D`: modelo na altura certa, com o material da pele em todas as malhas, `layers = ZombieLook.RENDER_LAYER` e um `AnimationPlayer` com a biblioteca `LIB`
  - `static func anim_name(n: String) -> String`, que devolve `"ab/" + n`
  - `static func skeleton_of(model_root: Node3D) -> Skeleton3D`
  - `static func model_height(root: Node3D) -> float` em `ZombieLook`, com o mesmo corpo da `_model_height` de hoje (ou da função de altura que o plano 5 deixou); o `ZombieLook` passa a chamar esta

- [ ] **Passo 1: Escrever `test_abominacao_look.gd`.** Ele verifica:
  - **Arquivos:** os 8 `.fbx` de `anims/`, o modelo e a pele existem. A `pele_cor.png.import` tem `compress/mode=2`, `mipmaps/generate=true` e `detect_3d/compress_to=0`.
  - **Altura:** `ZombieLook.model_height(build())` × a escala fica em 2,7 ± 0,03.
  - **Material:** toda `MeshInstance3D` do modelo:
    - tem `layers == ZombieLook.RENDER_LAYER`
    - tem `extra_cull_margin >= AbominacaoLook.CULL_MARGIN`
    - usa um `StandardMaterial3D` com `albedo_texture` = a pele e `roughness == 0.8`
  - **Biblioteca:**
    - as 8 animações estão em `"ab"`, com laço (`LOOP_LINEAR`) só nas 4 de `LOOPED`
    - **toda faixa de toda animação aponta para um osso que existe no esqueleto do modelo**: o caminho, a partir da raiz do `AnimationPlayer`, chega ao `Skeleton3D`, e `find_bone(<osso>) >= 0`
  - **Mexe de verdade:** com `Walk` tocando, a pose do osso `mixamorig_LeftUpLeg` muda entre 0 s e metade da animação.
  - **No lugar:** em `Walk` e em `Run`, o quadril (`mixamorig_Hips`) anda menos de 0,1 m na horizontal durante o ciclo.
  - **Pés no chão:** parado em `Idle`, o pé mais baixo (`mixamorig_LeftFoot` / `mixamorig_RightFoot`) fica a 0 ± 0,12 m do chão.
  - **Virado certo:** com o modelo girado 180° (como o `Abominacao` vai usar), a mão esquerda (`mixamorig_LeftHand`) fica em `x < 0` no `Idle`.
  - **Créditos:** `assets/CREDITS.txt` cita:
    - "ItsKrish7", "Bloodthirsty Zombie Monster" e "Mixamo"
    - os autores dos sons: "IcyJim", "Darsycho", "OGsoundFX", "Leadstarson", "tschapajew", "Michel88", "mrsoundguy84859983975479387597" e "MagnusWaker"
- [ ] **Passo 2: Pôr os sons nos testes que já existem.**
  - Em `test_sound_files.gd`, ponha os 8 nomes da tabela de sons em `MIN_VARIATIONS`, com as variações da tabela.
  - Em `test_sfx.gd`, ponha os 8 nomes em `NAMES`.
- [ ] **Passo 3: Rodar** `test_abominacao_look.gd`, `test_sound_files.gd` e `test_sfx.gd`. Esperado: falham (faltam os arquivos e a classe).
- [ ] **Passo 4: Copiar os arquivos.** Abra o Godot uma vez sem janela (`--headless --import`) para gerar os `.import`. Depois ponha na `pele_cor.png.import` as opções de textura do plano 5 e importe de novo.
- [ ] **Passo 5: Implementar o `AbominacaoLook`, no mesmo jeito do `ZombieLook`.**
  - Modelo, material e biblioteca são criados uma vez só e compartilhados.
  - Se a cena do modelo não trouxer um `AnimationPlayer`, crie um como filho da raiz.
  - Cada animação sai de `MIXAMO_ANIM` no seu `.fbx` e passa por um `_fit_tracks(a: Animation, skeleton_path: NodePath)`:
    - troca a parte do nó de cada faixa pelo caminho do esqueleto do modelo (`root.get_path_to(skeleton)`), mantendo o nome do osso
    - assim as animações servem ao modelo mesmo que o nome do nó raiz dos arquivos seja outro
    - faixa de osso que não existe no modelo sai
  - Nada de travar o quadril: a `Death` anda para trás de propósito (o desenho aceita).
- [ ] **Passo 6: Créditos.** Em `assets/CREDITS.txt`, num bloco "O Abominação (boss da fase 3)", ponha:
  - **o modelo:** "Bloodthirsty Zombie Monster", de ItsKrish7, CC BY 4.0, https://sketchfab.com/3d-models/bloodthirsty-zombie-monster-313d82df029e49afb6d4ebc6ac00bc16. O que mudou: "de 454 mil para 30 mil triângulos, esqueleto e animações do Mixamo".
  - **as animações:** Mixamo (Adobe).
  - **os sons**, com o número do Freesound quando houver:
    - IcyJim, "cloverfield roar" (476083), CC0
    - Darsycho, "big scary troll sounds" (OpenGameArt), CC0
    - OGsoundFX, "Monster Bite on Armor" (423010), CC BY 4.0
    - Leadstarson, "monster_sound_medium_pain" (567998), CC0
    - tschapajew, "pain_scream_serious_2" (103533), Sampling+
    - Michel88, "deathe" (76959), Sampling+
    - mrsoundguy84859983975479387597, "Zombie scream" (678437), CC0
    - MagnusWaker, "Wall Street Crash" (697736), CC0
  - Diga também que os sons foram cortados, engrossados e nivelados pelo Opus, e que `ground_rumble` e `ground_burst` saem dos sons de terra e de explosão que o jogo já tinha.
- [ ] **Passo 7: Rodar** os 3 testes do passo 3 e `test_zombie_look.gd` (ou o teste de modelos do plano 5). Esperado: todos `OK`.
- [ ] **Passo 8: Commit.**
```bash
git add assets/models/bosses assets/sounds/boss_* assets/sounds/ground_* assets/CREDITS.txt scripts/boss/abominacao_look.gd* scripts/zombie_look.gd tools/tests/test_abominacao_look.gd* tools/tests/test_sound_files.gd tools/tests/test_sfx.gd
git commit -m "Abominação: modelo, 8 animações, sons e créditos"
```

---

### Tarefa 2: A campanha com boss

**Arquivos:**
- Modificar:
  - `scripts/phases.gd`
  - `scripts/campaign.gd`
  - `scripts/main.gd`: só os argumentos
  - `scripts/hud/hud_screens.gd`
  - `Jogar fase.bat`
- Teste: `tools/tests/test_campaign.gd` e `tools/tests/test_hud_screens.gd`

**Interfaces:**
- **Produz:**
  - **`Phases`:**
    - a linha 3 de `Phases.TABLE` ganha `"boss": "abominacao"`
    - `static func boss_of(n: int) -> String` devolve o valor dessa chave, ou `""`
  - **`Campaign`:**
    - estado novo `"boss"`
    - `on_kill()` passa a poder devolver `"boss"`
    - `func on_boss_killed() -> String`: `"phase_done"`, `"won"` ou `""`
    - `func skip_to_boss() -> void`
  - **`main`:** `static func wants_boss_arg(args: PackedStringArray) -> bool`
  - **`HudScreens`:** `static func death_subtitle(phase: int, remaining: int, boss_title := "") -> String`

- [ ] **Passo 1: Escrever os testes novos.**
  - **Em `test_campaign.gd`:**
    - **Fase 3, kill 99 → 100:**
      - `on_kill()` devolve `"boss"`, e `state == "boss"`
      - `phase == 3` e `phase_kills == 100`
      - `remaining() == 0`
      - `done_phase == 0`
    - **No `"boss"`:**
      - `on_kill()` devolve `""` (uma metade rastejando que morre não conta)
      - `take(5) == 0`
      - `tick(1.0)` devolve `""` e o `time` cresce 1,0
    - **`on_boss_killed()` no `"boss"`:**
      - devolve `"phase_done"`
      - depois disso `done_phase == 3`, `phase == 4`, `phase_kills == 0` e `called == 0`
      - o estado é o mesmo que o último kill de uma fase sem boss deixaria (`"shop"`, pelo plano 3)
    - **`on_boss_killed()` fora do `"boss"`:** devolve `""` e não muda nada.
    - **Fase 2, último kill:** continua devolvendo `"phase_done"` (sem boss).
    - **`skip_to_boss()`:**
      - na fase 3: `state == "boss"`, `phase_kills == 100` e `called == 100`
      - na fase 2: não muda nada
    - **`Phases.boss_of`:** `boss_of(3) == "abominacao"`, `boss_of(2) == ""`, `boss_of(7) == ""` e `boss_of(99) == ""`.
    - **Argumentos:**
      - `parse_phase_arg(["--fase=3b"]) == 3`
      - `wants_boss_arg(["--fase=3b"])` é verdadeiro
      - `wants_boss_arg(["--fase=3"])` é falso
      - `wants_boss_arg(["--fase=2b"])` é falso (a fase 2 não tem boss)
      - `wants_boss_arg(["--fase=xb"])` é falso
      - `has_phase_arg(["--fase=3b"])` é verdadeiro
  - **Em `test_hud_screens.gd`:**
    - `death_subtitle(3, 0, "O ABOMINAÇÃO") == "FASE 3 · FALTAVA O ABOMINAÇÃO"`
    - os dois textos de hoje continuam iguais quando `boss_title == ""`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: falham nas funções e no estado novos.
- [ ] **Passo 3: Implementar.**
  - **No `Campaign`:**
    - o fechamento de fase de `on_kill` vira um `_close_phase() -> String`, usado por `on_kill` e por `on_boss_killed`
    - no `on_kill`, quando o kill completa o total e `Phases.boss_of(phase) != ""`, o estado vira `"boss"` e ele devolve `"boss"`, sem fechar a fase
    - `tick` no `"boss"` só soma `time`
  - **No `main`:** `parse_phase_arg` aceita um `b` no fim (`"3b"` vale 3).
  - **No `Jogar fase.bat`:** a pergunta vira `Comecar em qual fase (1 a 7, ou 3b para o Abominacao)? `.
- [ ] **Passo 4: Rodar** `test_campaign.gd`, `test_hud_screens.gd` e `test_phases_game.gd` (`--fixed-fps 60`). Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/phases.gd scripts/campaign.gd scripts/main.gd scripts/hud/hud_screens.gd "Jogar fase.bat" tools/tests/test_campaign.gd tools/tests/test_hud_screens.gd
git commit -m "Abominação: campanha com estado de boss e atalho 3b"
```

---

### Tarefa 3: Empurrão no soldado, munição sozinha e o caminho em comum (`ChasePath`)

**Arquivos:**
- Criar: `scripts/chase_path.gd`
- Modificar: `scripts/player.gd` e `scripts/zombie.gd`
- Teste: `tools/tests/test_player_push.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Produz:**
  - **`Player`:**
    - `const PUSH_DECAY := 20.0`, em m/s². Um empurrão de 14 m/s leva o soldado uns 4,9 m.
    - `func push(v: Vector3) -> void`: soma só a parte horizontal de `v`; morto, não faz nada
    - `func refill_ammo() -> void`: a parte de munição de `refill_for_phase()` (pente e reserva de cada arma). O `refill_for_phase()` passa a chamar esta função e depois cura.
  - **`ChasePath`:** `class_name ChasePath extends RefCounted`
    - `const REPATH_INTERVAL := 0.3` e `const STRAIGHT_PATH_POINTS := 2`, que saem do `Zombie`
    - `static func attach(body: CharacterBody3D) -> ChasePath`: cria o `NavigationAgent3D` com os ajustes de hoje do `Zombie` e o põe como filho do corpo
    - `func direction(main: Node, goal: Vector3, delta: float) -> Vector3`: o corpo de `Zombie.chase_direction` de hoje
  - **`Zombie.chase_direction(goal)`** continua existindo (os testes de navegação chamam) e passa a delegar ao `ChasePath`.

- [ ] **Passo 1: Escrever `test_player_push.gd`.** Usa a cena do jogo, com o soldado no centro e sem infectados.
  - **Empurrão no aberto:** `player.push(Vector3(14, 0, 0))`, sem tecla apertada. Depois de 1,5 s:
    - o soldado andou entre 4,0 e 5,5 m em `+x`
    - a vida não mudou
    - `state == "aim"` durante o empurrão: dá para atirar
  - **Só horizontal:** `push(Vector3(0, 10, 0))` não tira o soldado do chão (`global_position.y == 0`).
  - **Morto não é empurrado:** com `dead == true`, `push` não move o soldado.
  - **Empurrão no muro:** soldado a 1,5 m do muro de `+x`, `push(Vector3(30, 0, 0))`. Depois de 1,5 s:
    - `global_position.x < ArenaLayout.HALF_SIZE`
    - o soldado continua dentro da arena
  - **Empurrão num obstáculo:** o mesmo contra o primeiro obstáculo de `ArenaLayout.OBSTACLES`. O soldado não fica dentro da pegada (`ArenaLayout.in_footprint(o, pos, 0.0)` é falso).
  - **`refill_ammo`:**
    - enche pente e reserva
    - não mexe na vida nem nas granadas
    - `refill_for_phase()` continua curando `PHASE_HEAL`
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar.**
  - O empurrão entra só na hora de mover: guarde a velocidade de andar sem o empurrão e use essa velocidade mais o empurrão no `move_and_slide()`.
  - Assim o empurrão não se acumula na aceleração do andar.
  - Ele vale também no deslizar e no arremesso.
  - Diminua com `PUSH_DECAY` a cada quadro.
- [ ] **Passo 4: Rodar** `test_player_push.gd`, `test_arena_navigation.gd`, `test_zombie_new.gd`, `test_zombie_crawler.gd`, `test_guns.gd` e `test_phases_game.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/chase_path.gd* scripts/player.gd scripts/zombie.gd tools/tests/test_player_push.gd*
git commit -m "Abominação: empurrão no soldado, munição sem cura e caminho em comum"
```

---

### Tarefa 4: O boss (`Abominacao`)

**Arquivos:**
- Criar: `scripts/boss/abominacao.gd` e `scripts/boss/boss_screen.gd`
- Teste: `tools/tests/test_abominacao.gd` (`--fixed-fps 60`) e `tools/tests/test_boss_screen.gd`

**Interfaces:**
- **Consome:**
  - `AbominacaoLook` (Tarefa 1)
  - `Player.push` e `ChasePath` (Tarefa 3)
  - `main.sfx`, `main.fx`, `main.shake` e `main.cam`
- **Produz:**
  - **`class_name BossScreen extends RefCounted`:**
    - `const SCREEN_MARGIN := 0.08` e `const CHEST_HEIGHT := 1.6`
    - `static func on_screen(cam: Camera3D, pos: Vector3, margin := SCREEN_MARGIN) -> bool`:
      - o ponto está na frente da câmera
      - `cam.unproject_position(pos)` cai dentro da imagem, longe da borda pelo menos `margin` × a largura e × a altura
  - **`class_name Abominacao extends CharacterBody3D`:**
    - **sinal:** `signal killed(boss: Abominacao)`
    - **textos:**
      - `const TITLE := "O ABOMINAÇÃO"`
      - `const BAR_NAME := "ABOMINAÇÃO"`
      - `const ARRIVAL_TEXT := "O ABOMINAÇÃO CHEGOU"`
    - **vida e dano:**
      - `const MAX_HP := 6000.0`
      - `const GRENADE_FACTOR := 4.0`
      - `const DAZED_FACTOR := 2.0`
    - **velocidade:**
      - `const WALK_SPEED := 1.2` e `RUN_SPEED := 5.5`
      - `const RUN_START_DIST := 10.0` e `RUN_STOP_DIST := 8.0`
    - **investida:**
      - `const CHARGE_MIN_DIST := 4.0` e `CHARGE_MAX_DIST := 10.0`
      - `const CHARGE_COOLDOWN_MIN := 5.0` e `CHARGE_COOLDOWN_MAX := 7.0`
      - `const WARN_TIME := 1.0`
      - `const CHARGE_SPEED := 9.0` e `CHARGE_LENGTH := 16.0`
      - `const BRAKE_TIME := 0.5`
      - `const CHARGE_DAMAGE := 65.0` e `CHARGE_PUSH := 14.0`
      - `const SIDE_PUSH := 0.6` e `CHARGE_HIT_REACH := 0.6`
      - `const WALL_HIT_DOT := -0.5`
      - `const DAZE_TIME := 2.0`
    - **soco:**
      - `const PUNCH_RANGE := 2.2`
      - `const PUNCH_DAMAGE := 20.0` e `PUNCH_PUSH := 7.0`
      - `const PUNCH_COOLDOWN := 1.5`
    - **o resto:**
      - `const HURT_TIME := 0.7`
      - `const RISE_DEPTH := 2.9` e `RISE_TIME := 2.0`
      - `const DEATH_LIE_TIME := 5.0` e `SINK_TIME := 3.0`
      - `const CAPSULE_RADIUS := 0.7` e `CAPSULE_HEIGHT := 2.4`
      - `const PAIN_CHANCE := 0.3` e `PAIN_COOLDOWN := 1.2`
    - **medidos pelo construtor no Passo 3:**
      - `WALK_ANIM_SPEED` e `RUN_ANIM_SPEED`
      - `ROAR_WARN_FROM` e `ROAR_WARN_TO`: o trecho mais forte do rugido, tocado em `WARN_TIME`
      - `PUNCH_HIT_TIME` e `PUNCH_ANIM_SCALE`
    - **estado:**
      - `var state: String`: `"rise"`, `"arrive"`, `"walk"`, `"run"`, `"warn"`, `"charge"`, `"brake"`, `"dazed"`, `"punch"`, `"hurt"`, `"idle"` ou `"dead"`
      - `var hp: float`
    - **funções:**
      - `func setup(p_main: Node, p_target: Player) -> void`
      - `func take_damage(amount: float, dir: Vector3, at: Vector3) -> void`: bala
      - `func explode_damage(amount: float, push: Vector3) -> void`: granada; o `push` é ignorado, porque ele é pesado demais
      - `func is_dazed() -> bool` e `func is_falling() -> bool` (morto e com a animação de morte ainda tocando)
      - `static func wants_charge(dist: float, visible: bool, cooldown_left: float) -> bool`
      - `static func keeps_running(running: bool, dist: float, visible: bool) -> bool`
      - `static func damage_factor(by_grenade: bool, dazed: bool) -> float`
      - `static func push_direction(charge_dir: Vector3, boss_pos: Vector3, soldier_pos: Vector3) -> Vector3`
- **Como ele se comporta** (o desenho manda; aqui estão as decisões de código):
  - **Corpo:**
    - camada 4 (as balas acertam) e grupo `"bosses"`
    - **nunca** no grupo `"zombies"`
    - máscara `1 | 2` (não atravessa o soldado); só `1` durante a `"charge"`, para o soldado não segurar a investida
  - **Modelo:** `AbominacaoLook.build()`, girado 180° como o zumbi.
  - **Nascer:**
    - `"rise"`: começa com o modelo em `-RISE_DEPTH`, sem colisão e imune, e sobe em `RISE_TIME`, já tocando o `Roar`
    - `"arrive"`: depois de subir, termina o `Roar` parado (já leva dano); depois disso, `"walk"`
  - **Andar e correr:**
    - `"walk"` e `"run"` usam `ChasePath`
    - a troca entre os dois segue `keeps_running`
    - "visível" é `BossScreen.on_screen(main.cam, global_position + Vector3(0, BossScreen.CHEST_HEIGHT, 0))`
  - **Investida:**
    - a espera até a próxima investida só corre em `"walk"` e `"run"`, e é sorteada de novo no fim de cada investida
    - `"warn"`: para, vira rápido para o soldado, toca o rugido curto e o som `boss_roar`
    - no fim do aviso, a direção trava
    - `"charge"`: anda reto com `move_and_slide()`, a `CHARGE_SPEED`, até `CHARGE_LENGTH`
    - **pega o soldado:** se o soldado ficar a menos de `CAPSULE_RADIUS + 0.35 + CHARGE_HIT_REACH` na horizontal, uma vez só por investida:
      - `take_damage(CHARGE_DAMAGE)`
      - `push(push_direction(...) * CHARGE_PUSH)`
      - som `boss_hit` e `main.shake(0.6)`
      - **ele continua a investida**
    - **bate em algo:** se uma colisão do `move_and_slide()` tiver normal com `dot(normal, dir) < WALL_HIT_DOT`:
      - `"dazed"` por `DAZE_TIME`, com `Dizzy`
      - som `boss_crash`, `main.shake(0.5)` e poeira (`main.fx.dirt_burst`)
    - **acabou o caminho:** `"brake"`, freando até parar em `BRAKE_TIME`
  - **Soco:**
    - em `"walk"` / `"run"`, com o soldado a menos de `PUNCH_RANGE` e a espera do soco zerada: `"punch"`, `Swipe` e o som `whoosh`
    - em `PUNCH_HIT_TIME`, se o soldado ainda estiver a menos de `PUNCH_RANGE + 0.5`: `take_damage(PUNCH_DAMAGE)`, `push(direção boss → soldado × PUNCH_PUSH)` e o som `boss_hit`
  - **Dano:**
    - `amount × damage_factor(...)`; o tiro dobra só se estiver tonto
    - **tiro:** `blood_hit` e o som `hit`, sem cambalear; às vezes `boss_pain`, com `PAIN_CHANCE` e `PAIN_COOLDOWN`
    - **granada:** em `"walk"` / `"run"` vira `"hurt"` por `HURT_TIME`, com `HitReact` e `boss_pain`; nos outros estados só tira vida
    - **imune** em `"rise"` e em `"dead"`
  - **Morte:**
    - `"dead"`, sem colisão, sai do grupo `"bosses"`, toca a `Death` e o som `boss_death`
    - `killed.emit(self)` **uma vez só**
    - fica `DEATH_LIE_TIME` deitado depois do fim da `Death`, afunda em `SINK_TIME` e some
  - **Soldado morto:** `"idle"`, com `Idle`, e para. Nada mais acerta o soldado.

- [ ] **Passo 1: Escrever `test_boss_screen.gd`.** Usa a câmera do jogo, com `CAM_OFFSET` e `fov` 40, olhando o soldado na origem, numa janela de teste de 1600×900.
  - **Na tela:** o soldado, um ponto 5 m acima dele na tela (`z = -5`) e um ponto 8 m para o lado.
  - **Fora da tela:** um ponto 12 m acima na tela (`z = -12`), um 15 m para o lado e um atrás da câmera.
  - **Peito e cabeça** (com a margem de 8%):
    - o peito (1,6 m) num ponto 5 m acima na tela está na tela; a 6,5 m, não
    - o alto da cabeça (2,7 m) num ponto 3,5 m acima está na tela; a 5 m, não
    - a cabeça num ponto 7 m para o lado está na tela
- [ ] **Passo 2: Escrever `test_abominacao.gd`.** Monta a cena do jogo, tira os infectados e põe um `Abominacao` a 7 m do soldado, já em `"walk"` (o teste pode pular a subida).
  - **Regras puras:**
    - **`wants_charge`:**
      - verdadeiro com `(6.0, true, 0.0)`
      - falso com `(3.0, true, 0.0)`, `(11.0, true, 0.0)`, `(6.0, false, 0.0)` e `(6.0, true, 0.5)`
    - **`keeps_running`:**
      - `(false, 10.5, true)` é verdadeiro
      - `(false, 9.0, false)` é verdadeiro (fora da tela)
      - `(true, 9.0, true)` é verdadeiro (ainda não chegou a 8 m)
      - `(true, 7.5, true)` é falso
      - `(false, 9.0, true)` é falso
    - **`damage_factor`:**
      - `(false, false) == 1.0` e `(false, true) == 2.0`
      - `(true, false) == 4.0` e `(true, true) == 8.0`
    - **`push_direction`:**
      - é horizontal e tem comprimento 1
      - com o soldado à direita da linha da investida, aponta para a frente e para a direita (`dot` com a direção > 0 e com a direita > 0); à esquerda, o contrário
  - **Corpo:**
    - `collision_layer == 4`
    - está no grupo `"bosses"` e não está em `"zombies"`
    - `main.alive_count()` não conta o boss
  - **Bala acerta:** um raio como o do tiro (`intersect_ray`, máscara `1 | 4`) do soldado até o boss acerta o boss, e `take_damage(34, ...)` tira 34.
  - **Onde pôr os dois:** nos testes de investida, ponha o boss e o soldado na mesma linha **de lado na tela** (mesmo `z`, `x` diferente). Em cima da tela, o peito do boss só aparece até uns 5 m, e ele só investe visível.
  - **Investida pega uma vez:** soldado parado a 7 m do boss, na linha de lado, com a espera da investida zerada.
    - Ele avisa por 1,0 s ± 2 quadros e dispara.
    - O soldado perde **exatamente 65** e é empurrado (anda mais de 3 m em 1,5 s).
    - Em toda a investida, o soldado só toma dano uma vez.
  - **Investida bate no obstáculo:** o primeiro obstáculo de `ArenaLayout.OBSTACLES` fica entre os dois, na linha de lado, com o boss e o soldado a no máximo 10 m um do outro.
    - Ele bate, fica `"dazed"` por 2,0 s ± 2 quadros e não atravessa (não entra na pegada).
    - Tonto, `take_damage(100, ...)` tira 200.
  - **Investida no vazio:** sem nada na frente, ele anda no máximo 16 m + o freio e volta para `"walk"` / `"run"`.
  - **Não investe fora da tela nem longe:** com o boss a 12 m, nenhuma `"warn"` em 4 s. Em vez disso, ele entra em `"run"`, a 5,5 m/s ± 0,3.
  - **Soco:** soldado a 1,8 m.
    - Ele soca, o soldado perde 20 entre 0,3 e 1,0 s depois do começo, e é empurrado.
    - Não soca de novo antes de 1,5 s.
  - **Granada:** `explode_damage(270, Vector3.ZERO)` tira 1080. Em `"walk"`, vira `"hurt"`.
  - **Tiro não faz cambalear:** depois de 20 `take_damage` em sequência, `state` continua `"walk"`.
  - **Imune subindo** (Review Focus 2):
    - em `"rise"`, `explode_damage` e `take_damage` não tiram vida
    - o raio de tiro passa por ele
  - **Morre uma vez** (Review Focus 2):
    - com `hp = 100`, duas `explode_damage(270, ...)` no mesmo quadro e mais um `take_damage` emitem `killed` uma vez só
    - depois disso, `is_falling()` é verdadeiro até a `Death` acabar
    - ele some depois de `Death` + `DEATH_LIE_TIME` + `SINK_TIME`, ± 0,2 s
  - **Não fica preso:** para cada obstáculo de `ArenaLayout.OBSTACLES`, ponha o soldado colado no lado de trás e o boss a 9 m do outro lado.
    - O soldado fica parado e imortal (vida cheia a cada quadro).
    - O boss chega a menos de 3 m do soldado em 25 s.
  - **Soldado morto:** com `player.dead = true`, ele vai para `"idle"` em até 1 quadro e para.
- [ ] **Passo 3: Medir e anotar os números das animações.** Num teste de ferramenta rápido (pode apagar depois) ou no `tools/boss_shots.gd` da Tarefa 7, meça e ponha nas `const`:
  - **`WALK_ANIM_SPEED` e `RUN_ANIM_SPEED`:** quanto o pé (`mixamorig_LeftFoot`) vai para a frente e para trás num ciclo, × 2, ÷ a duração do ciclo
  - **`ROAR_WARN_FROM` e `ROAR_WARN_TO`:** o trecho de cerca de 2 s em que a boca e os braços abrem mais
  - **`PUNCH_HIT_TIME`:** o momento em que a garra direita (`mixamorig_RightHand`) passa mais à frente do corpo, ÷ `PUNCH_ANIM_SCALE`. Escolha uma escala que deixe o golpe cair entre 0,4 e 0,8 s.
  
  No `test_abominacao_look.gd`, acrescente: `WALK_ANIM_SPEED` e `RUN_ANIM_SPEED` ficam a ±15% da medida.
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar o `BossScreen` e o `Abominacao`.**
  - Uma função por estado (`_tick_walk`, `_tick_charge`...), cada uma com menos de 40 linhas.
  - A velocidade das animações segue a do corpo: `velocidade / WALK_ANIM_SPEED` ou `/ RUN_ANIM_SPEED`. A investida usa `Run`.
- [ ] **Passo 6: Rodar** `test_boss_screen.gd`, `test_abominacao.gd` e `test_abominacao_look.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/boss/abominacao.gd* scripts/boss/boss_screen.gd* tools/tests/test_abominacao.gd* tools/tests/test_boss_screen.gd* tools/tests/test_abominacao_look.gd
git commit -m "Abominação: o boss, com investida, corrida pesada, soco e tonto"
```

---

### Tarefa 5: A terra se abrindo (`GroundBreak`)

**Arquivos:**
- Criar:
  - `scripts/fx/ground_break.gd`: o nó e a linha do tempo
  - `scripts/fx/ground_break_shapes.gd`: placas, rachaduras e a textura delas
  - `scripts/fx/ground_break_materials.gd`: os 2 shaders e os materiais
- Modificar:
  - `scripts/arena/arena_ground.gd`: o shader aceita a posição de origem; o material fica exposto
  - `scripts/arena/arena_vegetation.gd`: esconder e devolver o mato num círculo
  - `scripts/fx.gd`: expor a textura macia da fumaça
- Criar a ferramenta: `tools/boss_shots.gd`, já com a cena `chao` e o modo `comparar` (as outras cenas vêm na Tarefa 7)
- Teste: `tools/tests/test_ground_break.gd` (`--fixed-fps 60`) e `tools/tests/test_arena_ground.gd`

**Interfaces:**
- **Produz:**
  - **`ArenaGround`:**
    - `var material: ShaderMaterial`, o material do chão de dentro
    - o `SHADER` ganha `instance uniform bool rest_xz = false;`
      - com ele ligado, o desenho usa `UV2` como posição de origem (x, z) no lugar da posição no mundo
      - as faces cuja normal (no modelo) não aponta para cima ficam com cor de asfalto quebrado e terra (`SOIL` e o asfalto escurecido)
      - com ele desligado, o chão não muda nada
  - **`ArenaVegetation`:**
    - `func hide_grass_near(center: Vector3, radius: float) -> int`: escala zero nos tufos do círculo e devolve quantos
    - `func restore_grass() -> void`
  - **`Fx`:** `func soft_texture() -> Texture2D`
  - **`GroundBreakShapes`** (`class_name GroundBreakShapes extends RefCounted`):
    - `static func slab_polygons(radius: float, count: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]`:
      - Voronoi de `count` pontos sorteados no círculo
      - cada célula é recortada no círculo com `Geometry2D.intersect_polygons`, e o círculo é um polígono de 32 lados
    - `static func slab_mesh(poly: PackedVector2Array, center: Vector3, thickness: float) -> ArrayMesh`:
      - feita com `SurfaceTool`: tampa de cima (`Geometry2D.triangulate_polygon`), lados e sem fundo
      - a malha fica centrada no meio da placa
      - `UV2` de cada vértice = a posição de origem no mundo (x, z)
    - `static func crack_paths(reach: float, inner: float, count: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]`:
      - rachaduras tortas que saem de dentro do raio `inner` e vão para fora até `reach`, com galhos
    - `static func crack_textures(paths: Array[PackedVector2Array], reach: float, size: int) -> Array[ImageTexture]`:
      - devolve `[mascara, relevo]`
      - na `mascara`, R = rachadura (grossa no começo, fina na ponta) e G = a distância até o centro ÷ `reach`, usada para crescer de dentro para fora
      - o `relevo` sai de uma imagem de altura com `Image.bump_map_to_normal_map`
  - **`GroundBreakMaterials`:**
    - `static func cracks_material(textures: Array[ImageTexture]) -> ShaderMaterial`: uniforms `grow` (0 a 1) e `fade` (0 a 1)
    - `static func pit_material(radius: float, seed_v: int) -> ShaderMaterial`: uniforms `depth` e `fade`
  - **`GroundBreak`** (`class_name GroundBreak extends Node3D`):
    - **constantes:**
      - `const SLAB_RADIUS_PER_HEIGHT := 0.65` e `CRACK_REACH_PER_HEIGHT := 1.3`
      - `const PIT_RADIUS_PER_SLAB := 0.75`
      - `const SLAB_COUNT_MIN := 7` e `SLAB_COUNT_MAX := 9`
      - `const SLAB_THICKNESS := 0.12`
      - `const SLAB_TILT_MIN_DEG := 25.0` e `SLAB_TILT_MAX_DEG := 55.0`
      - `const SETTLED_MAX_HEIGHT := 0.3`
      - `const CRACK_COUNT_MIN := 8` e `CRACK_COUNT_MAX := 12`
      - `const CRACK_TEXTURE_SIZE := 512`
      - `const CRACK_TIME := 0.8` e `BURST_TIME := 0.3`
      - `const CRATER_DELAY := 1.6` e `CRATER_TIME := 0.8`
      - `const PIT_DEPTH_OPEN := 3.0` e `PIT_DEPTH_CRATER := 0.3`
      - `const FADE_TIME := 2.0`
      - `const CHUNK_COUNT := 60` e `DUST_COUNT := 90`
    - **sinal:** `signal burst`
    - `var stage: String`: `"crack"`, `"open"`, `"crater"`, `"fading"`
    - `func start(p_main: Node, center: Vector3, height: float, rng_seed: int) -> void`
    - `func clear() -> void`
    - `func slab_nodes() -> Array[MeshInstance3D]` e `func pit_depth() -> float`
- **Como fica** (o desenho manda; aqui estão as decisões de código):
  - **Tudo é proporcional:** raio das placas = `SLAB_RADIUS_PER_HEIGHT × height`, alcance das rachaduras = `CRACK_REACH_PER_HEIGHT × height`, e o tamanho dos pedaços acompanha a altura.
  - **Camadas, de baixo para cima:** as rachaduras ficam num quadrado deitado a 4 mm do chão, o buraco num disco a 6 mm, e as placas por cima.
  - **Placas:**
    - **material:** usam **o próprio `ArenaGround.material`** (o mesmo objeto, para seguir qualquer mudança da hora do dia), com `set_instance_shader_parameter("rest_xz", true)` em cada uma
    - **estouro:** em `BURST_TIME`, a borda de dentro sobe e cada placa gira para fora, em torno da borda de fora, um ângulo sorteado entre os mínimo e máximo, com um pequeno passo além do ponto antes de assentar
    - **cratera:** na passagem para a cratera, elas assentam (o ângulo cai e elas descem), sem passar de `SETTLED_MAX_HEIGHT`
    - **sem física e sem colisão:** o movimento é feito pelo código
  - **Buraco:**
    - shader de "interior falso", desenhado em cima de um disco:
      - a parede é um cilindro de raio `PIT_RADIUS_PER_SLAB × raio das placas` descendo até `depth`
      - terra com ruído, escurecendo com a fundura
      - o fundo é de entulho
    - a borda é irregular por ruído (`discard` fora dela)
    - é iluminado pela cena (não `unshaded`), com o escuro da fundura no `ALBEDO`
  - **Rachaduras:**
    - aparecem onde `G <= grow`, com `ALPHA = R × fade`
    - o `ALBEDO` vai de terra escura a preto
    - o `NORMAL_MAP` usa a textura de relevo
  - **Pedaços:** `CPUParticles3D` com uma pedra de poucos lados, deformada pelo código, e um material de asfalto escuro (roughness 0,95), iluminado. Eles somem encolhendo no fim da vida.
  - **Poeira:**
    - `CPUParticles3D` virada para a câmera, com `Fx.soft_texture()`
    - material **iluminado**, com transparência e cor de pó cinza-marrom
    - ela cresce e some devagar
    - uma poeira pequena sai das rachaduras durante o `"crack"`
  - **Linha do tempo:**
    - `start`:
      - esconde o mato num raio de raio das placas + 0,2 m
      - som `ground_rumble` e `main.shake(0.2)`
      - as rachaduras crescem em `CRACK_TIME`
    - `burst`:
      - som `ground_burst` e `main.shake(0.7)`
      - pedaços, poeira grossa e as placas tombando
      - o buraco com fundura `PIT_DEPTH_OPEN`
    - `CRATER_DELAY` depois do estouro, em `CRATER_TIME`, a fundura vai a `PIT_DEPTH_CRATER` e as placas assentam
    - `clear()`:
      - em `FADE_TIME`, as rachaduras somem, e as placas e o buraco afundam
      - depois devolve o mato e o nó some
  - **Pausa:** o nó fica dentro do `world` pausável e usa `_process`, então o Esc congela tudo.

- [ ] **Passo 1: Foto do chão antes.** Crie `tools/boss_shots.gd`, por enquanto com duas coisas:
  - **cena `chao`:** `set_hour(3)`, câmera parada 14 m acima do ponto (6, 0, 6), olhando para baixo, HUD escondido e 30 quadros de espera. Salva `chao.png`.
  - **modo `comparar <a.png> <b.png>`:** imprime a maior diferença de canal entre as duas imagens.
  
  Rode `"<godot>" --path . -s res://tools/boss_shots.gd -- C:/Zombie/saidas/abominacao/chao_antes chao`.
- [ ] **Passo 2: Escrever `test_ground_break.gd`.**
  - **Placas** (`slab_polygons(1.75, n, rng)` com 20 sementes e n de 7 a 9):
    - devolve n polígonos, nenhum com área menor que 0,05 m²
    - todo ponto fica a no máximo 1,75 + 0,01 m do centro
    - a soma das áreas fica a ±3% da área do círculo de 32 lados (as placas cobrem o círculo sem se sobrepor)
  - **Malha:** `slab_mesh` tem `UV2` igual à posição de origem (x, z) em todos os vértices da tampa (± 0,001).
  - **Rachaduras** (`crack_paths(3.5, 1.2, n, rng)`):
    - n linhas principais
    - todo ponto a no máximo 3,5 + 0,05 m do centro
    - cada linha começa a menos de 1,2 m do centro
    - pelo menos um galho no total
  - **Textura:**
    - `crack_textures(...)` tem 512×512
    - o G cresce do centro para fora (o pixel do centro tem G menor que um pixel de rachadura na borda)
  - **No jogo** (cena do jogo, `start(main, Vector3(6, 0, 6), 2.7, 7)`):
    - `burst` é emitido em 0,8 s ± 2 quadros
    - **placas:**
      - de 7 a 9 placas
      - toda placa usa `material_override == main.arena.ground.material`, com `rest_xz` ligado
    - **mato:** `hide_grass_near` foi chamado e escondeu os tufos do círculo (nenhum tufo visível a menos de raio das placas + 0,2 m)
    - **colisão:** nenhum `CollisionObject3D` dentro do `GroundBreak`
    - **buraco:** `pit_depth()` é 3,0 logo depois do estouro e 0,3 depois de `CRATER_DELAY + CRATER_TIME`
    - **cratera:** no `"crater"`, o ponto mais alto de toda placa fica abaixo de 0,3 m
    - **limpeza:** `clear()` → depois de `FADE_TIME` + 2 quadros, o nó saiu da cena e o mato voltou (as mesmas transformações de antes)
    - **proporcional:** com `height = 5.4`, o raio das placas e o alcance das rachaduras dobram
  - **Em `test_arena_ground.gd`, acrescente:**
    - o código do shader tem `instance uniform bool rest_xz`
    - o chão da arena não liga `rest_xz`
    - `ArenaGround.material` é o material do chão de dentro
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar** `ArenaGround`, `ArenaVegetation`, `Fx.soft_texture`, `GroundBreakShapes`, `GroundBreakMaterials` e `GroundBreak`.
- [ ] **Passo 5: Foto do chão depois e comparar.**
  - Rode a cena `chao` de novo, salvando em `C:/Zombie/saidas/abominacao/chao_depois`.
  - Depois rode `comparar` com as duas fotos. **Esperado: diferença máxima de no máximo 2** (em 255): o chão não mudou.
- [ ] **Passo 6: Rodar** `test_ground_break.gd`, `test_arena_ground.gd`, `test_arena_vegetation.gd` e `test_arena_navigation.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/fx scripts/arena/arena_ground.gd scripts/arena/arena_vegetation.gd scripts/fx.gd tools/boss_shots.gd* tools/tests/test_ground_break.gd* tools/tests/test_arena_ground.gd
git commit -m "Abominação: a terra se abrindo, gerada por código"
```

---

### Tarefa 6: A luta no jogo (`BossFight`), a barra de vida e o atalho 3b

**Arquivos:**
- Criar: `scripts/boss/boss_fight.gd` e `scripts/hud/hud_boss_bar.gd`
- Modificar:
  - `scripts/main.gd`
  - `scripts/hud.gd`
  - `scripts/hud/hud_screens.gd`, só a chamada do `death_subtitle`
- Teste: `tools/tests/test_boss_game.gd` (`--fixed-fps 60`) e `tools/tests/test_hud_layout.gd`

**Interfaces:**
- **Consome:**
  - `Abominacao`, `BossScreen` (Tarefa 4) e `GroundBreak` (Tarefa 5)
  - `Campaign.on_boss_killed`, `skip_to_boss`, `Phases.boss_of` e `main.wants_boss_arg` (Tarefa 2)
  - `Player.refill_ammo` (Tarefa 3)
- **Produz:**
  - **`class_name BossFight extends Node3D`:**
    - **tabela e constantes:**
      - `const BOSSES := {"abominacao": preload("res://scripts/boss/abominacao.gd")}`, a única tabela de bosses (o plano 7 põe o Rei dos Esporos aqui)
      - `const ARRIVAL_DELAY := 1.0` e `ARRIVAL_MESSAGE_TIME := 3.0`
      - `const MIN_GRENADES := 3`
      - `const ARRIVAL_MIN := 6.0` e `ARRIVAL_MAX := 8.0`
      - `const FALLBACK_MIN := 4.0` e `FALLBACK_MAX := 10.0`
      - `const WALL_KEEP := 3.0`
      - `const POINT_TRIES := 40`
    - **sinal:** `signal boss_killed`
    - **variáveis:** `var boss: Abominacao` (`null` até o estouro) e `var ground: GroundBreak`
    - **funções:**
      - `static func title(boss_id: String) -> String`
      - `static func arrival_ok(p: Vector3, cam: Camera3D, height: float) -> bool`
      - `static func pick_arrival_point(player_pos: Vector3, cam: Camera3D, height: float, rng: RandomNumberGenerator) -> Vector3`
      - `func start(p_main: Node, boss_id: String) -> void`
      - `func boss_falling() -> bool`
      - `func bar_alpha() -> float`
      - `func clear() -> void`
      - `func free_now() -> void`: tira o boss e a terra na hora e devolve o mato (para `start_phase` e `start_at_shop`)
  - **`class_name HudBossBar extends RefCounted`:**
    - `static func bar_rect(vs: Vector2) -> Rect2`
    - `static func fill(hp: float, max_hp: float) -> float`
    - `static func draw(hud: Hud) -> void`
  - **`main`:**
    - `var boss_fight: BossFight`
    - `func start_boss_test(n: int) -> void`
- **Como fica:**
  - **O ponto de chegada (`arrival_ok`):**
    - **cabe na tela, inteiro (pedido do Lucas, 17/12):** o centro, 4 pontos na borda das placas e **o alto da cabeça** (o centro mais `height`) passam em `BossScreen.on_screen`
    - **cabe na arena:** está a pelo menos `WALL_KEEP` do muro (`|x|` e `|z|` ≤ `HALF_SIZE - WALL_KEEP`)
    - **longe de obstáculo:** `not ArenaLayout.is_blocked(p, raio das placas + 0.3)`
    - **Por quê:** com a margem de 8%, a cabeça dele (2,7 m) só cabe em cima da tela até uns 4 m do soldado. Então o "em cima" do desenho vale só onde cabe, e quase sempre ele nasce na diagonal ou do lado, inteiro na tela.
  - **Escolher o ponto (`pick_arrival_point`):**
    1. pontos sorteados a 6–8 m, só no meio de cima da tela (direções a até 60° de `-Z`)
    2. senão, qualquer direção a 6–8 m
    3. senão, qualquer direção a 4–10 m
    4. senão, o ponto do soldado mais 6 m para `-Z`, preso dentro da arena e fora dos obstáculos (não deve acontecer; o teste da grade cobre)
  - **`start`:**
    - espera `ARRIVAL_DELAY`
    - escolhe o ponto e abre a terra (`GroundBreak.start(main, ponto, AbominacaoLook.TARGET_HEIGHT, seed)`)
  - **No `burst`:**
    - cria o boss no ponto, em `"rise"`, e o som `boss_roar_long`
    - `main.hud.notify(Abominacao.ARRIVAL_TEXT, ARRIVAL_MESSAGE_TIME)`
    - `player.refill_ammo()` e `player.grenades = maxi(player.grenades, MIN_GRENADES)`, **sem mexer na vida**
    - a barra de vida aparece em 0,4 s
  - **Boss morto:**
    - `boss_killed.emit()`
    - a barra some em 0,6 s
    - `boss_falling()` fica verdadeiro enquanto o boss cai
  - **`clear()`:** limpa a terra (`ground.clear()`). O corpo do boss continua a própria morte.
  - **No `main`:**
    - **`_on_zombie_killed`:** no evento `"boss"`, `pending = 0` e `_start_boss()`, que cria o `BossFight` no `world`, liga `boss_killed` a `_on_boss_killed` e chama `start(self, Phases.boss_of(campaign.phase))`. O `hud.on_kill()` continua para o pulo do número.
    - **`_on_boss_killed`:**
      - `kills += 1` e, se `player.dead`, para aí (Review Focus 1)
      - senão, `campaign.on_boss_killed()`: em `"phase_done"`, `_phase_done()` e `boss_fight.clear()`; em `"won"`, `_win()`
      - não sorteia caixa
    - **Espera da loja:** onde chama `Shop.ready_to_open(_shop_wait, crawlers)`, some 1 aos `crawlers` enquanto `boss_fight != null and boss_fight.boss_falling()`. Assim, a loja só abre depois que ele cai no chão.
    - **`explode`:** além do grupo `"zombies"`, passa pelo grupo `"bosses"` com a mesma conta de dano (`70 + 200 × k`). O boss multiplica sozinho. A conta vira uma função só, usada nos dois grupos.
    - **`start_phase` e `start_at_shop`:** se houver `boss_fight`, chamam `boss_fight.free_now()`, que tira o boss, a terra e devolve o mato na hora, e zeram `boss_fight` (Review Focus 5).
    - **`_ready`:** com `dev_run and wants_boss_arg(args)`, chama `start_boss_test(n)` em vez de `start_at_shop(n)`.
    - **`start_boss_test(n)`:**
      - `start_phase(n)`, `campaign.skip_to_boss()` e `pending = 0`
      - o soldado ganha a AK (`player.give_primary("ak")` e `shop.owned = ["rifle", "ak"]`): a vida de 6.000 foi pensada na AK
      - `_start_boss()`
  - **HUD:**
    - **`Hud._draw`:** chama `HudBossBar.draw(self)` logo depois da fita.
    - **A barra (`HudBossBar`):**
      - `bar_rect`: largura = 0,6 × a largura da fita, altura 9 × `s`, centrada, com o topo em `tape_rect.end.y + 84 × s` (abaixo da faixa de mensagens, que fica em `+62 × s`)
      - o nome `Abominacao.BAR_NAME` vai em `HudStyle.label()`, de tamanho 12 × `s`, cor `CREAM`, acima da barra, alinhado à esquerda
      - fundo `INK` com 60% e enchimento `RED`
      - o pedaço que acabou de perder fica `CREAM` e encolhe em 0,4 s
      - tudo vezes `bar_alpha()`
    - **Morte:** `_draw_death` passa `BossFight.title(Phases.boss_of(c.phase)) if c.state == "boss" else ""` ao `death_subtitle`.

- [ ] **Passo 1: Escrever `test_boss_game.gd`.** Cena do jogo com a fase 3 (`start_phase(3)`).
  - **Fechar a fase:** feche a fase 3 como no plano 3 (`phase_kills = 99` e `_on_zombie_killed(z)`).
    - **Na hora:**
      - `campaign.state == "boss"` e `main.boss_fight != null`
      - a fita mostra 100/100 (`HudTape.row_numbers(campaign) == [3, 100, 100]`)
      - o dinheiro não mudou
    - **Ninguém nasce:** até o boss morrer, `alive_count()` fica 0 (espere 10 s).
  - **A terra se abre:**
    - 1,0 s ± 2 quadros depois do kill, existe um `GroundBreak`
    - o ponto passa em `arrival_ok`, fica a 4–10 m do soldado e passa em `BossScreen.on_screen`
  - **Chegada:** antes do estouro, deixe o soldado com 40 de vida, 0 bala na reserva, o pente vazio e 1 granada. No estouro:
    - existe um `Abominacao` em `"rise"`
    - a faixa mostra `"O ABOMINAÇÃO CHEGOU"`
    - a munição está cheia (pente e reserva)
    - `grenades == 3`
    - **a vida continua 40**
    - com 5 granadas, continua 5
  - **Barra:**
    - `bar_alpha()` chega a 1 em 0,5 s
    - `HudBossBar.fill(boss.hp, Abominacao.MAX_HP)` acompanha o dano: depois de `take_damage(600, ...)`, é 0,9 ± 0,001
  - **Granada pega o boss:** `main.explode(boss.global_position)` tira `(70 + 200) × 4` do boss.
  - **Boss morre → fase fecha:** `boss.take_damage(99999, ...)`.
    - `main.kills` cresce 1.
    - O estado e o dinheiro ficam como o último kill de uma fase sem boss deixaria (plano 3, com o dinheiro da fase 3).
    - Nenhuma caixa (`Pickup`) nova aparece.
    - A loja não abre enquanto `boss_fight.boss_falling()` for verdadeiro, e abre depois.
    - A terra começa a sumir (`ground.stage == "fading"`).
  - **Morte do soldado na luta:**
    - com o boss vivo, `player.take_damage(999)` mostra o subtítulo `"FASE 3 · FALTAVA O ABOMINAÇÃO"` (pegue o texto do jeito que `test_hud_screens.gd` pega)
    - **morte depois do soldado** (Review Focus 1): depois disso, matar o boss não muda `campaign.state` nem `phase`, e a loja não abre
  - **Pausa** (Review Focus 3): no meio do `"crack"` (0,4 s), `get_tree().paused = true` por 60 quadros. O `stage`, o `grow` das rachaduras e a posição do boss não mudam. Despausado, o `burst` vem 0,4 s ± 2 quadros depois.
  - **Troca de fase** (Review Focus 5): no meio da luta, `start_phase(2)`. Não sobra nenhum `Abominacao`, `GroundBreak` ou nó no grupo `"bosses"`; o mato voltou; e `boss_fight == null`.
  - **Grade de chegada:** para o soldado em cada ponto de uma grade de 4 em 4 m dentro da arena (fora dos obstáculos), com a câmera do jogo em cima dele, `pick_arrival_point` devolve um ponto que passa em `arrival_ok`, a 4–10 m.
  - **Atalho 3b:**
    - `start_boss_test(3)` deixa `campaign.state == "boss"`, a arma `"ak"` e um `BossFight` começando
    - a loja não abre
- [ ] **Passo 2: Em `test_hud_layout.gd`, acrescente** a barra nas 3 resoluções (1600×900, 1280×720 e 2560×1080):
  - `bar_rect` cabe na tela
  - o topo do nome (`bar_rect.position.y - 14 × s`) fica abaixo de `tape_rect.end.y + 62 × s`
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar** `BossFight`, `HudBossBar` e as mudanças no `main`, no `Hud` e no `HudScreens`.
- [ ] **Passo 5: Rodar** `test_boss_game.gd`, `test_hud_layout.gd`, `test_phases_game.gd`, `test_shop_game.gd` (plano 3), `test_hud_screens.gd` e `test_hud_hooks.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/boss/boss_fight.gd* scripts/hud/hud_boss_bar.gd* scripts/main.gd scripts/hud.gd scripts/hud/hud_screens.gd tools/tests/test_boss_game.gd* tools/tests/test_hud_layout.gd
git commit -m "Abominação: a luta no jogo, a barra de vida e o atalho 3b"
```

---

### Tarefa 7: Fotos para o Lucas (PARADA)

**Arquivos:**
- Modificar: `tools/boss_shots.gd`

- [ ] **Passo 1: Cenas novas no `tools/boss_shots.gd`.** Todas usam a câmera do jogo com o soldado no meio, a luz da fase 3 (`set_hour(3)`), o HUD ligado e 1600×900.
  - **`terra`:** `start_boss_test(3)`, com o soldado no centro olhando para cima da tela. Salva 6 quadros: `terra_1` a `terra_6`, em 0,3 / 0,7 / 0,95 / 1,4 / 2,6 e 4,5 s depois do começo da terra.
  - **`luta`:** salva `rugido` (no meio do `"warn"`), `investida` (no meio da `"charge"`), `tonto` (depois de bater no obstáculo), `caido` (2 s depois de morrer) e `cratera` (a cratera e as placas assentadas, sem o boss na frente).
  - **`anim <nome>`:** quadros a cada 0,2 s da animação, de lado e com luz própria. Serve para medir os números da Tarefa 4.
- [ ] **Passo 2: Tirar as fotos** em `C:\Zombie\saidas\abominacao\fotos\`.
- [ ] **Passo 3: Conferir você mesmo antes de mostrar:**
  - a terra se abre dentro da tela
  - as placas têm o mesmo asfalto e a mesma cor do chão em volta
  - as rachaduras têm relevo e não brilham
  - o boss sai do buraco, inteiro na tela no fim
  - nenhum tufo de mato atravessa o buraco
  - a poeira é iluminada como o resto da cena
  
  Se algo falhar, ajuste só as constantes e os shaders da Tarefa 5 e tire de novo.
- [ ] **Passo 4: PARADA.** Mostre as fotos ao Lucas e espere o "ok". O que ele pedir de ajuste visual entra aqui, com os testes da Tarefa 5 rodando de novo.
- [ ] **Passo 5: Commit.**
```bash
git add tools/boss_shots.gd
git commit -m "Abominação: fotos da terra se abrindo e da luta"
```

---

### Tarefa 8: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.** Na "Estrutura", ponha:
  - `scripts/boss/`: o Abominação, a luta e o ponto de chegada
  - `scripts/fx/`: a terra se abrindo
  - `scripts/chase_path.gd`
  - `scripts/hud/hud_boss_bar.gd`
  - `tools/boss_shots.gd`
  
  Em "Como jogar", diga que o `Jogar fase.bat` aceita "3b" para começar já no Abominação, com a AK.
- [ ] **Passo 2: Rodar tudo.**
  - todos os testes de `tools/tests/`, com `--fixed-fps 60` nos que pedem
  - `tools/hud_shots.gd`
  - `tools/playtest.gd`
  
  Esperado: todos `OK`, e prints sem erro.
- [ ] **Passo 3: Commit.**
```bash
git add LEIA-ME.md
git commit -m "Abominação: LEIA-ME"
```
- [ ] **Passo 4: Lembrar o Lucas da revisão (obrigatório, pedido dele).** Ainda **não** peça para ele jogar. Diga a ele exatamente isto:

> Terminei a parte 6 (o Abominação, o boss da fase 3), no ramo `abominacao`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo abominacao procurando bugs, seguindo o plano planos/2026-12-17-abominacao-plano.md". Depois da revisão, você joga e aprova.

Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.

**Testes do Lucas:**
- **Pelo atalho:** `Jogar fase.bat` → `3b`.
  - **Chegada:**
    - a terra racha, estoura e ele sai do buraco dentro da tela
    - a faixa diz "O ABOMINAÇÃO CHEGOU" e a barra aparece
    - a munição enche e a vida não
  - **Investida:** desviar, levar uma (vai a 35 de vida e é jogado longe) e fazer ele bater num obstáculo para ver o tonto
  - **Fugir:** ficar longe e ver ele correr atrás
  - **Matar:** com a AK e com granadas
    - ele cai de costas
    - a loja só abre depois que ele cai
    - a cratera some
  - **Morrer:** deixar ele matar o soldado e ver "FASE 3 · FALTAVA O ABOMINAÇÃO"
- **Pela campanha:** uma vez inteira até a fase 3, para sentir a chegada depois dos 100.

**Perguntas:**
- A luta ficou difícil demais ou fácil demais? (vida 6.000; investida tira 65)
- A investida dá para ler? (1 s de aviso)
- A terra se abrindo ficou do tamanho certo e com cara de chão de verdade?
- Os sons combinam? (rugido longo, rugido curto, batida no muro, dor e morte)

**Ajustes:**
- **números da luta:** só nas `const` do `Abominacao` (vida, velocidades, distâncias, tempos e danos)
- **visual da terra:** só nas `const` e nos shaders do `GroundBreak` (Tarefa 5)
- **volume dos sons:** nas chamadas do `sfx`
- **depois de cada ajuste:** rode `test_abominacao.gd`, `test_ground_break.gd` e `test_boss_game.gd`
- **commit:** `"Abominação: ajuste depois de jogar"`

**Quando ele aprovar:** o próximo é o plano 7, o Rei dos Esporos, o boss final da fase 6: `planos/2026-12-17-rei-dos-esporos-plano.md`. Ele reaproveita o `BossFight`, o `BossScreen` e o `GroundBreak`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-rei-dos-esporos-plano.md".
