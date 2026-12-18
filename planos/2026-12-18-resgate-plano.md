# O resgate de helicóptero e a cena final — Plano de implementação (plano 9 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** o fim da campanha. Quando cai o último dos 250 da fase 7:
- **o resgate:** 60 s com a horda voltando, o helicóptero chegando com o atirador, o pouso num canto sorteado e a corrida até a porta
- **a cena final:** a prévia que o Lucas aprovou em 18/12, agora dentro do jogo, do jeito que está no vídeo
- **o fim:** "VOCÊ FOI RESGATADO" e "VOCÊ SOBREVIVEU", o recorde "RESGATADO" e o Enter para jogar de novo

**Arquitetura:**
- **`RescueRules`** (sem cena): os números do resgate e as contas que não precisam do mundo (canto sorteado, textos da fita e da morte).
- **`Campaign`** ganha as etapas `"rescue"` e `"ending"`. O `"won"` passa a chegar só no fim da cena final.
- **`Helicopter`:** o modelo, as hélices virando disco, o piloto, o som em loop, o casco que bloqueia, a fumaça vermelha, a poeira e o vento. Tem também as duas contas de voo, a chegada e a decolagem.
- **`RescuePuppet` e `GunMount`:** transformam um `SoldierRig` em boneco que só segue animação, e põem a M4 nas mãos ou nas costas. São peças da prévia, usadas pelo resgate e pela cena final.
- **`DoorGunner`:** o atirador do resgate. Sentado na porta na chegada, descendo no pouso e de pé ao lado da porta depois. Escolhe o alvo, faz as rajadas e dá o dano.
- **`Rescue`:** junta tudo durante a partida. Cuida da chegada, do pouso, do obstáculo, da seta, da chegada do soldado à porta e da limpeza.
- **`FinalScene`** (o diretor das tomadas), **`FinalBombing`** (caças, bombas e cópias dos bosses) e **`CinemaOverlay`** (faixas, branco, escuro e o texto do fim): a prévia aprovada, dividida em peças.
- **`HudArrow`:** a seta amarela.
- **`BombFx` e `RagdollToss`:** prontos, feitos pelo Opus e aprovados. Só entram no jogo.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`. Os testes que dizem `--fixed-fps 60` levam essa opção.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Fotos e o `stress_test.gd` precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"Resgate de helicóptero e a cena final (plano 9, o último)"**. Leia a seção inteira antes de começar.
- **A prévia aprovada é a referência da cena final.** O script `C:\Zombie\saidas\resgate\cena_final\godot\tools\resgate\cena_final_preview.gd` (aqui, "a prévia") monta e grava a cena. O vídeo é `C:\Zombie\saidas\resgate\cena_final\video\cena_final_previa.mp4`, e o LEIA-ME da pasta lista os tempos, as tomadas e as correções. Leia o LEIA-ME e o vídeo antes da Tarefa 9.
- **Leve as funções da prévia para o jogo; não escreva tudo de novo.** Os números, as câmeras, os tempos e a ordem das coisas ficam iguais. Ao levar, mude só o que este plano diz: classes separadas, sem `TestImmortal`, sem gravação, sem argumentos de linha de comando e sem mexer em campo com `_` de outra classe. A prévia usa 6 deles, e cada um ganha uma troca pública neste plano:

  | Na prévia | No jogo | Onde nasce |
  |---|---|---|
  | `z._play(...)` | `z.play_anim(...)` | Tarefa 2 |
  | `z._stride` | `ZombieLook.stride(z.look)` (já existe) | — |
  | `z._die(dir, false)` | `z.die_whole(dir)` | Tarefa 2 |
  | `rig._stance`, `rig._on_shoulder` (as camadas do jogo) | `rig.set_game_layers(on, fade)` | Tarefa 5 |
  | `SoldierRig._local_aabb(g)` | `SoldierRig.local_aabb(g)` | Tarefa 5 |
  | `main._clear_infected()` | não usa: o corte limpa tudo o que está em `main.zombies_node` (Tarefa 9) | — |

## Estado atual e como continuar
- **Este plano só começa depois do plano 8 (os túneis)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- **Ramo:** crie o ramo `resgate` a partir do `tuneis`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- **Commits:** faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - **do plano 1:** `Campaign` (`start`, `take`, `on_kill`, `tick`, `_close_phase`), `Phases.count()`, `Phases.get_phase(7)["alive"]`, e no `main`: `pending`, `kills`, `_on_zombie_killed`, `_roll_drop`, `_save_record`, `record_now()`, `parse_phase_arg`, `has_phase_arg`
  - **do plano 2:** `Shop.owned`, `Player.give_primary(id)`, `Player.pistol_level`, `Player.refill_ammo()`, `Player.grenades`
  - **do plano 3:** `Tracer` (`STYLES`, `safe_start`), o som `"rifle"` do `Sfx`
  - **do plano 4:** `ArenaLighting` (`apply`, `set_hour`, `go_to_hour`, `lamps`), `DayCycle.hour(7)`, `ArenaLayout` (`HALF_SIZE`, `POSTS`, `CENTER_LIGHTS`, `OBSTACLES`, `INSIDE_DECOR`, `is_blocked`), `ArenaVegetation.hide_grass_near` e `restore_grass`, `ArenaNavigation.bake_now()`, `tools/stress_test.gd`
  - **do plano 6:** `BossFight` (`STICKY_MESSAGE_TIME`, `MIN_GRENADES`, a chegada que enche munição e granadas), `BossScreen.on_screen(cam, pos, margin)`, `AbominacaoLook`, `BossLook`
  - **do plano 7:** `ReiDosEsporos.TEST_WEAPON` (`"bullpup_big"`), `ReiLook`, `SporeJets`, `SporeFog`, `main.start_boss_test(n)` e `wants_boss_arg` (o molde do "7r"), `main._make_zombie(pos)`
  - **do plano 8:** `SpawnPicker` (a horda do resgate sai dos túneis sem mudar nada), `ArenaLayout.TUNNELS` e `in_any_tunnel`, a medida "DirectX 12" (`C:/Zombie/saidas/tuneis/stress_dx12_2.txt` e `_3.txt`), `TestImmortal` (só em testes e ferramentas)
  - **de antes da campanha:** `Intro.BAR_FRAC` e `Intro.BAR_OUT` (as faixas de cinema), `HudStyle` (`stencil`, `label`, `text`, `scale_for`, `YELLOW`, `CREAM`), `HudScreens` (`death_subtitle_of`, `death_footer`), `Checkpoint.retry_phase`
- **Arquivos de fora do projeto** (pré-requisitos; a Tarefa 0 confere). Todos foram feitos ou conferidos pelo Opus e aprovados pelo Lucas entre 17 e 18/12:

  | O quê | De onde | Para onde (no jogo) |
  |---|---|---|
  | helicóptero, camuflado azul-noturno | `C:\Zombie\saidas\resgate\helicoptero\uh1y_camo_azul.glb` | `assets/resgate/uh1y_camo_azul.glb` |
  | caça, camuflado azul-noturno | `C:\Zombie\saidas\resgate\caca\f35_camo_azul.glb` | `assets/resgate/f35_camo_azul.glb` |
  | subida do soldado (5,4 s) e do atirador (12,6 s) | `C:\Zombie\saidas\resgate\subida\godot\subida_soldado.res` e `subida_atirador.res` | `assets/resgate/` |
  | descida e volta do atirador (2,6 s cada) | `C:\Zombie\saidas\resgate\descida\godot\descida_atirador.res` e `volta_atirador.res` | `assets/resgate/` |
  | pose do piloto | `C:\Zombie\saidas\resgate\piloto\godot\piloto.res` | `assets/resgate/` |
  | hélice (12 s, repete sem emenda) | `C:\Zombie\saidas\sons\helicoptero\helicoptero_loop.ogg` | `assets/resgate/sons/` |
  | caças passando | `C:\Zombie\saidas\sons\cacas\jato_1.ogg` e `jato_2.ogg` | `assets/resgate/sons/` |
  | bombas | `C:\Zombie\saidas\sons\bombas\bomba_1.ogg`, `bomba_2.ogg` e `bomba_final.ogg` | `assets/resgate/sons/` |
  | folha da bola de fogo (8×8, 64 quadros) | `C:\Zombie\saidas\resgate\bombardeio\godot\assets\fx\bomba_explosao_8x8.png` | `assets/textures/fx/` |
  | efeito da bomba e corpos voando | `C:\Zombie\saidas\resgate\bombardeio\godot\scripts\fx\` (`bomb_fx.gd`, `bomb_flipbook.gdshader`, `bomb_heat_wave.gdshader`, `ragdoll_toss.gd`) | `scripts/fx/` |
  | o tracer com o estilo `"cine"` | `C:\Zombie\saidas\resgate\cena_final\godot\scripts\tracer.gd` | só o estilo `"cine"` e o bloco dele entram no `scripts/tracer.gd` |
  | a prévia (referência) | `C:\Zombie\saidas\resgate\cena_final\godot\tools\resgate\cena_final_preview.gd` | não entra no jogo |

  - **Por que `assets/resgate/`:** o `test_sound_files.gd` só olha a raiz de `assets/sounds`, e o `test_arena_assets.gd` só olha `assets/models/arena`. Numa pasta própria, os arquivos do resgate não entram nessas regras. O `jato_longe.ogg` não entra: a prévia não usa.
  - **O helicóptero** (espaço dele, medido pelo Opus): origem no chão, embaixo do mastro da hélice grande; nariz para −Z; +X sai pela porta da direita. Os nós são `Corpo`, `HeliceGrande` (gira no eixo Y) e `HelicePequena` (gira no eixo X). A hélice grande tem 14,9 m de ponta a ponta e fica a 4,4 m do chão. O piso fica a 0,9 m.
  - **Os pontos do helicóptero** já medidos (estão na prévia; use os mesmos nomes):

    | Ponto | Valor | Para quê |
    |---|---|---|
    | `CLIMB_ROOT` / `CLIMB_GIRO` | (1,9; 0; −0,78) / −90° | raiz da subida do soldado e do atirador, e da volta |
    | `STAND_ROOT` / `STAND_GIRO` | (2,25; 0; 0,5) / 90° | raiz da descida e do atirador de pé |
    | `PILOT_ROOT` / giro | (0,78; 0; −2,95) / 180° | o piloto |
    | `DOOR` | (3,2; 0; −0,4) | o ponto no chão em frente à porta |
    | `HULL_SIZE` / `HULL_CENTER` | (3; 2,4; 7,3) / (0; 1,2; −1,45) | o casco que bloqueia (a cabine) |
    | `TAIL_SIZE` / `TAIL_CENTER` | (1,4; 2,0; 7,7) / (0; 1,0; 6,05) | o segundo bloqueio: a parte de trás e a cauda (medido pelo Opus no `.glb`: o fundo da cauda fica entre 0,9 e 1,9 m, baixo demais para passar por baixo) |
    | `SMOKE_POS` | (−3,6; 0,1; 4,8) | a fumaça vermelha, do lado de fora da porta oposta, perto da cauda |
    | `FOOTPRINT` | x de −2,24 a 2,24; z de −5,13 a 9,88 | a pegada no chão, do nariz à cauda |

  - **Os 4 cantos não mudam de lugar.** O mastro em (±18,94; 0; ±18,94) foi aprovado na prévia, e o Opus conferiu as câmeras das tomadas nos 4. O Opus também mediu as folgas, que os testes da Tarefa 4 conferem:
    - do retângulo da pegada até o muro: 0,49 m, no canto da cauda do lado de fora (o muro é em 28)
    - as luzes do meio, em (±14; 0; ±14), ficam a 6,99 m do mastro, dentro do raio da hélice (7,45 m), mas são só luz, sem modelo, a 5,5 m de altura, uns 0,9 m acima do disco, e estão apagadas no resgate. Por isso não entram na conta da hélice.
    - os postes ficam a uns 10,7 m do mastro, longe da hélice
    - saindo da porta (o +X do helicóptero), os primeiros 9,5 m estão livres de obstáculo nos 4 cantos

- **Paradas para o Lucas** (pare, mostre e espere o "ok"):
  - na Tarefa 0, se faltar algum arquivo
  - na Tarefa 11, para aprovar as fotos e as medidas de peso tiradas no jogo (só olhar, sem jogar)
  - em qualquer tarefa, se a cena final no jogo sair diferente do vídeo da prévia num ponto que este plano não manda mudar
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - os números do resgate (tempo, horda, corrida, atirador, vento, chegada à porta) e os textos: só no `RescueRules`
    - os 4 cantos do pouso: só em `ArenaLayout.HELI_CORNERS`
    - os pontos e as medidas do helicóptero (`DOOR`, `CLIMB_ROOT`, `HULL_SIZE`…): só no `Helicopter`. A pegada no chão é a exceção, porque a arena precisa dela antes: fica em `ArenaLayout.HELI_FOOTPRINT`, e o `Helicopter.FOOTPRINT` aponta para ela
    - as tomadas, os tempos e as câmeras da cena: só no `FinalScene`, numa tabela como a `SHOTS` da prévia
    - as passadas, as bombas e os corpos voando: só no `FinalBombing`
    - ninguém escreve `if corner == 0`: os 4 cantos passam pelo mesmo código
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo. Os shaders ficam em `const` dentro do `.gd`, como no `arena_ground.gd`. Exceção: os dois `.gdshader` do `BombFx` ficam como vieram (o `scripts/fx/blast_cloud.gdshader` já é assim).
  - **Nada de código morto:** nada de `print` esquecido nem de função que ninguém chama. O `_win()`, o `HudScreens._draw_victory` e o `victory_lines` saem.
  - **Sem cópia:**
    - o boneco que segue animação (`RescuePuppet`) e a M4 nas mãos ou nas costas (`GunMount`) são uma peça só cada, usadas pelo resgate e pela cena final
    - o tiro do atirador (rastro, clarão, som e dano) é um só, `DoorGunner.shoot` (estático), usado pelo atirador do resgate e pelo da cena
    - encher munição e granadas é um só, `Player.top_up(min_grenades)`, usado pela chegada do boss e pelo resgate
    - as faixas de cinema usam `Intro.BAR_FRAC` e `Intro.BAR_OUT`, sem copiar os números
    - o tempo "m:ss" usa o `HudScreens.time_text`
- **O resto não muda:**
  - as fases 1 a 7, os bosses, a loja, os túneis, a abertura e o checkpoint
  - os testes dos planos anteriores continuam passando. Neles só pode mudar o que este plano diz, nos lugares listados na Tarefa 3 e na Tarefa 8 (a vitória mudou de lugar e a tela de vitória saiu). O `test_checkpoint_game.gd` não muda: o Enter de fora da cena final continua como hoje (Tarefa 9).
  - o jogo continua com DirectX 12 (plano 8)
- **Textos exatos** (iguais ao desenho; nenhum texto novo usa a palavra "zumbi"):
  - faixa no começo do resgate: `RESGATE EM 60s`
  - fita durante o resgate: `RESGATE · 0:58` (minutos e segundos que faltam, arredondados para cima, descendo até `RESGATE · 0:01`; no pouso a fita já vira `CORRA PARA O HELICÓPTERO`). Arredondar para cima faz a fita bater com a tela de morte.
  - fita e faixa depois do pouso: `CORRA PARA O HELICÓPTERO`
  - morte antes do pouso: `RESGATE · FALTAVAM 23s`, ou `RESGATE · FALTAVA 1s`
  - morte depois do pouso: `RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO`
  - o fim: `VOCÊ FOI RESGATADO`, depois `VOCÊ SOBREVIVEU`, depois a dica `ENTER PARA JOGAR DE NOVO`
  - na cena final, nenhum outro texto
- **Fora deste plano:**
  - helipad, rádio, menu principal e o som novo da granada
  - a lanterna seguindo o escuro nas outras fases (pergunta que continua aberta no desenho). Aqui ela só apaga no resgate.
- **Conta como falha, mesmo se "funcionar"** (do desenho):
  - **o resgate:**
    - loja depois da fase 7, ou o recorde virar "RESGATADO" antes do fim da cena
    - mais de 450 infectados chamados no resgate, ou mais vivos que o limite da fase 7 (90)
    - o helicóptero pousando no canto mais perto do soldado
    - a vida enchendo no começo do resgate
    - a corrida passando de 6,0 m/s no resgate, ou ficando lenta depois de morrer ou recomeçar
    - o relógio do resgate andando com o Esc
  - **o helicóptero:**
    - a hélice ou o corpo encostando no muro, num poste, num obstáculo ou na boca de um túnel, na chegada ou pousado; o corpo pousado em cima de uma luz do meio
    - o soldado ou um infectado preso dentro do casco, ou infectado atravessando o helicóptero pousado (inclusive pela cauda)
    - o som da hélice sendo cortado por outros sons (ele não pode usar os aparelhos compartilhados do `Sfx`)
    - a fumaça vermelha aparecendo antes do pouso, ou como borrão parado (a regra do Vulkan: partícula escondida até soltar)
  - **o atirador:**
    - atirar em quem não está na tela de quem joga, ou acertar o soldado
    - as mortes dele contando nas MORTES, ou deixando de soltar caixa
    - os infectados indo atrás dele em vez do soldado
  - **a cena final:**
    - qualquer legenda ou texto além dos do fim
    - o Esc pausando a cena, ou o Enter funcionando antes da dica aparecer
    - a cena diferente do vídeo da prévia: tomadas, tempos, câmeras, cores, o atirador acertando os infectados na tela, a horda correndo para baixo do helicóptero na decolagem, a fumaça, a hélice, as placas sem piscar
    - o jogo travando na primeira bomba (o `BombFx.prepare()` não foi chamado antes)
    - o borrão do Vulkan (o jogo tem que estar com DirectX 12)
    - qualquer coisa sobrando depois de recomeçar: helicóptero, atirador, fumaça, seta, caças, bombas, cópias, marcas no chão, corpos, câmera lenta, postes escondidos, a barreira escondida, névoa fraca, névoa dos esporos, a faixa `CORRA PARA O HELICÓPTERO`, lanterna apagada, corrida lenta, o soldado torto, escondido, fora do muro ou sem as camadas da mira
  - **o peso:** o pior quadro da cena final passando de 120 ms, ou a média do `stress_test.gd` caindo mais de 5% contra a medida da Tarefa 0

## Review Focus
Cinco casos que o desenho não descreve e que mais podem pegar quem joga. Cada um ganhou um teste na tarefa dona do código.
1. **O soldado (ou infectados) parado exatamente onde o helicóptero vai pousar:** o vento da hélice o empurra para fora antes de encostar, e ninguém fica preso dentro do casco. Se mesmo assim o soldado estiver dentro da pegada no pouso, é posto na hora na frente da porta; os infectados vão para fora da pegada. Coberto pela Tarefa 7 (`test_rescue_landing.gd`, "parado no pouso").
2. **Esc e Enter na cena final e no texto do fim:** o Esc nunca pausa, o Enter não faz nada até a dica aparecer, e depois começa a fase 1. Coberto pela Tarefa 9 (`test_final_scene.gd`, "Esc e Enter").
3. **O helicóptero atrás da câmera do jogo** (o soldado de costas, longe do canto): a seta fica na beira de baixo da tela apontando para ele, sem inverter, e nunca em cima da fita, da faixa ou dos cantos do HUD. Coberto pela Tarefa 8 (`test_hud_rescue.gd`, "atrás da câmera").
4. **Morrer no resgate e voltar, ou começar outra fase no meio da cena final:** a velocidade do jogo volta a 1, a corrida a 7,8 m/s, a lanterna acende, a luz é a da fase, os bloqueios do pouso somem, o soldado volta de pé dentro da arena, e não sobra nenhum nó do resgate. Coberto pela Tarefa 7 (`test_rescue_game.gd`, "recomeço"), pela Tarefa 9 (`test_final_scene.gd`, "recomeço no meio") e pela Tarefa 10 (`test_final_bombing.gd`, "limpeza").
5. **Textos longos em tela 5:4 (1280×1024) e em janela estreita (1024×768):** `CORRA PARA O HELICÓPTERO` cabe dentro da fita, e `RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO` cabe em 92% da largura, diminuindo a letra se precisar. Coberto pela Tarefa 8 (`test_hud_rescue.gd`, "textos longos").

---

### Tarefa 0: Ramo, arquivos e plano

**Arquivos:**
- Commit: `planos/2026-12-18-resgate-plano.md`, `planos/2026-12-16-campanha-fases-design.md`, `planos/2026-12-16-fases-plano.md` e `planos/2026-12-17-armas-na-mao-plano.md` (os três últimos têm ajustes do Opus ainda sem commit)

- [ ] **Passo 1: Conferir os arquivos de fora.** Existem todos os da tabela "Arquivos de fora do projeto", mais os LEIA-ME de `C:\Zombie\saidas\resgate\` (`helicoptero`, `caca`, `subida`, `descida`, `piloto`, `bombardeio`, `cena_final`) e o vídeo da prévia. **Se faltar algo, pare e avise o Lucas.**
- [ ] **Passo 2: Criar o ramo.** `git checkout tuneis` e `git checkout -b resgate`.
- [ ] **Passo 3: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`. Se algum falhar, pare: o ramo de partida precisa estar limpo.
  - Hoje são 73. Não rode o `test_base.gd` sozinho: ele não tem fim e fica preso.
- [ ] **Passo 4: Medir o jogo de hoje.** Rode o `stress_test.gd` **três vezes**, com janela e sem o limite da tela:
  ```bash
  "<godot console>" --path . --disable-vsync -s res://tools/stress_test.gd -- "C:/Zombie/saidas/resgate/stress_antes_1.txt"
  ```
  e o mesmo com `_2.txt` e `_3.txt`.
  - A primeira não vale: nela o DirectX 12 ainda prepara os desenhos.
  - **No console**, a linha logo depois de `Godot Engine v4.7.2...` tem que dizer `D3D12 12_0 - Forward+`.
  - Anote como **"antes"** a média do `fps_media` das rodadas 2 e 3, e o menor `fps_min` das duas. A Tarefa 11 compara com elas.
  - Uma medida de cada vez, sem mais nada rodando (o PC do Lucas esquenta).
- [ ] **Passo 5: Commit.**
```bash
git add planos/2026-12-18-resgate-plano.md planos/2026-12-16-campanha-fases-design.md planos/2026-12-16-fases-plano.md planos/2026-12-17-armas-na-mao-plano.md
git commit -m "Resgate: plano 9 e desenho"
```

---

### Tarefa 1: As peças prontas no jogo

**Arquivos:**
- Criar (copiando da tabela "Arquivos de fora"): `assets/resgate/` (2 `.glb`, 5 `.res`), `assets/resgate/sons/` (6 `.ogg`), `assets/textures/fx/bomba_explosao_8x8.png`, `scripts/fx/bomb_fx.gd`, `scripts/fx/bomb_flipbook.gdshader`, `scripts/fx/bomb_heat_wave.gdshader`, `scripts/fx/ragdoll_toss.gd`
- Modificar: `scripts/fx/bomb_fx.gd` (`SHEET_PATH`), `scripts/tracer.gd` (o estilo `"cine"`)
- Teste: criar `tools/tests/test_rescue_assets.gd`

**Interfaces:**
- **Consome:** nada novo.
- **Produz:**
  - `BombFx` (`class_name BombFx`, em `scripts/fx/bomb_fx.gd`), como veio: `static func prepare() -> void`, `static func spawn(...)` e os `static var fog_color` e `fog_density`. Só muda `const SHEET_PATH := "res://assets/textures/fx/bomba_explosao_8x8.png"`.
  - `RagdollToss` (`class_name RagdollToss`, em `scripts/fx/ragdoll_toss.gd`), como veio: `static func toss(...)`.
  - `Tracer.STYLES["cine"]` = `{"speed": 170.0, "bolt_len": 6.0, "bolt_width": 0.16, "trail_width": 0.045, "glow": 1.5}`, com o bloco que vira a fita de frente para a câmera quando o estilo é `"cine"` (as 8 linhas que a cópia em `saidas` tem a mais; compare com `diff`).
- **Como fica:**
  - o `BombFx.prepare()` só monta uma vez por sessão: se o `_sheet` já existe, ele não faz nada
  - os `.import` o Godot cria sozinho; abra o editor uma vez sem janela (`"<godot console>" --headless --path . --import`) para os arquivos novos serem importados antes dos testes
  - o `.glb` do helicóptero tem as texturas dentro; depois de importar, confira se as texturas aparecem (a memória do Opus: JPEG com perfil de cor não abre no Godot; estes já foram limpos, mas confira)

- [ ] **Passo 1: Escrever `test_rescue_assets.gd`** (sem cena):
  - **helicóptero:** o `uh1y_camo_azul.glb` carrega e tem os nós `Corpo`, `HeliceGrande` e `HelicePequena`. A caixa do `Corpo` vai mais ou menos do nariz à cauda: o comprimento no eixo Z fica entre 14 e 16 m.
  - **caça:** o `f35_camo_azul.glb` carrega; comprimento entre 15 e 16,5 m.
  - **animações:** as 5 `.res` carregam como `Animation`. Durações, ± 0,05 s: `subida_soldado` 5,4; `subida_atirador` 12,6; `descida_atirador` 2,6; `volta_atirador` 2,6. Todas têm faixas `Skeleton3D:mixamorig_Hips`.
  - **sons:** os 6 `.ogg` carregam como `AudioStream`. O `helicoptero_loop` tem uns 12 s (± 0,5).
  - **bomba:** `BombFx.prepare()` roda sem erro duas vezes seguidas, e a folha carrega do caminho novo.
  - **tracer:** `Tracer.STYLES` tem `"cine"` com os 5 números acima.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: falha nos arquivos que ainda não existem.
- [ ] **Passo 3: Copiar os arquivos, trocar o `SHEET_PATH`, pôr o estilo `"cine"` e importar.**
- [ ] **Passo 4: Rodar** `test_rescue_assets.gd`, `test_sound_files.gd`, `test_arena_assets.gd`, `test_tracer.gd`, `test_fx_tracer.gd` e `test_weapon_shooting.gd` (com `--fixed-fps 60` nos que pedem). Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add assets/resgate assets/textures/fx/bomba_explosao_8x8.png* scripts/fx/bomb_fx.gd* scripts/fx/bomb_flipbook.gdshader* scripts/fx/bomb_heat_wave.gdshader* scripts/fx/ragdoll_toss.gd* scripts/tracer.gd tools/tests/test_rescue_assets.gd*
git commit -m "Resgate: helicóptero, caça, animações, sons e bomba no jogo"
```

---

### Tarefa 2: O soldado e os infectados para o resgate (`Player`, `Zombie`)

**Arquivos:**
- Modificar: `scripts/player.gd`, `scripts/zombie.gd`, `scripts/boss/boss_fight.gd`
- Teste: criar `tools/tests/test_rescue_hooks.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** `Player.SPRINT_SPEED`, `Player.refill_ammo()`, `Player.take_damage`, `Player.burn`, `Player.flashlight`, `Zombie.take_damage`, `Zombie._knock`.
- **Produz:**
  - `Player.sprint_speed: float` (começa em `SPRINT_SPEED`, 7,8). A corrida usa esse campo no lugar da `const`.
  - `Player.untouchable: bool` (começa `false`). Ligado, `take_damage` e `burn` não fazem nada. Não é o modo imortal tirado em 18/12: é só para o resgate e a cena (o soldado não pode morrer na cena). Não use o nome "god".
  - `Player.flashlight_on: bool` (começa `true`). A lanterna aparece só com ele ligado: `flashlight.visible = flashlight_on and (state == "aim" or state == "throw")`. **Pedido do Lucas (18/12):** a lanterna apaga no resgate, quando amanhece e os postes apagam.
  - `Player.top_up(min_grenades: int) -> void`: `refill_ammo()` e granadas no mínimo `min_grenades`. A vida não muda. O `BossFight` passa a usar ele no lugar das duas linhas de hoje.
  - `Zombie.wind(v: Vector3) -> void` e `Player.wind(v: Vector3) -> void`: o vento da hélice. É uma **velocidade** (m/s), não um empurrão: fica guardada, entra uma vez no movimento do próximo quadro de física (só no chão, sem `y`) e é zerada. Não mexe no `_knock` do infectado nem no `_push` do soldado.
    - **Por quê:** o empurrão de hoje perde 12 m/s por segundo no infectado e 20 no soldado (`PUSH_DECAY`). Um vento de até 7 m/s somado nele a cada quadro some antes de mover alguém.
    - quem quer vento chama `wind` todo quadro; parou de chamar, parou o vento
    - infectado morto, ou ainda saindo do chão, não pega vento
  - `Zombie.take_damage(amount: float, dir: Vector3, at: Vector3, knock := 1.6, source := "") -> void` e `var last_hit_by := ""`: todo dano grava quem deu (`take_damage` grava o `source`; `explode_damage` grava `""`). O sinal `killed` continua saindo dentro do `take_damage`, então quem escuta já lê o `last_hit_by` certo.
  - `Zombie.play_anim(name: String, blend := 0.2) -> void`: a forma pública do `_play`, com o mesmo padrão de 0,2 s (a prévia conta com ele).
  - `Zombie.die_whole(dir: Vector3) -> void`: a forma pública do `_die(dir, false)` (morrer inteiro, não pela granada), para os corpos que a bomba joga longe.

- [ ] **Passo 1: Escrever `test_rescue_hooks.gd`** (cena do jogo, `start_phase(1)`, `pending = 0`):
  - **corrida:** com `sprint_speed = 6.0` e o Shift, a velocidade no chão para em 6,0 m/s (± 0,1). Voltando para 7,8, para em 7,8.
  - **intocável:** com `untouchable = true`, `take_damage(500)` e `burn(500)` não mudam a vida nem matam. Desligado, o dano volta a valer.
  - **lanterna:** com `flashlight_on = false` e mirando, a lanterna fica apagada. Ligado e mirando, acesa.
  - **encher:** com 3 de 30 no pente, reserva 0, 1 granada e 40 de vida, `top_up(3)` deixa o pente e a reserva cheios, 3 granadas e 40 de vida. Com 5 granadas, ficam 5.
  - **vento no infectado:** um infectado parado (velocidade 0) com `wind(Vector3(7, 3, 0))` a cada quadro por 1 s anda uns 7 m em +X (± 0,5), não sobe, e para no quadro em que o vento para.
  - **vento no soldado:** o soldado parado, sem tecla, com `wind(Vector3(0, 0, 4))` a cada quadro por 1 s anda uns 4 m em +Z (± 0,5) e para quando o vento para. O empurrão de hoje (`push`) continua igual (o `test_player_push.gd` passa).
  - **quem acertou:** `take_damage(..., source = "atirador")` grava `"atirador"`; o `explode_damage` depois grava `""`. Escutando `killed`, o `last_hit_by` lido no sinal é o do golpe que matou.
  - **morrer inteiro:** `die_whole(Vector3.RIGHT)` deixa o estado `"dead"`, tira do grupo `"zombies"` e não cria metade rastejando.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Rodar** `test_rescue_hooks.gd`, `test_no_god_mode.gd`, `test_player_push.gd`, `test_player_burn.gd`, `test_boss_game.gd` e `test_rei_fight.gd` (com `--fixed-fps 60` nos que pedem). Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/player.gd scripts/zombie.gd scripts/boss/boss_fight.gd tools/tests/test_rescue_hooks.gd*
git commit -m "Resgate: corrida, intocável, lanterna e vento para o resgate"
```

---

### Tarefa 3: A campanha e a horda do resgate (`RescueRules`, `Campaign`, `main`)

**Arquivos:**
- Criar: `scripts/rescue/rescue_rules.gd`
- Modificar: `scripts/campaign.gd`, `scripts/main.gd`, `scripts/arena/arena_lighting.gd`, `scripts/arena/arena_layout.gd` (os 4 cantos), `Jogar fase.bat`
- Teste: criar `tools/tests/test_rescue_rules.gd` (sem cena) e `tools/tests/test_rescue_game.gd` (`--fixed-fps 60`); mudar `test_campaign.gd`, `test_phases_game.gd` e `test_shop_game.gd`

**Interfaces:**
- **Consome:** da Tarefa 2, `Player.sprint_speed`, `flashlight_on`, `top_up`.
- **Produz:**
  - `class_name RescueRules extends RefCounted` (`scripts/rescue/rescue_rules.gd`):
    - `const TIME := 60.0`, `TAPE_HOLD := 2.0` (a fita fica 250/250 por 2 s), `START_CALL := 12` (o começo da fase 7), `PER_KILL := 2`, `TOTAL := 450` (Lucas, 17/12), `SPRINT := 6.0`, `MIN_GRENADES := 3`
    - `const START_MESSAGE := "RESGATE EM 60s"`, `START_MESSAGE_TIME := 3.0`, `RUN_TEXT := "CORRA PARA O HELICÓPTERO"`
    - `const LIGHTS_OFF_TIME := 2.0` (os postes apagam aos poucos)
    - `static func pick_corner(rng: RandomNumberGenerator, soldier: Vector3) -> int`: sorteia um índice de `ArenaLayout.HELI_CORNERS` entre os 3 que não são o mais perto do soldado (a distância é até o mastro, no chão)
    - `static func tape_text(camp: Campaign) -> String`: `""` enquanto a fita mostra 250/250 (os 2 primeiros segundos), `"RESGATE · " + HudScreens.time_text(ceilf(camp.rescue_left))` depois (arredondado para cima: o primeiro é `0:58` e o último `0:01`), e `RUN_TEXT` depois do pouso. Fora do resgate, `""`.
    - `static func death_text(left: float, landed: bool) -> String`: `"RESGATE · FALTAVAM %ds"` com `ceil(left)`, `"RESGATE · FALTAVA 1s"` quando dá 1, e `"RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO"` quando `landed` ou `left <= 0`.
  - `ArenaLayout.HELI_CORNERS: Array[Dictionary]`: `{"mast": Vector3, "yaw_deg": float}` para os 4 cantos. O mastro fica em (±18,94; 0; ±18,94) e o giro deixa a porta (+X do helicóptero) virada para o meio: `yaw_deg = rad_to_deg(atan2(sz, -sx))`, com `sx` e `sz` os sinais do canto. Dá 135° em (+,+), −135° em (+,−), −45° em (−,−) e 45° em (−,+). O canto (+,+) é o da prévia. **Não mude estes pontos** (aprovados na prévia; ver "Os 4 cantos não mudam de lugar").
  - `static func ArenaLayout.heli_rest(corner: int) -> Transform3D`: `Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), mast)`.
  - `Campaign`:
    - estados `"fight" | "boss" | "shop" | "break" | "rescue" | "ending" | "won"` (atualize o comentário)
    - `var rescue_left := 0.0`, `var rescue_called := 0`, `var landed := false`; o `start(n)` zera os três
    - `_close_phase()` na última fase: `done_phase = phase`, `state = "rescue"`, `rescue_left = RescueRules.TIME`, `rescue_called = 0`, `landed = false`, devolve `"rescue"`. As outras fases não mudam.
    - `take(n)` no `"rescue"`: chama até `RescueRules.TOTAL - rescue_called` e soma em `rescue_called` (o `called` da fase não muda). No `"ending"` e no `"won"`, devolve 0.
    - `on_kill()` no `"rescue"`: devolve `"rescue_kill"` sem mexer no `phase_kills` (a fita fica 250/250). Fora de `"fight"` e `"rescue"`, `""` como hoje.
    - `tick(delta)` no `"rescue"`: `rescue_left` desce até 0 (nunca negativo); o `time` continua contando no resgate e na cena.
    - `func land() -> void` (`landed = true`), `func start_ending() -> void` (`state = "ending"`), `func finish() -> void` (`state = "won"`)
    - `func skip_to_rescue() -> void`: só na última fase; `phase_kills` e `called` no total da fase e `_close_phase()`. Para o "7r".
  - `main`:
    - `_on_zombie_killed(z)`: `kills += 1` só quando `z.last_hit_by != "atirador"` (na Tarefa 6 vira `DoorGunner.SOURCE`). No `match`: `"rescue"` (o 250º) → `_roll_drop` e `_start_rescue()`; `"rescue_kill"` → `pending += campaign.take(RescueRules.PER_KILL)` e `_roll_drop`. O `"won"` sai do `match`.
    - `_on_fight_over`: o ramo `"won": _win()` também sai (a fase 7 não tem boss, e o `_win()` some na Tarefa 9)
    - a horda nasce em `"fight"` e em `"rescue"`, com o mesmo limite de vivos da fase 7
    - `func _start_rescue() -> void`: `pending = campaign.take(RescueRules.START_CALL)`, `player.top_up(RescueRules.MIN_GRENADES)`, `player.sprint_speed = RescueRules.SPRINT`, `player.flashlight_on = false`, os postes apagando (abaixo) e `hud.notify(RescueRules.START_MESSAGE, RescueRules.START_MESSAGE_TIME)`. Na Tarefa 7, ele também cria o `Rescue`.
    - `func _end_rescue() -> void`: `player.sprint_speed = Player.SPRINT_SPEED`, `player.flashlight_on = true`, `player.untouchable = false`. O `start_phase` e o `start_at_shop` chamam ele **primeiro**, antes do resto. A Tarefa 7 e a Tarefa 9 acrescentam linhas nele.
    - `static func parse_phase_arg(args)` tira o `b` **ou** o `r` do fim; `static func wants_rescue_arg(args: PackedStringArray) -> bool` (verdadeiro só para `--fase=7r`, a última fase)
    - `func start_rescue_test() -> void`: `start_phase(Phases.count())`, `campaign.skip_to_rescue()`, `shop.owned.assign(["rifle", ReiDosEsporos.TEST_WEAPON])`, `player.give_primary(ReiDosEsporos.TEST_WEAPON)`, `player.pistol_level = 2` (o desenho: "com o bullpup grande e a pistola nível 2") e `_start_rescue()`. No `_ready`, o 7r entra antes do 3b: `if dev_run and wants_rescue_arg(args): start_rescue_test()`.
  - `ArenaLighting.go_to(h: Dictionary, duration: float) -> void`: troca aos poucos do que está na tela até `h`. O `go_to_hour(phase, duration)` passa a ser `go_to(DayCycle.hour(phase), duration)`.
    - o resgate usa uma **cópia** da hora (a tabela do `DayCycle` é `const` e não aceita escrita): `var h := DayCycle.hour(Phases.count()).duplicate()`, `h["lamps"] = 0.0` e `lighting.go_to(h, RescueRules.LIGHTS_OFF_TIME)`
  - `Jogar fase.bat`: a pergunta vira, só com letras sem acento, `Comecar em qual fase (1 a 7, 3b para o Abominacao, 6b para o Rei dos Esporos ou 7r para o resgate)? `
- **Como fica:**
  - a vitória de hoje (o 250º da fase 7 ganha) deixa de existir aqui. Até a Tarefa 9, o resgate fica esperando no chão depois dos 60 s; é o estado do meio, e os testes desta tarefa não passam dele.
  - o recorde continua "FASE 7" no resgate (o `record_now()` não muda)

- [ ] **Passo 1: Escrever `test_rescue_rules.gd`** (sem cena):
  - **canto:** com o soldado em cima de cada um dos 4 cantos, 400 sorteios nunca dão aquele canto, e os outros 3 saem todos.
  - **fita:** com `rescue_left` 60,0 e 58,5 → `""`; 57,9 → `"RESGATE · 0:58"`; 22,2 → `"RESGATE · 0:23"` (igual à tela de morte); 0,4 → `"RESGATE · 0:01"`; com `landed` → `"CORRA PARA O HELICÓPTERO"`; no `"fight"` → `""`.
  - **morte:** `death_text(22.2, false)` → `"RESGATE · FALTAVAM 23s"`; `(0.5, false)` → `"RESGATE · FALTAVA 1s"`; `(0.0, false)` e `(30.0, true)` → a frase do helicóptero.
  - **campanha:** fechando a fase 7, `on_kill()` devolve `"rescue"`, o estado é `"rescue"`, `rescue_left == 60` e `HudTape.row_numbers` dá `[7, 250, 250]`. Depois, `on_kill()` dá `"rescue_kill"` e o `phase_kills` não muda. `take(12)` dá 12; somando `take(2)` sem parar, o total chamado para em 450 e depois dá 0. `tick(70)` deixa `rescue_left == 0` e `time` com 70 a mais. `start_ending()` → `"ending"` e `take` dá 0; `finish()` → `"won"`.
  - **as outras fases:** fechar as fases 1 a 6 continua igual.
  - **atalho:** `parse_phase_arg(["--fase=7r"]) == 7`, `has_phase_arg(["--fase=7r"])` verdadeiro (é isso que faz do 7r uma partida de teste, que nunca grava o recorde), `wants_rescue_arg(["--fase=7r"])` verdadeiro, `wants_rescue_arg(["--fase=6r"])` e `(["--fase=7"])` falsos, `wants_boss_arg(["--fase=7r"])` falso.
  - **cantos:** `HELI_CORNERS` tem 4 cantos com os giros acima (± 0,01°), e `heli_rest(0)` tem a origem no mastro (18,94; 0; 18,94).
- [ ] **Passo 2: Mudar os testes antigos** (só estas verificações):
  - `test_campaign.gd:71` (`last = "won" if n == 7`) passa a esperar `"rescue"`, e as verificações de `:101` a `:113` ("a 250ª ganha" e o que vem depois) passam a falar do resgate: estado `"rescue"`, sem loja, e o `"won"` só depois de `finish()`
  - `test_phases_game.gd:161-177` (`_test_cap_and_victory`): fechar a 7 leva ao `"rescue"`, sem loja, com o soldado ainda andando; o resto do teste (o soldado travado, a granada que não mata e o Esc que não pausa) muda para o fim da cena e vai para o `test_final_scene.gd` na Tarefa 9
  - `test_phases_game.gd:195-205` ("zerou" e "nunca grava um recorde menor", com o recorde 8 ao fechar a 7): fechar a 7 deixa o recorde em 7, então as três verificações esperam 7 (`record_now() == 7`, e `_record_text() == "7"` nas linhas 198 e 205). O 8 vai para o `test_final_scene.gd`.
  - `test_phases_game.gd:252-265` (Enter recomeça depois de ganhar): sai daqui e vai para o `test_final_scene.gd`, com o Enter depois da dica
  - `test_phases_game.gd:79` e `test_campaign.gd:156-164`: entram os casos do `7r`
  - `test_shop_game.gd:209-214` (`_test_last_phase`, "a fase 7 ganha"): a fase 7 leva ao resgate, sem loja
- [ ] **Passo 3: Escrever `test_rescue_game.gd`** (cena do jogo, molde do `test_rei_fight.gd`; feche a 7 com `phase_kills = 249` e `_on_zombie_killed`):
  - **começo:** estado `"rescue"`; a faixa mostra `RESGATE EM 60s`; `pending == 12`; sem loja nem `shop_opened`; munição cheia e 3 granadas (com 1 antes); a vida igual (com o `TestImmortal` desligado); `sprint_speed == 6.0`; a lanterna apagada; os postes apagados em uns 2 s (`lighting.lamps == 0`).
  - **horda:** com `pending` alto, os vivos nunca passam de 90; cada morte do soldado soma 1 nas MORTES e chama mais 2, até 450.
  - **pausa:** `paused = true` por 2 s de quadros: `rescue_left` não muda.
  - **recomeço:** `start_phase(3)` no meio do resgate: estado `"fight"`, `sprint_speed == 7.8`, lanterna acesa, luz da fase 3, `rescue_left`, `rescue_called` e `landed` zerados. E o mesmo com `start_at_shop(4)`.
  - **atalho 7r** (molde do 3b e do 6b, que chamam `start_boss_test` direto; um teste não consegue pôr `--fase=7r` na linha de comando): `start_rescue_test()` deixa o estado `"rescue"`, a bullpup grande na mão, `pistol_level == 2`, `pending == 12` e nada de loja.
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar.**
- [ ] **Passo 6: Rodar** `test_rescue_rules.gd`, `test_rescue_game.gd`, `test_campaign.gd`, `test_phases_game.gd`, `test_shop_game.gd`, `test_checkpoint_game.gd`, `test_boss_game.gd`, `test_rei_fight.gd`, `test_day_game.gd`, `test_arena_lighting.gd` e `test_hud_hooks.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/rescue/rescue_rules.gd* scripts/campaign.gd scripts/main.gd scripts/arena/arena_lighting.gd scripts/arena/arena_layout.gd "Jogar fase.bat" tools/tests/test_rescue_rules.gd* tools/tests/test_rescue_game.gd* tools/tests/test_campaign.gd tools/tests/test_phases_game.gd tools/tests/test_shop_game.gd
git commit -m "Resgate: a etapa do resgate na campanha, a horda até 450 e o atalho 7r"
```

---

### Tarefa 4: Os 4 cantos do pouso e a arena (`ArenaLayout`, `Arena`, `ArenaNavigation`)

**Arquivos:**
- Modificar: `scripts/arena/arena_layout.gd`, `scripts/arena/arena.gd`, `scripts/arena/arena_navigation.gd`, `scripts/arena/arena_lighting.gd`
- Teste: criar `tools/tests/test_heli_corners.gd` (sem cena); acrescentar no `test_arena_navigation.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** da Tarefa 3, `ArenaLayout.HELI_CORNERS` e `heli_rest`; `ArenaLayout.POSTS`, `CENTER_LIGHTS`, `OBSTACLES`, `TUNNELS`, `HALF_SIZE`, `WALL_HEIGHT`, `is_blocked`; `ArenaVegetation.hide_grass_near` e `restore_grass`.
- **Produz:**
  - `static var _temp_blocks: Array` com `static func add_temp_block(xf: Transform3D, rect: Rect2) -> void` e `static func clear_temp_blocks() -> void`: pegadas que valem só enquanto o helicóptero está pousado. O `rect` é a pegada no espaço do helicóptero (x e z). O `is_blocked` passa a contar elas. Como são `static`, elas sobrevivem a recarregar a cena: a **primeira linha** do `Arena.build()` é `ArenaLayout.clear_temp_blocks()` (o mato é plantado antes do caminho e usa o `is_blocked`).
  - `Arena.set_posts_visible(on: bool) -> void`: guarda os 6 postes ao montar e esconde ou mostra todos (a cena final esconde do corte da tomada 5 até o bombardeio).
  - `Arena.hide_decor_under(xf: Transform3D, rect: Rect2) -> void` e `Arena.restore_decor() -> void`: escondem os enfeites de `INSIDE_DECOR` que ficam embaixo do helicóptero pousado (no canto (+,+) é o saco de lixo em (18,3; 21)) e mostram de novo.
  - `ArenaLighting.set_leaves(on: bool) -> void`: liga e desliga as folhas que o vento leva (o nó `"Leaves"`). Na cena final elas ficam escondidas: de perto viravam quadradinhos marrons no céu.
  - `ArenaLayout.HELI_FOOTPRINT := Rect2(-2.24, -5.13, 4.48, 15.01)`: a pegada do helicóptero no espaço dele (o `x` do `Rect2` é o x do helicóptero, e o `y` do `Rect2` é o z dele), do nariz à cauda
  - `static func heli_outline(corner_xf: Transform3D) -> PackedVector3Array`: os 4 cantos da pegada no mundo (para o obstáculo do caminho)
  - `ArenaNavigation.bake_async(obstruction := PackedVector3Array(), obstruction_height := 0.0) -> void`: refaz o caminho sem travar o jogo.
    - faz a leitura da arena na linha principal (`NavigationServer3D.parse_source_geometry_data`)
    - quando vier uma pegada, soma ela como obstáculo projetado: `add_projected_obstruction(obstruction, 0.0, obstruction_height, false)`. O `false` é de propósito: assim o raio dos infectados (`AGENT_RADIUS`) é somado em volta, e eles passam a 0,6 m do helicóptero em vez de raspar nele (conferido na documentação do Godot)
    - depois, `NavigationServer3D.bake_from_source_geometry_data_async`, e o resultado vai para a região no fim (com `call_deferred`)
    - os mesmos `AGENT_RADIUS` e `CELL_SIZE` do `bake_now()`
    - `var _generation := 0`: o `bake_now()` e o `bake_async()` somam 1 nele e zeram o `_ready_latched`. O resultado que chega depois só entra se a geração ainda for a dele e a região ainda existir. Assim um caminho velho (com o buraco do helicóptero) nunca cobre um novo, e recarregar a cena no meio não dá erro.
- **Como fica:** o Opus já conferiu na prévia que, nos 4 cantos, nenhuma câmera das tomadas cai dentro de obstáculo, túnel ou poste. Este teste confere o pouso e a chegada.

- [ ] **Passo 1: Escrever `test_heli_corners.gd`** (sem cena):
  - **giro:** em cada canto, o +X do helicóptero aponta para o meio (o produto com a direção até (0, 0, 0) passa de 0,7).
  - **cabe:** a pegada do helicóptero (`HELI_FOOTPRINT`) fica toda dentro da arena, a pelo menos 0,4 m do muro (o Opus mediu 0,49 m; o muro é em `HALF_SIZE`).
  - **não encosta:** a pegada, aumentada em 0,5 m, não encosta em obstáculo, boca de túnel, poste nem no ponto no chão das luzes do meio. O disco da hélice (raio de 7,45 m em volta do mastro) fica a pelo menos 1 m de cada poste. As luzes do meio ficam fora da conta do disco (são só luz, sem modelo, e estão apagadas no resgate; ver "Os 4 cantos não mudam de lugar").
  - **a porta é livre:** o ponto `DOOR` (3,2; 0; −0,4) de cada canto e os 6 m em linha reta saindo da porta (o +X do helicóptero) não estão bloqueados (`is_blocked` com margem 0,5). Use o `DOOR` como número no teste: a `const` dele nasce na Tarefa 5.
  - **bloqueio de pouso:** depois de `add_temp_block(heli_rest(0), HELI_FOOTPRINT)`, o mastro do canto 0 fica bloqueado e o dos outros não. Depois de `clear_temp_blocks()`, nenhum.
  - **Se algum destes falhar, não mexa nos cantos:** pare e avise o Lucas (os cantos são os da prévia aprovada).
- [ ] **Passo 2: Acrescentar no `test_arena_navigation.gd`**:
  - **"casco":** com `heli_outline(heli_rest(0))` e altura 2,4 no `bake_async`, depois de pronto, o caminho de um ponto do lado do nariz até o lado da cauda contorna a pegada (nenhum ponto do caminho dentro dela aumentada em 0,5 m). Sem o obstáculo, refazendo, o caminho passa reto de novo.
  - **"caminho velho":** `bake_async` com a pegada e, logo em seguida, `bake_now()` sem ela. Depois que o resultado do `bake_async` chegar (espere uns quadros), o caminho reto pela pegada antiga continua existindo.
  - **"recarregar":** a mesma cena com `ArenaLayout.add_temp_block` ligado e, depois, um `Arena.build()` novo: nenhum bloqueio temporário sobra, e o mato nasce também em cima da pegada antiga.
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar.**
- [ ] **Passo 5: Rodar** `test_heli_corners.gd`, `test_arena_navigation.gd`, `test_tunnels_layout.gd`, `test_arena_assets.gd`, `test_tunnel_game.gd`, `test_day_game.gd` e `test_arena_lighting.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/arena/arena_layout.gd scripts/arena/arena.gd scripts/arena/arena_navigation.gd scripts/arena/arena_lighting.gd tools/tests/test_heli_corners.gd* tools/tests/test_arena_navigation.gd
git commit -m "Resgate: os 4 cantos do pouso, o bloqueio do helicóptero e o caminho refeito sem travar"
```

---

### Tarefa 5: O helicóptero (`Helicopter`, `RescuePuppet`, `GunMount`)

**Arquivos:**
- Criar: `scripts/rescue/helicopter.gd`, `scripts/rescue/rescue_puppet.gd`, `scripts/rescue/gun_mount.gd`
- Modificar: `scripts/soldier_rig.gd` (duas funções públicas para a prévia não mexer em campo com `_`)
- Teste: criar `tools/tests/test_helicopter.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** `ArenaLayout.heli_rest`, `HELI_FOOTPRINT`; `SoldierRig` (`ik`, `overlay`, `hand_grip`, `skel`); `Player.PLAYER_RENDER_LAYER`; `Weapons.darken`.
- **Produz:**
  - `SoldierRig.set_game_layers(on: bool, fade := 0.0) -> void`: liga ou desliga as camadas que o jogo põe por cima da animação (`ik`, `_stance`, `overlay` e `hand_grip`: o `active` e a força, `influence`, de 0 a 1) e o `_on_shoulder`. Com `fade > 0`, a força vai até o fim nesse tempo, e só então o `active` desliga (é o que o `_start_climb` da prévia faz em 0,3 s). Ligar volta tudo com força 1.
  - `static func SoldierRig.local_aabb(root: Node3D) -> AABB`: a forma pública do `_local_aabb` (o `_local_aabb` passa a chamar ela, ou vira ela).
  - `class_name RescuePuppet extends RefCounted` (`scripts/rescue/rescue_puppet.gd`), levado de `_puppet`, `_add_anims` e `_root_xf` da prévia:
    - `const ANIMS := "res://assets/resgate/"`
    - `static func make(rig: SoldierRig) -> void`: `rig.set_game_layers(false)` e esconde a arma do jogo. Quem manda é a animação.
    - `static func release(rig: SoldierRig) -> void`: desfaz o `make` todo: `rig.set_game_layers(true)`, a arma do jogo aparece e a biblioteca `"r"` sai (para o soldado de verdade voltar a jogar quando a cena acaba no meio)
    - `static func add_anims(rig: SoldierRig, names: Array[String], looped: Array[String]) -> void`: biblioteca `"r"`
    - `static func root_xf(pos: Vector3, giro: float) -> Transform3D`
  - `class_name GunMount extends SkeletonModifier3D` (`scripts/rescue/gun_mount.gd`): a classe de dentro da prévia, **como ela é**. Ela trabalha no `_process_modification_with_delta`, depois da animação e das mãos, e por isso entra como o **último filho** do `rig.skel`.
    - `func set_mode(m: String, blend := 0.0, from := Transform3D.IDENTITY, use_from := false) -> void`, com `m` em `"hidden"` (o começo), `"hands"`, `"hand_r"` e `"back"`. A passagem para as costas vai em arco, longe da cabeça; o `_start_climb` usa `set_mode("back", 0.45, de_onde_estava, true)`.
    - `static func attach(rig: SoldierRig, parent: Node) -> GunMount`: o `_mount` da prévia. Faz a M4 (o `_make_m4_template` e o `_make_m4`: o modelo é medido uma vez com `SoldierRig.local_aabb` e copiado), põe o suporte dela em `parent` (nunca no mundo solto: assim quem apaga o `parent` apaga a M4) e o `GunMount` como último filho do `rig.skel`.
  - `class_name Helicopter extends Node3D` (`scripts/rescue/helicopter.gd`):
    - `const SCENE := "res://assets/resgate/uh1y_camo_azul.glb"`, `LOOP := "res://assets/resgate/sons/helicoptero_loop.ogg"`
    - os pontos da tabela de "Arquivos de fora" (`CLIMB_ROOT`, `CLIMB_GIRO`, `STAND_ROOT`, `STAND_GIRO`, `PILOT_ROOT`, `DOOR`, `HULL_SIZE`, `HULL_CENTER`, `TAIL_SIZE`, `TAIL_CENTER`, `SMOKE_POS`) e `const FOOTPRINT := ArenaLayout.HELI_FOOTPRINT`
    - `const ROTOR_STEP := PI * 0.5 - 0.07` (o quanto o disco gira por quadro: com isso o véu da hélice parou de piscar na prévia)
    - `static func prewarm() -> void`: carrega o modelo, as 5 animações e o som, e monta e apaga um helicóptero (o modelo tem 10,6 MB: sem isso, o jogo engasga no 250º). A Tarefa 7 põe a chamada no `main._ready`.
    - `func build() -> void`: o modelo; o disco borrado das duas hélices (o `_rotor_disc` da prévia, com o shader numa `const`; o de trás mais fraco); o piloto (`SoldierRig` + `RescuePuppet` + `piloto.res` parado, em `PILOT_ROOT`); os dois bloqueios, **filhos do helicóptero** (`StaticBody3D` na camada 1: a cabine com `HULL_SIZE` em `HULL_CENTER` e a cauda com `TAIL_SIZE` em `TAIL_CENTER`), desligados até o pouso
    - `func set_hull(on: bool) -> void`: liga e desliga os dois bloqueios
    - `var loop_3d: AudioStreamPlayer3D`: a hélice no jogo, com posição (`unit_size` 16, `max_distance` 250, −6 dB, no barramento de sempre). É um aparelho próprio, nunca o do `Sfx`, para não ser roubado.
    - `func door_point() -> Vector3`: `global_transform * DOOR`
    - `static func arrival_xf(rest: Transform3D, before: float) -> Transform3D`: onde ele está faltando `before` segundos para encostar (regras abaixo)
    - `const RISE_TIME := 3.0` (a subida devagar de 3 m antes de ir embora; na prévia é `LIFT1 − LIFT0`) e `const TAKEOFF_DT := 1.0 / 60.0`
    - `static func takeoff_track(rest: Transform3D, duration: float) -> Array[Transform3D]`: a decolagem da prévia (`_update_heli`), passo a passo, de `TAKEOFF_DT` em `TAKEOFF_DT`, por `duration` segundos desde que ele começa a subir. Até `RISE_TIME`, a subida de 3 m com o nariz balançando. Depois, as mesmas contas da prévia, na mesma ordem (o giro antes da posição): 32 m/s para a frente em 5,5 s, sobe 5,5 m/s, curva de 16°/s, nariz −9°, inclinação de 14°. O giro de partida é o de `rest`.
      - **Por que passo a passo:** na prévia a saída é somada quadro a quadro, e o caminho muda com o tamanho do passo (até 0,7 m em 8 s). Com o passo fixo, o caminho é sempre o mesmo, em qualquer quadro por segundo.
    - `static func track_at(track: Array[Transform3D], since: float) -> Transform3D`: o ponto do caminho em `since`, misturando os dois passos vizinhos. Quem decola calcula o caminho uma vez e só lê dele.
    - `func spin() -> void`: gira as hélices e os discos **um** `ROTOR_STEP`. Quem dirige o helicóptero chama uma vez por quadro, e só um dirige por vez (o `Rescue` na partida, o `FinalScene` na cena).
    - `static func make_smoke() -> CPUParticles3D`: a fumaça vermelha de sinalizador, com os números do `_build_smoke` da prévia. Sai escondida e sem soltar (a regra do Vulkan: partícula que nasce parada desenha lixo). **Quem usa põe ela no mundo**, em `rest * SMOKE_POS`, nunca dentro do helicóptero: na decolagem ela fica no chão, como na prévia.
    - `static func make_dust() -> CPUParticles3D`: a poeira do vento da hélice, um anel de poeira no chão. Também sai escondida e sem soltar, e também fica no mundo, no chão embaixo do mastro.
- **Como fica a chegada** (`arrival_xf`, decisão do Opus; o desenho deixa a curva com quem constrói):
  - `out` é a direção no chão do meio da arena até o mastro (a diagonal do canto, para fora)
  - pontos de passagem, em segundos antes do pouso → (quanto fora do mastro, na direção `out`; altura da base):

    | faltando | fora do mastro | altura |
    |---|---|---|
    | 20 s | 140 m | 35 m |
    | 15 s | 60 m | 25 m |
    | 8 s | 10 m | 16 m |
    | 4 s | 0 m | 6 m |
    | 0 s | 0 m | 0 m |

  - entre os pontos, duas curvas separadas, uma para "fora do mastro" e outra para a altura, cada uma uma cúbica de Hermite por trecho:
    - a velocidade em cada ponto de passagem é a média das inclinações dos dois trechos vizinhos; nos 20 s, a inclinação do primeiro trecho
    - "fora do mastro" chega aos 4 s com velocidade 0 e fica em 0 até o pouso
    - a altura chega aos 0 s com velocidade 0 (pouso macio)
    - o Opus conferiu: com estes números as duas curvas só descem, sem passar do ponto e sem tranco
  - o nariz: até faltarem 20 s, virado para onde ele vai; de 20 a 16 s, gira até o giro do pouso; dali em diante fica no giro do pouso, com a porta virada para a arena, e ele chega de lado. Assim, quando o atirador começa (15 s), a porta já está virada para a arena. Andando, o nariz abaixa até 6°, voltando a 0 quando para.
  - com `before >= 20`, o resultado é o ponto dos 20 s; com `before <= 0`, é `rest` exato
- **Por que os bloqueios são filhos do helicóptero:** na decolagem eles saem junto (na prévia, assim a horda corre para baixo do helicóptero). Pousado, o caminho dos infectados vê a pegada inteira, como obstáculo projetado do `bake_async` (Tarefa 4), e o bloqueio da cauda segura quem anda reto (o caminho curto não usa a rota).

- [ ] **Passo 1: Escrever `test_helicopter.gd`**:
  - **chegada:** nos 4 cantos, `arrival_xf` nos tempos da tabela dá os pontos da tabela (± 0,01 m); com `before = 0` dá `rest` exato; com 25 dá o mesmo que com 20.
  - **sem tranco:** de 20 s a 0, de 0,05 em 0,05 s, a velocidade no chão muda menos de 0,5 m/s entre duas amostras seguidas; a altura nunca sobe e a distância para fora nunca cresce; dos 4 s ao pouso, ele não sai do lugar no chão (± 1 cm).
  - **altura:** fora do muro (`|x|` ou `|z|` acima de `HALF_SIZE`), a base fica a pelo menos 14 m.
  - **não encosta:** de 20 s a 0, de 0,05 em 0,05 s, o disco da hélice nunca encosta em poste (com a altura do poste lida do modelo), e a pegada nunca encosta no muro. A mesma conta do `test_heli_corners.gd` (as luzes do meio fora da conta do disco).
  - **nariz:** com 16 s ou menos, o giro é o do pouso (± 0,5°).
  - **decolagem:** o primeiro ponto de `takeoff_track(rest, 9.0)` é `rest`; em 3 s (`track_at`), subiu uns 3 m (± 0,5) e quase não andou; em 9 s, está a mais de 40 m do mastro e mais de 15 m de altura. Escreva no teste uma cópia direta das contas do `_update_heli`, com o mesmo passo de 1/60 s, e compare nos segundos 4, 6 e 8 (± 0,05 m).
  - **montagem:** `build()` cria o modelo, os 2 discos, o piloto e os 2 bloqueios desligados; `set_hull(true)` liga os dois na camada 1; o som é um `AudioStreamPlayer3D` próprio, tocando em loop; `spin()` avança o disco exatamente um `ROTOR_STEP`.
  - **boneco:** um `SoldierRig` com `RescuePuppet.make` tem as 4 camadas do jogo desligadas e a arma do jogo escondida; `set_game_layers(false, 0.3)` leva a força de 1 a 0 em 0,3 s; depois do `release`, as 4 camadas voltam ligadas com força 1, a arma aparece e a biblioteca `"r"` sai.
  - **M4:** com `GunMount.attach(rig, pai)`, o `GunMount` é o último filho do `rig.skel` e a M4 fica dentro de `pai`. Em `"hands"`, ela segue a mão; em `"back"`, chega às costas em 0,45 s (± 1 quadro), e no meio do caminho o cano fica a mais de 0,2 m da cabeça. Apagar `pai` apaga a M4.
  - **fumaça e poeira:** o que `make_smoke()` e `make_dust()` devolvem sai escondido e sem soltar.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar,** levando da prévia `_build_heli`, `_rotor_disc`, `_puppet`, `_add_anims`, `_root_xf`, `_mount`, `GunMount`, `_make_m4_template`, `_make_m4`, `_build_smoke` e `_update_heli`.
- [ ] **Passo 4: Rodar** `test_helicopter.gd`, `test_heli_corners.gd`, `test_rescue_assets.gd`, `test_weapon_rig.gd`, `test_grip.gd`, `test_flashlight.gd`, `test_soldier_override.gd` e `test_rig_check.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/rescue/helicopter.gd* scripts/rescue/rescue_puppet.gd* scripts/rescue/gun_mount.gd* scripts/soldier_rig.gd tools/tests/test_helicopter.gd*
git commit -m "Resgate: o helicóptero, a chegada, a decolagem e o piloto"
```

---

### Tarefa 6: O atirador (`DoorGunner`)

**Arquivos:**
- Criar: `scripts/rescue/door_gunner.gd`
- Modificar: `scripts/main.gd` (o `"atirador"` da Tarefa 3 vira `DoorGunner.SOURCE`)
- Teste: criar `tools/tests/test_door_gunner.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** `Helicopter` (`CLIMB_ROOT`, `STAND_ROOT`…), `RescuePuppet`, `GunMount`; `BossScreen.on_screen`; `Zombie.take_damage(..., source)`; `Tracer`; `main.sfx.play_at`.
- **Produz:** `class_name DoorGunner extends Node3D` (`scripts/rescue/door_gunner.gd`):
  - `const SOURCE := "atirador"`
  - `const DAMAGE := 20.0`, `BURST := 4`, `RATE := 8.0` (tiros por segundo), `PAUSE := 0.6` (desenho: "primeiro chute do Opus")
  - `const SEAT_AIM_T := 6.05` (o quadro da `subida_atirador` em que ele está sentado na porta, mirando: o da primeira rajada sentada da prévia), `SEAT_LOWER_T := 8.6` (dali ele abaixa a M4 até o fim, em 12,6), `SEAT_TURN_DEG := 35.0` (o quanto o corpo gira no assento), `STAND_TURN_DEG := 50.0` (de pé, como na prévia), `TURN_BACK := 0.3`
  - `const SOUND_DB := -7.0` (a M4, mais baixa)
  - `func setup(main: Node, heli: Helicopter) -> void`: monta o boneco (`SoldierRig` + `RescuePuppet` + `GunMount` em `"hands"`, as animações `subida_atirador`, `descida_atirador` e o `Idle_Gun` do jogo) preso ao helicóptero
  - `signal shot(target: Zombie)`: sai a cada `fire_at` (os testes contam os tiros por ele)
  - `func set_mode(m: String) -> void`, com `m` em `"seated"` (parado no `SEAT_AIM_T`, atira), `"lowering"` (toca da `SEAT_LOWER_T` até o fim, 4,0 s, e ao mesmo tempo vira o corpo de volta para fora em `TURN_BACK`; não atira), `"descending"` (a `descida_atirador`, raiz em `STAND_ROOT`, não atira) e `"standing"` (o `Idle_Gun`, atira)
  - `const CLEAR_OF_SOLDIER := 0.7` (m)
  - `static func pick_target(cam: Camera3D, zombies: Array, soldier: Vector3, from: Vector3, facing: Vector3, arc_deg: float) -> Zombie`: o vivo (estado `"chase"` ou `"attack"`) que está na tela (`BossScreen.on_screen`) e dentro do arco em volta de `facing` (no chão), o mais perto do soldado. Fica de fora quem, para ser acertado, faria o rastro passar a menos de `CLEAR_OF_SOLDIER` do soldado (a conta é no chão, no segmento do cano até o alvo). O tiro nunca fere o soldado; isto é para o jogador nunca **ver** um tiro atravessando ele. `null` se não tem.
  - `static func shoot(main: Node, muzzle: Vector3, target: Zombie, ground: Vector3, damage: float, style := "rifle", volume_db := SOUND_DB, positional := true) -> bool`: **o** tiro, o único do jogo para o atirador (o `_shoot` da prévia). Com `target`, rastro do cano até ele (`Tracer`, saindo do `safe_start`), clarão na boca da arma, som e `target.take_damage(damage, dir, ponto, knock, SOURCE)`. Sem alvo (`null`), o rastro vai até `ground` e solta o pó de tiro no chão (`"stone"`), como na prévia. Com `positional`, o som sai de `play_at("rifle", muzzle, volume_db)`; sem, de `play("rifle", volume_db)`. Devolve `true` quando o tiro matou.
  - `func fire_at(target: Zombie, damage: float, style := "rifle") -> void`: o atirador do resgate chama o `shoot` com o cano dele e emite `shot`.
  - a cena final (Tarefa 9) chama o `shoot` direto com o cano da prévia, `style = "cine"`, o volume da prévia (que cai com a distância), `positional = false` e o último tiro de cada alvo com `z.hp + 1` de dano (para ele cair na hora, na tomada). Quando o `shoot` devolve `true`, é a cena que põe `anim.speed_scale = 1.7` (a queda mais rápida da prévia).
  - `func tick_burst(delta: float) -> bool` (o relógio das rajadas): devolve `true` no quadro de cada tiro. 4 tiros a cada 1/8 s e 0,6 s de pausa. A pausa conta do último tiro.
- **Como fica** (desenho, "O atirador"):
  - o tiro não sai do cano e anda: é direto (o rastro é só o desenho). Então nunca acerta o soldado nem passa pela parede.
  - os infectados não vão atrás dele: ele não está no grupo do alvo e não tem colisão com eles (o boneco é só desenho)
  - sentado, o corpo gira até 35° para o lado do alvo, e o arco é esse. De pé, até 50°.
  - o que ele mata solta caixa como sempre (o `main` cuida: o `_on_zombie_killed` só pula o `kills += 1`)

- [ ] **Passo 1: Escrever `test_door_gunner.gd`**:
  - **rajada:** com `tick_burst` a 60 quadros por segundo, os tiros saem nos quadros 0, 7 ou 8, 15, 22 ou 23 (1/8 s), e o quinto sai 0,6 s depois do quarto (± 1 quadro). Em 10 s saem 4 × (número de rajadas) tiros.
  - **alvo:** com 3 infectados na tela e 1 fora dela (mais perto do soldado), `pick_target` escolhe o da tela mais perto do soldado. Um fora do arco (60° com 35° de arco) não entra. Um morto ou ainda saindo do chão não entra.
  - **não atravessa o soldado:** com o soldado no meio do caminho entre o cano e o infectado mais perto dele, `pick_target` escolhe outro (ou `null` se não tem outro).
  - **dano:** `fire_at` tira 20 de vida e grava `last_hit_by == DoorGunner.SOURCE`. Um infectado da fase 7 morre no número certo de tiros (`ceil(vida / 20)`).
  - **o tiro da cena:** `shoot(main, cano, null, chão, 20.0)` não fere ninguém, solta o pó no chão e devolve `false`; com `positional = false`, o som sai sem posição; com um alvo e `damage = z.hp + 1`, devolve `true`.
  - **na partida** (cena do jogo, `TestImmortal` desligado, `start_phase(7)`): um atirador parado atirando por 10 s numa horda em volta do soldado não tira vida do soldado. As mortes dele não somam nas MORTES; as caixas saem como sempre (com `randf` fixo pelo `seed`).
  - **modos:** `"seated"` e `"standing"` atiram; `"lowering"` e `"descending"` não. Na troca de `"lowering"` para `"descending"`, os ossos do corpo não pulam (o quadril fica no mesmo lugar no mundo, ± 1 mm: as duas animações emendam, conferido pelo Opus).
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar,** levando da prévia `_build_gunner`, `_aim_next`, `_fire_standing`, `_fire_seated` e `_shoot`. Na prévia o alvo vinha de uma lista pronta; no jogo vem do `pick_target`. (O `_in_shot`, o `_nearest_on_line` e o `_muzzle` escolhem os alvos da **cena**: vão para o `FinalScene`, na Tarefa 9.)
- [ ] **Passo 4: Rodar** `test_door_gunner.gd`, `test_rescue_game.gd` e `test_weapon_shooting.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/rescue/door_gunner.gd* scripts/main.gd tools/tests/test_door_gunner.gd*
git commit -m "Resgate: o atirador da porta"
```

---

### Tarefa 7: O resgate na partida (`Rescue`)

**Arquivos:**
- Criar: `scripts/rescue/rescue.gd`
- Modificar: `scripts/main.gd`, `scripts/rescue/rescue_rules.gd`
- Teste: criar `tools/tests/test_rescue_landing.gd` (`--fixed-fps 60`); acrescentar no `test_rescue_game.gd`

**Interfaces:**
- **Consome:** `RescueRules`, `Campaign` (`rescue_left`, `landed`, `land()`), `Helicopter` (`make_smoke`, `make_dust`, `spin`, `set_hull`), `DoorGunner`, `ArenaLayout` (`heli_rest`, `add_temp_block`, `clear_temp_blocks`, `heli_outline`), `Arena` (`hide_decor_under`, `restore_decor`), `ArenaVegetation` (`hide_grass_near`, `restore_grass`), `ArenaNavigation` (`bake_async`, `bake_now`), `Zombie.wind`, `Player.wind`, `BossFight.STICKY_MESSAGE_TIME`.
- **Produz:**
  - em `RescueRules`: `const ARRIVE_AT := 20.0` (aparece), `FIRE_FROM := 15.0` (começa a atirar), `FIRE_UNTIL := 4.0` (para e abaixa a M4: a `"lowering"` dura 4 s e acaba no pouso), `WASH_HEIGHT := 6.0`, `WASH_RADIUS := 9.0`, `WASH_PUSH := 7.0` (m/s, no meio, caindo até 0 na borda), `REACH := 1.5`, `GRASS_RADIUS := 8.0`, `DUST_FADE := 1.0`, `CLEAR_MARGIN := 0.4`
  - `class_name Rescue extends Node3D` (`scripts/rescue/rescue.gd`, filho de `main.world`, então o Esc congela tudo):
    - `var heli: Helicopter`, `var gunner: DoorGunner`, `var corner: int`, `var smoke: CPUParticles3D`, `var dust: CPUParticles3D`
    - `signal door_reached`: sai **uma vez**, quando o soldado chega na porta. O `main` liga ele ao `start_ending`.
    - `func start(main: Node, corner: int) -> void`: monta o helicóptero (escondido) e o atirador; a fumaça e a poeira (`Helicopter.make_smoke()` e `make_dust()`) entram como filhas do `Rescue`, no mundo, nos pontos do canto
    - `func _process(delta)`: com `campaign.rescue_left` (`left`):
      - `left <= ARRIVE_AT`: aparece em `Helicopter.arrival_xf(rest, left)`, `heli.spin()` uma vez por quadro e o som tocando
      - de `FIRE_FROM` a `FIRE_UNTIL`: atirador `"seated"`; de `FIRE_UNTIL` ao pouso, `"lowering"`
      - **o vento, só antes de pousar** (`not campaign.landed`), com a base abaixo de `WASH_HEIGHT`: cada infectado vivo e o soldado a menos de `WASH_RADIUS` do mastro (no chão) recebem `wind(para_fora × WASH_PUSH × (1 − distância / WASH_RADIUS) × (1 − altura / WASH_HEIGHT))` naquele quadro. `para_fora` é do mastro até ele, no chão; com menos de 0,1 m de distância, é a direção da porta. A poeira solta e fica mais forte conforme ele desce.
      - `left == 0` e ainda não pousou: `_land()`
      - pousado: quando `not player.dead and campaign.state == "rescue" and campaign.landed` e o soldado está a menos de `REACH` do `heli.door_point()` (no chão), emite `door_reached` (uma vez só)
    - `func _land() -> void`:
      - `campaign.land()`, o helicóptero em `rest`, os dois bloqueios ligados, `ArenaLayout.add_temp_block(rest, Helicopter.FOOTPRINT)` e `navigation.bake_async(ArenaLayout.heli_outline(rest), Helicopter.HULL_SIZE.y)`
      - **quem está embaixo sai** (Review Focus 1): o soldado dentro da pegada vai na hora para o `door_point()` mais 1,5 m para fora, sem dano. Cada infectado vivo dentro da pegada aumentada em `CLEAR_MARGIN` vai para o ponto mais perto fora dela; o que ainda está saindo do chão ali é apagado.
      - mato (`GRASS_RADIUS` em volta do mastro) e enfeites escondidos embaixo; a fumaça solta; a poeira some em `DUST_FADE`; atirador `"descending"` e depois `"standing"`
      - a fita e a faixa viram `RUN_TEXT`. A faixa fica até ser trocada (`STICKY_MESSAGE_TIME`); se uma caixa pega trocar o aviso, ela volta quando ele some (como o "RESTAM" do `BossFight`).
    - `func hand_over() -> void`: o soldado chegou e a cena final vai assumir. Para o `_process`, apaga o atirador do resgate, para o vento, a poeira e o som (`loop_3d`) e não confere mais a porta. O helicóptero, a fumaça e os bloqueios ficam: o `FinalScene` (Tarefa 9) passa a ser o único que mexe nele e gira a hélice.
    - `func free_now() -> void`: tira o helicóptero, o atirador, a fumaça e a poeira; `clear_temp_blocks()`; mostra os enfeites e o mato; refaz o caminho com `bake_now()` (é numa troca de fase, onde um tranco curto não aparece); se a faixa `RUN_TEXT` está na tela, `hud.notify("", 0.0)`
  - `main`:
    - `var rescue: Rescue`; o `_start_rescue(corner := -1)` cria ele com o `corner` dado ou, com −1, `RescueRules.pick_corner(rng, player.global_position)`. O `start_rescue_test(corner := -1)` passa o mesmo adiante (os testes forçam o canto por ele).
    - `_end_rescue()` ganha, primeiro, `rescue.free_now()` e `rescue = null`, se existe
    - `func start_ending() -> void` (vazio aqui; a Tarefa 9 preenche), ligado ao `rescue.door_reached`
    - cada morte do atirador no resgate também chama mais 2 (`"rescue_kill"`, como as do soldado): o `_on_zombie_killed` só pula o `kills += 1`
    - o `_ready` chama `Helicopter.prewarm()` junto com os outros `prewarm`
- **Como fica:** o canto sorteado não aparece em lugar nenhum antes do helicóptero aparecer (nenhum texto, nenhuma seta).

- [ ] **Passo 1: Escrever `test_rescue_landing.gd`** (cena do jogo, `TestImmortal` ligado no soldado, sem horda com `pending = 0` quando o caso não precisa dela; avance o relógio com `campaign.rescue_left` e quadros):
  - **chegada:** com 25 s faltando, o helicóptero está escondido; com 20, aparece longe (mais de 100 m do mastro); o som é dele e tem posição.
  - **tiros:** com o soldado no meio da arena e infectados na tela, saem tiros com 14 s e com 10 s faltando (conte pelo `DoorGunner.shot`); com 3 s, nenhum. Repita com o soldado em cada um dos 3 cantos que não são o do pouso.
  - **pouso:** em 0 s, `campaign.landed`, o helicóptero em `rest` (± 1 mm), a fumaça soltando, os dois bloqueios ligados, o mastro bloqueado no `ArenaLayout.is_blocked` e, depois que o caminho fica pronto, um infectado do outro lado vai até o soldado contornando o helicóptero (nunca dentro da pegada).
  - **cauda:** o soldado andando reto contra a cauda (entre o mastro e a ponta) para nela, sem entrar na pegada.
  - **vento:** um infectado parado a 4 m do mastro, nos últimos 4 s, é empurrado para mais de 5 m; a 15 m, não se mexe.
  - **vento para no pouso:** 1 s depois do pouso, o soldado andando de 8 m até a porta chega nela; um infectado chega até o soldado parado na porta.
  - **parado no pouso** (Review Focus 1): o soldado parado em cima do mastro desde 10 s antes termina fora da pegada, e anda depois do pouso (não fica preso no casco). E pondo o soldado em cima do mastro no próprio quadro do pouso (sem tempo para o vento), ele vai na hora para a frente da porta. Um infectado parado em cima do mastro no quadro do pouso termina fora da pegada.
  - **atirador no chão:** 2,6 s depois do pouso está `"standing"` e atira; de pé, não tapa a porta (o soldado anda até `door_point()` sem bater).
  - **chegar:** o soldado posto a 1,4 m do `door_point()` depois do pouso emite `door_reached` uma vez; a 1,6 m, não. O soldado morto (deslizando com o corpo até a porta) não emite: a morte continua com a frase do helicóptero e o recorde 7.
  - **passar a vez:** depois do `hand_over()`, o atirador do resgate não existe mais, não sai nenhum `shot` dele, e a hélice avança só pelo que o dono novo mandar (um `spin()` por quadro dá exatamente um `ROTOR_STEP`).
  - **4 cantos:** com o canto forçado (`start_rescue_test(0)` a `(3)`), o pouso acontece em cada um sem nada encostar (o mesmo teste do "não encosta").
- [ ] **Passo 2: Acrescentar no `test_rescue_game.gd`**:
  - **"recomeço"** (Review Focus 4): morrer no resgate depois do pouso e apertar Enter (com o `node_added` do `test_phases_game.gd:244-268`, para o recorde de teste): a cena nova está na loja antes da fase 6, com `Engine.time_scale == 1`, `sprint_speed == 7.8`, lanterna acesa, nenhum bloqueio temporário, e nenhum `Helicopter`, `DoorGunner` ou `Rescue` na árvore. E o mesmo com `start_phase(2)` no meio do resgate, sem recarregar: a faixa `CORRA PARA O HELICÓPTERO` some junto.
  - **"atirador chama mais"**: uma morte do atirador no resgate deixa as MORTES iguais e o `pending` com 2 a mais.
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar.**
- [ ] **Passo 5: Rodar** `test_rescue_landing.gd`, `test_rescue_game.gd`, `test_door_gunner.gd`, `test_helicopter.gd`, `test_arena_navigation.gd`, `test_checkpoint_game.gd`, `test_tunnel_game.gd`, `test_phases_game.gd` e `test_shop_game.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/rescue/rescue.gd* scripts/rescue/rescue_rules.gd scripts/main.gd tools/tests/test_rescue_landing.gd* tools/tests/test_rescue_game.gd
git commit -m "Resgate: a chegada, o pouso, o vento e a corrida até a porta"
```

---

### Tarefa 8: O HUD do resgate (fita, faixa, seta e morte)

**Arquivos:**
- Criar: `scripts/hud/hud_arrow.gd`
- Modificar: `scripts/hud/hud_tape.gd`, `scripts/hud/hud_screens.gd`, `scripts/hud.gd`, `tools/hud_shots.gd`
- Teste: criar `tools/tests/test_hud_rescue.gd`; mudar `test_hud_screens.gd` e `test_hud_style.gd`

**Interfaces:**
- **Consome:** `RescueRules.tape_text`, `death_text`; `HudTape.tape_rect`; `Campaign`; `main.rescue.heli`.
- **Produz:**
  - `HudTape`: quando `RescueRules.tape_text(camp) != ""`, a fita mostra esse texto no lugar da linha "FASE 7 // INFECTADOS". `static func rescue_size(vs: Vector2, text: String) -> int`: o tamanho da letra (`stencil`, o mesmo da linha de hoje), diminuindo até a largura caber em 90% da fita.
  - `HudScreens.death_subtitle_of(camp, fight)`: no `"rescue"`, devolve `RescueRules.death_text(camp.rescue_left, camp.landed)`. O subtítulo da morte diminui a letra até caber em 92% da largura da tela (`static func fit_size(font: Font, text: String, size: int, width: float) -> int`, usado pela fita também). O rodapé continua o `death_footer(7)` (`ENTER PARA VOLTAR À FASE 6`).
  - saem `HudScreens._draw_victory` e `victory_lines`. No `"won"`, o HUD não desenha tela nenhuma (o texto do fim é do `CinemaOverlay`, Tarefa 9).
  - `class_name HudArrow extends RefCounted` (`scripts/hud/hud_arrow.gd`):
    - `const SIZE := 26.0`, `MARGIN := 0.06` (da beira da tela), `BOB := 8.0` (px) e `BOB_SPEED := 3.0` (balanço em cima da porta)
    - `static func place(vs: Vector2, cam: Camera3D, target: Vector3, time: float) -> Dictionary`: `{"pos": Vector2, "angle": float, "on_screen": bool}`. Na tela (com `BossScreen.on_screen`), fica em cima do ponto, apontando para baixo, balançando. Fora, fica na beira, apontando para ele.
      - **a direção vem do chão** (Review Focus 3): o vetor do ponto do chão no meio da tela até o alvo, levado para a tela pelo `x` e pelo "para a frente no chão" da câmera. Assim, com o alvo atrás da câmera, a seta não inverte.
      - a posição fica dentro de `static func safe_rect(vs: Vector2) -> Rect2`: a tela menos `MARGIN` de cada lado, menos a fita e a faixa em cima e menos a altura dos cantos de baixo do HUD
    - `static func draw(hud: Hud) -> void`: um triângulo amarelo (`HudStyle.YELLOW`) com borda escura, só no `"rescue"` com `landed`
  - `hud_shots.gd`: a foto `"vitoria"` sai (as fotos do fim ficam no `resgate_shots.gd`)
- **Como fica:** a fita e a seta usam as cores e as letras do HUD de hoje. O Opus mede a seta nas fotos da Tarefa 11.

- [ ] **Passo 1: Escrever `test_hud_rescue.gd`** (com uma `Camera3D` do jeito da câmera do jogo, `CAM_OFFSET` (0; 14,5; 8) olhando para o soldado):
  - **fita:** nos 2 primeiros segundos do resgate a fita mostra os números `[7, 250, 250]`; depois, o texto do relógio; pousado, `CORRA PARA O HELICÓPTERO`.
  - **textos longos** (Review Focus 5): em 1600×900, 1280×1024 e 1024×768, o `CORRA PARA O HELICÓPTERO` no `rescue_size` cabe em 90% da fita, e o `RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO` no `fit_size` cabe em 92% da largura; em 1600×900, o tamanho do subtítulo de morte curto (`RESGATE · FALTAVAM 23s`) não diminui.
  - **seta na tela:** com o alvo no meio da tela, `on_screen`, a seta fica acima do ponto e aponta para baixo; o balanço anda até 8 px.
  - **seta fora:** alvo à direita fora da tela → a seta na beira direita, apontando para a direita (± 10°).
  - **atrás da câmera** (Review Focus 3): o soldado em z = −20 e o alvo em z = +24 (44 m atrás, para o lado da câmera, fora da tela, como o soldado no canto de cima e o helicóptero no de baixo) → a seta na beira de baixo, apontando para baixo (± 15°), nunca para cima. E o mesmo com o alvo 30 m atrás.
  - **nunca em cima do HUD:** em 200 alvos sorteados em volta, a `pos` fica sempre dentro do `safe_rect`, fora da fita e dos cantos.
- [ ] **Passo 2: Mudar os testes antigos:** `test_hud_screens.gd:12` e `:26` (o `victory_lines` saiu: tire essas verificações) e ponha as frases novas no laço que confere que nenhum texto tem "ZUMBI"; `test_hud_style.gd:10`: a lista de letras ganha `ÓÉ` (`HELICÓPTERO`, `ATÉ`).
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar.**
- [ ] **Passo 5: Rodar** `test_hud_rescue.gd`, `test_hud_screens.gd`, `test_hud_style.gd`, `test_hud_logic.gd`, `test_rescue_game.gd` e o `tools/hud_shots.gd` (com janela). Esperado: todos `OK`, e as fotos do HUD sem erro.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/hud/hud_arrow.gd* scripts/hud/hud_tape.gd scripts/hud/hud_screens.gd scripts/hud.gd tools/hud_shots.gd tools/tests/test_hud_rescue.gd* tools/tests/test_hud_screens.gd tools/tests/test_hud_style.gd
git commit -m "Resgate: fita, seta e frases de morte do resgate"
```

---

### Tarefa 9: A cena final (`FinalScene`, `CinemaOverlay`)

**Arquivos:**
- Criar: `scripts/rescue/final_scene.gd`, `scripts/rescue/cinema_overlay.gd`
- Modificar: `scripts/main.gd`
- Teste: criar `tools/tests/test_final_scene.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** `Rescue` (`heli`, `smoke`, `hand_over`), `Helicopter` (`takeoff_track`, `track_at`, `spin`, `make_smoke`, pontos), `RescuePuppet`, `GunMount.attach`, `DoorGunner.shoot`, `SoldierRig.set_game_layers`, `Zombie.play_anim`, `Zombie.die_whole`, `ZombieLook.stride`, `Arena.set_posts_visible`, `ArenaLighting.set_leaves`, `set_spore_fog`, `ArenaLayout.clear_temp_blocks`, `ArenaNavigation.bake_async`, `Intro.BAR_FRAC`, `Intro.BAR_OUT`, `HudStyle`.
- **Produz:**
  - `class_name CinemaOverlay extends CanvasLayer` (`scripts/rescue/cinema_overlay.gd`), levado do `_overlay` e do `EndCard` da prévia:
    - acima do HUD; `func set_bars(k: float)` (0 a 1, a altura é `Intro.BAR_FRAC` da tela), `func set_white(a: float)`, `func set_dim(a: float)`
    - `const END_SECOND := 0.8`, `HINT_AFTER := 3.0`, `END_DIM := 0.55` (a arena escurecida embaixo do texto, igual à tela de morte)
    - `func show_end() -> void`: começa o fim, que roda no **tempo real** (`e` = segundos desde o `show_end`, sem o `Engine.time_scale`), com as contas do bloco do `_end_t` da prévia:
      - o branco: `1 − smoothstep(0.3, 1.5, e)`
      - `VOCÊ FOI RESGATADO` (creme, 36 × escala, em 40% da altura menos 68 × escala): aparece com `smoothstep(0.6, 1.4, e)`
      - `VOCÊ SOBREVIVEU` (amarelo, 64 × escala, em 40% da altura): a mesma conta, `END_SECOND` depois
      - o escuro embaixo do texto: `END_DIM ×` o quanto a primeira frase já apareceu
      - as faixas pretas somem junto com o branco
      - a dica `ENTER PARA JOGAR DE NOVO` (pequena, `HudStyle.label()`, creme) aparece `HINT_AFTER` s depois que a segunda frase fica inteira (em `e = 1.4 + END_SECOND + HINT_AFTER`)
      - o `END_HOLD` e o `END_FADE` da prévia não vêm: eram o escurecer do fim do **vídeo**, e o jogo espera o Enter
    - `func enter_ready() -> bool`: verdadeiro só depois que a dica aparece
  - `class_name FinalScene extends Node3D` (`scripts/rescue/final_scene.gd`, filho de `main.world`), o diretor (tudo da prévia daqui até o bombardeio):
    - as `const` da prévia: `RUN_FROM`, `CLIMB`, `TURN_BACK`, `VOLTA`, `GSUB`, `LIFT0`, `LIFT1`, `SEATED_BURSTS`, `SHOT_GAP`, `HORDE_A`, `SHOTS`, `FOG_CINEMA`, `BOMB0`, `BOMB_LEAD`… com os mesmos valores (o `LIFT1 − LIFT0` é o `Helicopter.RISE_TIME`)
    - `const BARS_IN := 0.8` (as faixas entram sobre a câmera do jogo antes do corte)
    - `func start(main: Node, rescue: Rescue) -> void`
    - `func later(at: float, f: Callable) -> void`: a fila de coisas marcadas para um segundo da cena (o `_later` da prévia). O relógio da cena é um só, e o `FinalBombing` usa os dois (o relógio e a fila).
    - `func free_now() -> void`: desfaz tudo (abaixo)
    - `func enter_ready() -> bool` (repassa o do `CinemaOverlay`)
  - `main`:
    - `var in_ending := false`, `var final_scene: FinalScene`
    - `start_ending()`: `campaign.start_ending()`, `in_ending = true`, `hud.visible = false`, soldado travado e `untouchable`, `rescue.hand_over()`, e cria o `FinalScene`
    - `func finish_campaign() -> void` (o que era o `_win()`): `pending = 0`, `campaign.finish()`, `_save_record(Phases.count() + 1)`, soldado travado e o mouse aparecendo. O `FinalScene` chama quando aparece o `VOCÊ FOI RESGATADO`.
    - `_process`: com `in_ending`, só cuida do Enter e volta (como o `in_intro`): sem câmera do jogo, sem campanha, sem horda. O Esc não pausa com `in_ending`. Dentro do `in_ending`, o Enter recomeça só com `won` e `final_scene.enter_ready()`, e antes de recarregar põe `Engine.time_scale = 1.0`. **Fora do `in_ending`, o Enter continua como hoje** (`player.dead or won`).
    - `_ready`: `Engine.time_scale = 1.0` e `BombFx.prepare()`
    - `_end_rescue()` ganha, antes do resto: `final_scene.free_now()` e `final_scene = null`, se existe, e `in_ending = false`
- **Como fica** (a prévia, com estas mudanças):
  1. **a entrada:** as faixas entram em `BARS_IN` sobre a câmera do jogo; o mundo continua, e o soldado é intocável.
  2. **o corte para a tomada 0:**
     - **some tudo do jogo que está solto:** todo filho de `main.zombies_node` (vivo, morto, saindo do chão ou rastejando) e toda caixa (`Pickup`) e granada (`Grenade`) dentro de `main.world`. Não use o `_clear_infected`: ele deixa corpos e metades.
     - `ArenaLayout.clear_temp_blocks()` e `navigation.bake_async()` sem obstáculo: na decolagem a horda corre para baixo do helicóptero, como na prévia (os bloqueios saem junto com ele)
     - entra o atirador da cena (o `_build_gunner` da prévia), de pé no `STAND_ROOT`
     - o soldado de verdade vira o boneco da cena (o `_build_soldier` da prévia, sem o `TestImmortal`: `untouchable`), com a M4 (`GunMount.attach(rig, self)`, então a M4 é filha do `FinalScene`), em `heli_rest × (CLIMB_ROOT + (RUN_FROM; 0; 0))`. No espaço do helicóptero isso dá (8,7; 0; −0,78), a uns 5,51 m do `door_point()`: o `RUN_FROM` (6,8) é contado do pé da subida, não da porta.
     - entra a horda A da prévia (`_spawn_horde_a`), dentro de `main.zombies_node` como na prévia (a horda B, na Tarefa 10, também). Esses infectados não ligam o `killed` ao `main`, então não contam nas MORTES nem soltam caixa.
     - a névoa vai a `FOG_CINEMA`, as folhas somem (`set_leaves(false)`), a câmera da cena fica a atual (`far` 400) e o ouvido (`main.listener`) segue ela
  3. **as tomadas 0 a 5:** a linha do tempo da prévia, 1:1. As câmeras são as do `_update_cam_rescue`, todas no espaço do helicóptero (`H(...)`), **inclusive a da tomada 5**: no lugar de (10; 3; 0) no mundo, use (19,71; 3; 7,07) no espaço do helicóptero (é o mesmo ponto no canto (+,+), e assim vale nos 4).
  4. **a decolagem:** em `LIFT0`, o `FinalScene` calcula uma vez `Helicopter.takeoff_track(rest, duração)` e, a cada quadro, põe o helicóptero em `track_at(track, t − LIFT0)` e chama `heli.spin()` uma vez.
  5. **os alvos do atirador da cena:** o `_in_shot`, o `_nearest_on_line` e o `_muzzle` da prévia vêm para cá. O `_in_shot` usa o tamanho de verdade da tela (na prévia ele estava preso em 16:9). O tiro é o `DoorGunner.shoot` (Tarefa 6).
  6. **a fumaça** (a do `Rescue`, no chão) continua soltando durante a decolagem e some no corte do bombardeio.
  7. **os postes** somem no corte da tomada 5 e voltam no bombardeio (`set_posts_visible`).
  8. **o som:** como na prévia. A hélice vira o som sem posição da prévia (o `loop_3d` já parou no `hand_over`, e toca o `heli_snd` com o volume da prévia, sumindo na saída). Os tiros: `DoorGunner.shoot(..., "cine", volume, false)`, com o volume pela distância da prévia.
  9. **o bombardeio:** nesta tarefa, a cena vai do corte da tomada 6 (`BOMB0`) direto para o branco e o texto do fim. A Tarefa 10 põe o bombardeio no meio.
  10. **o fim:** o `CinemaOverlay.show_end()`, o `main.finish_campaign()` e a arena escurecida (`END_DIM`), que fica até o Enter. O vídeo escurece até o preto porque acaba; o jogo não.
  11. **`free_now()`** (Review Focus 4):
      - a câmera do jogo volta a ser a atual, o ouvido volta, `Engine.time_scale = 1.0`
      - o soldado volta a ser o de sempre: `RescuePuppet.release` (as camadas com `set_game_layers(true)`), `visible = true`, colisão de volta (camada 2, máscara 1 e 4), entrada, lanterna e arma de antes, **em pé** (só o giro no eixo de cima) e num ponto seguro dentro do muro: `ArenaLayout.heli_rest(corner) * Helicopter.DOOR` (não o `heli.door_point()`: depois da decolagem o helicóptero está no céu)
      - os suportes da M4 e os `GunMount` saem (são filhos do `FinalScene` e do esqueleto do boneco)
      - todo filho de `main.zombies_node` sai
      - os postes aparecem, as folhas voltam, a névoa dos esporos desliga (`set_spore_fog(false)`), a barreira aparece, a névoa volta à da hora, o HUD aparece e o `CinemaOverlay` some
- **Por que o soldado de verdade vira boneco:** a prévia aprovada é assim (o mesmo modelo, no mesmo lugar). O `release` existe para o caso de começar outra fase no meio (testes e ferramentas).

- [ ] **Passo 1: Escrever `test_final_scene.gd`** (comece pelo 7r com `start_rescue_test()`, pouse, ponha o soldado na porta; para andar rápido, use `Engine.time_scale = 10.0` como no `test_intro.gd` e volte a 1 no fim):
  - **entrada:** `start_ending` deixa `in_ending`, estado `"ending"`, o HUD escondido; as faixas chegam à altura cheia em 0,8 s (± 2 quadros).
  - **o corte:** depois do corte, `main.zombies_node` só tem a horda da cena (nenhum infectado do jogo, corpo ou metade), e nenhuma caixa ou granada em `main.world`; o soldado está em `heli_rest × (8,7; 0; −0,78)` (± 0,05); a câmera da cena é a atual.
  - **a horda passa por baixo:** 1 s depois de `LIFT1`, a maior parte da horda A está dentro da pegada do helicóptero (correu para baixo dele, como na prévia).
  - **as tomadas:** em cada começo de tomada (`SHOTS`), a câmera fica onde a prévia manda. Confira a tomada 5 nos 4 cantos: a câmera fica em `heli_rest × (19,71; 3; 7,07)` (± 0,01).
  - **ninguém conta:** os infectados que o atirador da cena mata não mudam as MORTES; o soldado não perde vida.
  - **o fim** (no tempo real): o branco some entre 0,3 e 1,5 s; `VOCÊ FOI RESGATADO` aparece entre 0,6 e 1,4 s, `VOCÊ SOBREVIVEU` 0,8 s depois, e a dica `ENTER PARA JOGAR DE NOVO` em 5,2 s (± 2 quadros). Os três textos são exatamente esses. O estado vira `"won"` e o recorde 8 (`best_path` de teste com `record_enabled` ligado, como no `test_phases_game.gd:181-198`); `HudLogic.record_label(8)` continua `"RESGATADO"`.
  - **Esc e Enter** (Review Focus 2): `Input.action_press("pause")` em três momentos (na entrada, numa tomada e no texto do fim) nunca pausa. O Enter antes da dica não recarrega; depois da dica, recarrega e a cena nova começa na fase 1 (molde do `test_phases_game.gd:244-268`), com `Engine.time_scale == 1`.
  - **o que saiu do `test_phases_game`:** depois do fim, o soldado travado e a granada que não mata (o `explode` não machuca no `"won"`, como hoje).
  - **recomeço no meio** (Review Focus 4): `start_phase(1)` em três momentos (logo depois do `CLIMB`, na tomada 5 e no meio do bombardeio, este depois da Tarefa 10):
    - `Engine.time_scale == 1`, `in_ending` falso, a câmera do jogo atual
    - o soldado dentro de `HALF_SIZE`, em pé, visível, com as 4 camadas do jogo ligadas e força 1; ele anda, mira e atira
    - nenhum `GunMount`, `FinalScene`, `CinemaOverlay`, `Helicopter` ou boneco sobrando; `main.zombies_node` vazio
    - os postes à vista, as folhas de volta, a barreira à vista, a névoa dos esporos desligada, a névoa da fase 1, e a faixa do HUD vazia (`message_t == 0`)
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar,** levando da prévia `_initialize` (só a montagem), `_build_soldier`, `_run_dist`, `_place_soldier_run`, `_build_gunner`, `_spawn_horde_a`, `_add_horde_zombie`, `_at`, `_later`, `_plan`, `_rush_under`, `_aim_next`, `_fire_standing`, `_fire_seated`, `_in_shot`, `_nearest_on_line`, `_muzzle`, `_start_climb`, `_physics_process`, `_walk`, `_process`, `_update_soldier`, `_update_gunner`, `_shot_index`, `_ease`, `_update_cam_rescue`, `_show_posts`, `_overlay` e `EndCard`. Os campos com `_` da prévia viram as trocas da tabela do começo do plano ("Leve as funções da prévia").
- [ ] **Passo 4: Rodar** `test_final_scene.gd`, `test_rescue_landing.gd`, `test_rescue_game.gd`, `test_phases_game.gd`, `test_checkpoint_game.gd`, `test_intro.gd`, `test_shop_game.gd`, `test_boss_game.gd`, `test_rei_fight.gd`, `test_day_game.gd` e `test_tunnel_game.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/rescue/final_scene.gd* scripts/rescue/cinema_overlay.gd* scripts/main.gd tools/tests/test_final_scene.gd*
git commit -m "Resgate: a cena final, do embarque à decolagem, e o fim da campanha"
```

---

### Tarefa 10: O bombardeio (`FinalBombing`)

**Arquivos:**
- Criar: `scripts/rescue/final_bombing.gd`
- Modificar: `scripts/rescue/final_scene.gd`
- Teste: criar `tools/tests/test_final_bombing.gd` (`--fixed-fps 60`); acrescentar no `test_final_scene.gd`

**Interfaces:**
- **Consome:** `BombFx` (`spawn`, `fog_color`, `fog_density`), `RagdollToss.toss`, `AbominacaoLook`, `ReiLook`, `SporeJets`, `SporeFog`, `BossLook.player_of`, `ZombieLook.pick_model`, `ArenaLayout.is_blocked`, `CinemaOverlay`.
- **Produz:** `class_name FinalBombing extends Node3D` (`scripts/rescue/final_bombing.gd`, filho do `FinalScene`):
  - as `const` da prévia, com os mesmos valores: `ZOMBIES` (80), `PLAYER_SPOT`, `CAM_POS`, `CAM_LOOK`, `CAM_NEAR`, `CAM_MOVE`, `JET_SCENE` (`"res://assets/resgate/f35_camo_azul.glb"`), `JET_HEIGHT`, `JET_SPEED`, `FALL_TIME`, `FALL_AHEAD`, `KILL_RADIUS`, `TOSS_RADIUS` (6), `TOSS_CHANCE` (0,3), `TOSS_MAX_PER_BOMB` (2), `FINAL_TOSS_RADIUS` (8), `FINAL_TOSS_MAX` (3), `SLOWMO` (0,22), `SOUND_SPEED` (336), `END_AFTER_FINAL`, `PASSES`, `FINAL_AT`, `FINAL_POS`, `BOSSES`
  - `const SND := "res://assets/resgate/sons/"`
  - `func start(scene: FinalScene) -> void` e `signal finished` (o branco cobriu a tela: o `FinalScene` segue para o texto do fim)
  - o tempo é o do `FinalScene`: o mesmo relógio e a mesma fila (`scene.later(...)`), não uma fila própria
  - **tudo que o bombardeio cria é filho dele:** caças, bombas, efeitos do `BombFx`, marcas no chão e cópias dos bosses. A horda B fica em `main.zombies_node`, como na prévia (assim o `_clear_center` vem 1:1). O `free_now()` do `FinalScene` some com ele e limpa o `zombies_node`, e com isso com tudo.
  - o `_start_bombing` da prévia esconde o soldado e muda a colisão dele; o `free_now()` do `FinalScene` desfaz isso (Tarefa 9). O `_spawn_bosses` liga a névoa dos esporos e muda o `volumetric_fog_length`; o `free_now()` desliga com `set_spore_fog(false)` (o comprimento volta sozinho no próximo `set_spore_fog(true)`). O `_clear_center` esconde a barreira; o `free_now()` mostra.
- **Como fica:** a prévia de `_start_bombing` em diante: `_spawn_horde_b`, `_spawn_bosses`, `_update_bosses`, `_kill_bosses`, `_place_cam`, `_update_bombing`, `_clear_center`, `_fly_jet`, `_make_bomb_mesh`, `_drop_bomb`, `_explode`, `_kill_around`, `_toss`, `_room_to_wall` e o `_hold_ring` da horda.
  - a câmera lenta (`Engine.time_scale = SLOWMO`) só na última bomba, com a conta de tempo real da prévia (`delta / maxf(Engine.time_scale, 0.001)`), e de volta a 1 depois dela
  - o branco cobre as faixas pretas, e elas somem junto com ele (correção da revisão da prévia)
  - as cópias são só o visual: sem `BossFight`, sem barra, sem mexer na campanha

- [ ] **Passo 1: Escrever `test_final_bombing.gd`** (só o bombardeio, sem as tomadas de antes: monte o `FinalScene` com o 7r e chame o começo do bombardeio direto):
  - **bombas:** 3 passadas com 2 caças, 4 bombas por caça (24) e mais a última. Todas caem dentro do muro, e nenhuma das 24 a menos de 11 m do `FINAL_POS`.
  - **mortes:** quem está a menos de `KILL_RADIUS` de uma bomba morre; as cópias caem com a morte delas; ninguém soma nas MORTES.
  - **corpos voando:** no máximo 2 por bomba e 3 na última; nenhum osso arremessado passa do muro nem afunda no chão até o fim; quem voou não afunda nem some.
  - **câmera lenta:** só depois da última bomba `Engine.time_scale == 0.22`; quando o branco cobre a tela, volta a 1.
  - **estrondo depois do clarão:** o som de cada bomba toca `distância / 336` s depois dela (± 1 quadro), contado no tempo do jogo.
  - **limpeza:** `free_now()` no meio das passadas (e de novo na câmera lenta) deixa zero caças, bombas, cópias, efeitos e marcas, `main.zombies_node` vazio, `Engine.time_scale == 1`, a névoa dos esporos desligada, a barreira à vista e o soldado visível, em pé e com a colisão de sempre.
  - **Vulkan:** nenhuma `CPUParticles3D` do efeito aparece antes de soltar (as atrasadas ficam escondidas até o `emitting`).
- [ ] **Passo 2: Acrescentar no `test_final_scene.gd`**: a cena inteira (com `time_scale` 10, menos na câmera lenta) passa pelo bombardeio e chega ao texto do fim, e o primeiro quadro da primeira bomba não demora mais de 120 ms (o `BombFx.prepare()` já foi chamado no `_ready`).
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar.**
- [ ] **Passo 5: Rodar** `test_final_bombing.gd`, `test_final_scene.gd`, `test_rescue_assets.gd` e `test_rei_fight.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/rescue/final_bombing.gd* scripts/rescue/final_scene.gd tools/tests/test_final_bombing.gd* tools/tests/test_final_scene.gd
git commit -m "Resgate: o bombardeio da cena final"
```

---

### Tarefa 11: Fotos e peso para o Lucas (PARADA)

**Arquivos:**
- Criar: `tools/resgate_shots.gd`
- Saída: `C:\Zombie\saidas\resgate\fotos_jogo\`

- [ ] **Passo 1: Escrever `tools/resgate_shots.gd`** (molde do `boss_shots.gd`: `best_path` de teste, `current_scene = main`, 1600×900, `--fixed-fps 60`, soldado intocável pelo `TestImmortal`). Uso: `godot --path . -s res://tools/resgate_shots.gd -- <pasta> [<cena>]`. As cenas, no canto (+,+) e mais uma no canto (−,−):
  - `chegada`: 12 s faltando, câmera do jogo, o helicóptero entrando com o atirador atirando
  - `pouso`: 1 s depois do pouso, com a fumaça vermelha e a seta em cima da porta
  - `seta_fora`: o soldado longe, de costas para o canto, a seta na beira de baixo
  - `atirador_perto` e `descendo`: câmera própria a uns 6 m, de lado
  - `fita_relogio`, `fita_corra`, `morte_antes` e `morte_depois`: o HUD
  - `tomada_0` a `tomada_5`: o meio de cada tomada da cena
  - `bombardeio`, `clarao` e `fim` (o texto com a dica)
- [ ] **Passo 2: Rodar e olhar.** Compare cada tomada com o vídeo da prévia, no mesmo segundo. Confira você mesmo:
  - as placas do helicóptero não piscam (olhe 12 quadros seguidos)
  - nenhuma legenda; o atirador acerta quem está na tela; a horda corre para baixo do helicóptero na decolagem
  - a seta amarela, sem tapar a fita nem os cantos
  - a fumaça vermelha não tampa a câmera da porta
  - nenhum poste encostando no helicóptero
  - o borrão do Vulkan não aparece (o jogo abre com `D3D12 12_0 - Forward+`)
  Se algo falhar, ajuste só as `const` das classes deste plano.
- [ ] **Passo 3: Medir o peso.**
  - **o 250º:** com a ferramenta, no argumento `peso`, o quadro em que o 250º morre e o resgate começa (o helicóptero é montado aí). Esperado: abaixo de 50 ms. Se passar, mostre ao Lucas.
  - **cena final ao vivo:** a ferramenta, com o argumento `peso` e sem `--fixed-fps`, roda a cena inteira e escreve num `.txt` o pior quadro (ms) e a média de quadros por segundo das tomadas e do bombardeio. Esperado: o pior quadro abaixo de 120 ms. **Se passar, ou se a média do bombardeio ficar abaixo de 40, pare e mostre os números ao Lucas.** A ordem para aliviar, se ele pedir, é a do desenho: (1) menos pedras e faíscas por bomba; (2) menos foguinhos no chão; (3) menos bombas por passada.
  - **`stress_test.gd`:** três rodadas (`stress_depois_1` a `_3.txt` em `C:/Zombie/saidas/resgate/`), comparando as rodadas 2 e 3 com a medida "antes" da Tarefa 0. Esperado: a média não cai mais de 5%.
  - uma medida de cada vez, com nada mais rodando
- [ ] **Passo 4: PARADA.** Mostre as fotos ao Lucas, com o pior quadro e a média da cena e do `stress_test`, e espere o "ok". O que ele pedir de ajuste visual entra aqui, com os testes das Tarefas 7 a 10 rodando de novo.
- [ ] **Passo 5: Commit.**
```bash
git add tools/resgate_shots.gd*
git commit -m "Resgate: fotos e medidas da cena final"
```
(Se mudou alguma `const`, ponha o arquivo no mesmo commit.)

---

### Tarefa 12: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.**
  - Na "Estrutura", ponha:
    - em `scripts/rescue/`: o resgate (`rescue_rules`, `rescue`, `helicopter`, `door_gunner`, `rescue_puppet`, `gun_mount`) e a cena final (`final_scene`, `final_bombing`, `cinema_overlay`)
    - em `scripts/fx/`: `bomb_fx` e `ragdoll_toss`
    - em `scripts/hud/`: `hud_arrow`
    - em `assets/resgate/`: o helicóptero, o caça, as animações e os sons do resgate
    - em `tools/`: `resgate_shots.gd`
  - Em "Como jogar", diga que, depois dos 250 da fase 7, vem o resgate: 60 s até o helicóptero pousar num canto sorteado, a seta amarela mostra onde, e chegar na porta termina a campanha. E que, no `Jogar fase.bat`, **7r** começa direto no resgate.
- [ ] **Passo 2: Rodar tudo.**
  - todos os testes de `tools/tests/`, com `--fixed-fps 60` nos que pedem
  - `tools/hud_shots.gd`
  - `tools/playtest.gd`

  Esperado: todos `OK`, e prints sem erro.
- [ ] **Passo 3: Commit.**
```bash
git add LEIA-ME.md
git commit -m "Resgate: LEIA-ME"
```
- [ ] **Passo 4: Lembrar o Lucas da revisão (obrigatório, pedido dele).** Ainda **não** peça para ele jogar. Diga a ele exatamente isto:

> Terminei a parte 9 (o resgate de helicóptero e a cena final), no ramo `resgate`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo resgate procurando bugs, seguindo o plano planos/2026-12-18-resgate-plano.md". Depois da revisão, você joga e aprova.

Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.

**Testes do Lucas:**
- **Pelo atalho:** `Jogar fase.bat` → `7r`. Começa no resgate, com a bullpup grande. Corra para longe do canto, espere o helicóptero, veja a seta e chegue na porta. Assista a cena até o fim e aperte Enter depois da dica.
- **Morrendo no resgate:** pelo atalho, deixe a horda pegar antes e depois do pouso, e veja as duas frases de morte.
- **Pela campanha:** jogue a fase 7 até o fim pelo `Jogar fase.bat` → `7`, e confira que não tem loja depois dela.

**Perguntas:**
- O tempo até o pouso está bom? (60 s)
- A horda do resgate está forte demais ou fraca? (+2 por morte, até 450, com no máximo 90 vivos)
- O atirador ajuda demais ou de menos? (20 de dano por tiro, rajadas de 4 a 8 por segundo, 0,6 s de pausa)
- A corrida mais lenta no resgate está boa? (6,0 m/s; andar é 4,8 e a corrida normal 7,8)
- A seta é fácil de ver?
- A lanterna apagando no resgate ficou boa? E nas outras fases, ela deve seguir o escuro? (hoje fica sempre acesa nas fases 1 a 7)

**Ajustes:**
- **resgate (tempo, horda, corrida, vento, chegada à porta):** só nas `const` do `RescueRules`
- **atirador:** só nas `const` do `DoorGunner`
- **seta:** só nas `const` do `HudArrow`
- **cena final:** só nas `const` do `FinalScene` e do `FinalBombing`
- **depois de cada ajuste:** rode `test_rescue_rules.gd`, `test_rescue_game.gd`, `test_rescue_landing.gd`, `test_door_gunner.gd`, `test_hud_rescue.gd`, `test_final_scene.gd` e `test_final_bombing.gd`
- **commit:** `"Resgate: ajuste depois de jogar"`

**Quando ele aprovar:** a campanha está completa, com as 7 fases, os 2 bosses, a loja, os túneis e o resgate. O próximo é o menu principal, que o Lucas quer "lá pra frente". Numa conversa nova com o Opus, o Lucas pede: "bora desenhar o menu principal". A ordem completa está em "Ordem dos planos", no desenho.
