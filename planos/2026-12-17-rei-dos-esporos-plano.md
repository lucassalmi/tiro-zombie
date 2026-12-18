# O Rei dos Esporos — Plano de implementação (plano 7 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** quando cai o infectado número 200 da fase 6, a terra se abre dentro da tela e sobe **O REI DOS ESPOROS**, o boss final:
- 3 m de altura, envolto numa névoa verde que queima
- chama infectados extras das nuvens de esporos
- cospe bolas de esporos que caem num círculo verde
- com metade da vida, fica furioso

A fase só fecha quando ele morre **e** o último extra cai.

**Arquitetura:**
- **Uma base de boss (`Boss`)** guarda o que os dois bosses têm em comum:
  - sair do chão
  - levar tiro e granada
  - morrer uma vez só
  - ficar caído e afundar
  - o som de dor
  - o tapa
  - andar contornando os obstáculos

  Cada boss tem um cartão de dados (`BossSpec`) com os textos, a vida, a altura, o grito e a arma do atalho de teste. A luta, a barra e o atalho leem o cartão do boss da vez. **O Abominação só é reorganizado e não muda nada no jogo.**
- **O Rei dos Esporos é um tipo novo** (`ReiDosEsporos`, em cima do `Boss`). Tem visual próprio (`ReiLook`): 6 animações do Mixamo e 3 feitas pelo Opus em `.res`.
- **As peças novas:**
  - a névoa e as nuvens: `SporeFog`, uma névoa em volume do Godot com partículas por cima
  - a bola com o círculo e a nuvem que queima: `SporeSpit`
  - a queimadura no soldado: `Player.burn`
  - o liga e desliga da névoa em volume na luz da arena: `ArenaLighting.set_spore_fog`
- **Os extras são o mesmo `Zombie` da horda,** com uma marca (o grupo `boss_extras`). O `BossFight` conta os extras vivos e só avisa o fim da luta quando o boss morreu e não sobrou nenhum.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`. Os testes que dizem `--fixed-fps 60` levam essa opção.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Fotos precisam de janela, sem `--headless`.
- A névoa em volume (`FogVolume`) só aparece no renderizador Forward+, que é o do projeto. Sem janela ela não desenha, mas os nós e os números existem e os testes conferem.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"O Rei dos Esporos, o boss da fase 6 (plano 7)"**. Leia a seção inteira antes de começar.
- Foto das 3 animações feitas pelo Opus: `C:\Zombie\saidas\zumbi\rei_dos_esporos_anims\fotos\rei_3_animacoes.png`, com o `LEIA-ME.txt` da mesma pasta.

## Estado atual e como continuar
- **Este plano só começa depois do plano 6 (o Abominação)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- **Ramo:** crie o ramo `rei-dos-esporos` a partir do `abominacao`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- **Commits:** faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - **do plano 1:**
    - `Campaign` (`on_kill`, `state`, `phase`, `phase_kills`) e `Phases.TABLE` / `Phases.get_phase(n)`
    - `main.start_phase(n)`, `parse_phase_arg`, `has_phase_arg`, `HudScreens.death_subtitle` e `HudTape.row_numbers`
  - **do plano 2:**
    - `Player.give_primary(id)`, `Player.primary`, `reserve` e `max_reserve`
    - a arma `"bullpup_big"`
  - **do plano 3:**
    - `main._phase_done()`, `Shop.ready_to_open(waited, crawlers)` e `main.shop.owned`
    - `Hud.notify(t, duration)`
    - o dinheiro da fase 6 ($4.000)
  - **do plano 4:**
    - `main.arena.lighting` (`ArenaLighting`, com `env` e `set_hour(n)`); a fase 6 é a "noite fechada"
    - `ArenaLayout.OBSTACLES`
  - **do plano 5:**
    - `ZombieLook.RENDER_LAYER` e `ZombieLook.model_height`
    - as regras de importação de textura
  - **do plano 6:**
    - `Abominacao`, `AbominacaoLook`, `BossFight`, `BossScreen`, `GroundBreak`, `HudBossBar`, `ChasePath`, `Player.push` e `Player.refill_ammo`
    - o estado `"boss"` da `Campaign`, `on_boss_killed`, `skip_to_boss`, `Phases.boss_of`, `main.wants_boss_arg` e `main.start_boss_test`
    - `Fx.soft_texture()` e `tools/boss_shots.gd`
    - os testes `test_abominacao.gd`, `test_abominacao_look.gd`, `test_boss_screen.gd`, `test_boss_game.gd` e `test_ground_break.gd`
- **Arquivos de fora do projeto** (pré-requisitos; a Tarefa 0 confere):
  - **o modelo:** `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\boss_rei_dos_esporos.fbx`
    - 57 ossos `mixamorig`
    - 24 mil triângulos
    - 1,88 m no arquivo
  - **a pele, já com os olhos verdes** (pedido do Lucas, 17/12: "um olho verde brilhante como se fosse o vermelho" do magro), em `C:\Zombie\saidas\zumbi\olhos-rei\`:
    - `rei_cor_olhos.png`: a pele verde de fungo (`B_fungo_verde.png`, 2048×2048) com os dois olhos pintados de verde
    - `rei_brilho_olhos.png`: a textura de brilho, preta, com os dois olhos em verde-ácido
    - `previa_olhos_frente.png`: como os olhos ficam de perto, de frente (feita pelo Opus no Blender)
  - **a poça ácida** (pedido do Lucas, foto 1), em `C:\Zombie\saidas\rei_dos_esporos\poca\`: `poca_acida.png` (cor com transparência, 1024×1024) e `poca_acida_brilho.png` (os fios de fungo que brilham)
  - **as 3 fotos de referência do Lucas** (17/12), em `C:\Zombie\saidas\rei_dos_esporos\referencias\`:
    - `1_poca_acida.png`: a poça que fica no chão depois da queda da bola
    - `2_bola_acida.png`: a bola
    - `3_nevoa_jatos.webp`: os jatos saindo dos ombros e a névoa no chão (no jogo, maior e mais grossa)
  - **6 animações do Mixamo** em `C:\Zombie\downloads\mixamo rei dos esporos\`, todas no esqueleto do modelo. O Opus mediu quanto o quadril anda em cada uma:
    - `Mutant Run.fbx` vem no lugar (5 cm)
    - `Mutant Breathing Idle.fbx`, `Mutant Roaring.fbx`, `Zombie Scream.fbx`, `Zombie Headbutt.fbx` e `Zombie Punching.fbx` terminam onde começaram
    - no meio do movimento, o quadril se mexe 36 cm no grito e 45 cm no soco (é o corpo indo para a frente, com os pés firmes)
    - **não** use `Walking.fbx`, `Standing React Large From Right.fbx` nem `Mutant Dying.fbx`: no lugar delas entram as 3 `.res`
  - **3 animações feitas pelo Opus** em `C:\Zombie\saidas\zumbi\rei_dos_esporos_anims\`:
    - `andar.res`, `dor.res` e `morte.res`
    - mais o `pose_conferencia.json`, com as posições dos ossos tiradas do Blender para o teste conferir
    - são `Animation` do Godot, montadas direto no esqueleto do `boss_rei_dos_esporos.fbx` importado com as **opções padrão**: faixas `Skeleton3D:mixamorig_<osso>`, giro de todos os ossos mais a posição do quadril, 30 quadros por segundo
  - **os 16 sons** tratados pelo Opus, em `C:\Zombie\saidas\sons\rei_dos_esporos\` (tabela na Tarefa 2)
- **Paradas para o Lucas** (pare, mostre e espere o "ok"):
  - na Tarefa 0, se faltar algum arquivo
  - na Tarefa 7, para aprovar as fotos (só olhar, sem jogar)
- **A vida dos dois bosses mudou depois do desenho (pedido do Lucas, 17/12).** O desenho (`planos/2026-12-16-campanha-fases-design.md`) ainda diz Abominação 6.000 e Rei 8.000, mas **valem os números deste plano:**
  - **Abominação:** 10.540 (310 dos 330 tiros da AK). Já está no código do plano 6. **Nenhuma tarefa deste plano pode trazer de volta o 6.000.**
  - **Rei dos Esporos:** 12.000 (343 dos 420 tiros da bullpup grande). Se o desenho e este plano discordarem sobre a vida, vale este plano: é decisão do Lucas, posterior ao desenho.
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - números do Rei dos Esporos: só no `ReiDosEsporos` (os do cuspe, no `SporeSpit`)
    - o que é igual nos dois bosses: só no `Boss`
    - os dados que a luta, a barra e o atalho leem: só no `BossSpec`, que cada boss monta com as próprias `const`
    - animações, modelo e olhos: só no `ReiLook`
    - os jatos dos ombros: só no `SporeJets`
    - qual fase tem boss: só em `Phases.TABLE` (chave `"boss"`)
    - ninguém escreve `if phase == 6` nem `if boss_id == "rei_dos_esporos"`
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo. Os shaders ficam em `const` dentro do `.gd`, como no `ground_break_materials.gd`.
  - **Nada de código morto:** nada de `print` esquecido nem de função que ninguém chama.
  - **Sem cópia:**
    - o que os dois bosses fazem igual vive no `Boss`
    - o modelo e a biblioteca de animações dos dois saem do `BossLook`
    - a criação de um infectado é uma função só no `main`, usada pela horda e pelos extras
- **O Abominação não muda nada no jogo.** Os testes do plano 6 continuam passando. Neles, só pode mudar o nome de uma constante que mudou de lugar, nunca um número nem uma verificação.
- **Textos exatos:**
  - faixa: `"O REI DOS ESPOROS CHEGOU"`, `"O REI DOS ESPOROS CAIU"`, `"RESTAM %d INFECTADOS"` e `"RESTA 1 INFECTADO"`
  - barra: `"REI DOS ESPOROS"`
  - morte com ele vivo: `"FASE 6 · FALTAVA O REI DOS ESPOROS"`
  - morte com ele morto e extras vivos: a frase de sempre (`"FASE 6 · FALTAVAM 12 INFECTADOS"` ou `"FASE 6 · FALTAVA 1 INFECTADO"`)
  - nenhum texto novo usa a palavra "zumbi"
- **Fora deste plano:**
  - os túneis nos muros (plano 8), e o helicóptero, o resgate e a cinemática (plano 9)
  - mudar a horda, as armas, a loja, as horas do dia ou a câmera
  - névoa em volume em qualquer outro lugar do jogo
- **Conta como falha, mesmo se "funcionar"** (do desenho):
  - **os extras:**
    - um extra contando no total da fase, a fase fechando com extra vivo, ou um extra sumindo ou caindo sozinho
    - um extra nascendo dentro de obstáculo, de muro ou fora da arena
    - mais extras vivos do que o limite
    - um infectado normal nascendo durante a luta
  - **o cuspe:**
    - saindo com ele fora da tela
    - o círculo num lugar diferente de onde a bola cai
    - machucando fora do círculo, ou não machucando dentro dele
  - **a névoa:**
    - queimando fora da área que se vê, ou não queimando dentro dela
    - a arena mudando de aparência quando ele não está, ou a névoa em volume ficando ligada depois da luta
    - a tela vermelha e o som de dor do soldado disparando sem parar dentro dela
  - **o boss:**
    - nascendo com parte do corpo fora da tela, ou sumindo de repente perto da borda
    - a animação torta, ou o pé escorregando no andar, no andar rápido e nos ataques
  - **o peso:** o jogo ficando pesado na luta com 24 extras e a névoa

## Review Focus
Cinco casos que o desenho não descreve e que mais podem pegar quem joga. Cada um ganhou um teste na tarefa dona do código.
1. **Uma granada mata o Rei e os últimos extras no mesmo quadro:**
   - a fase fecha uma vez só
   - o dinheiro entra uma vez só
   - a faixa nunca mostra "RESTAM 0"

   Coberto pela Tarefa 6 (`test_rei_fight.gd`, "tudo no mesmo quadro").
2. **O soldado morre depois que o Rei caiu** (queimado na nuvem ou por um extra):
   - a tela diz "FALTAVAM N INFECTADOS"
   - extras que morrem depois (granada no ar) não fecham a fase nem abrem a loja

   Coberto pela Tarefa 6 (`test_rei_fight.gd`, "morte com extras").
3. **Esc com bola no ar, nuvem queimando e névoa:**
   - tudo congela: a bola, o tempo da nuvem e o desenho da névoa
   - a bola cai 1 s **de jogo** depois do cuspe

   Coberto pela Tarefa 4 (`test_spore_fx.gd`, "pausa") e pela Tarefa 6 (`test_rei_fight.gd`, "pausa").
4. **Trocar de fase ou recomeçar no meio da luta, com bolas no ar:**
   - não sobra nada
   - nenhuma bola cai na fase nova
   - a névoa em volume desliga e a faixa "RESTAM" some

   Coberto pela Tarefa 6 (`test_rei_fight.gd`, "troca de fase").
5. **O Rei encostado no muro, num canto ou entre obstáculos na hora do chamado:**
   - as nuvens só estouram em chão livre; algumas podem não estourar
   - o limite conta também os extras que ainda vão subir de uma nuvem

   Coberto pela Tarefa 5 (`test_rei.gd`, "chamado no canto" e "limite com extras subindo").

---

### Tarefa 0: Ramo, arquivos e plano

**Arquivos:**
- Commit: `planos/2026-12-17-rei-dos-esporos-plano.md` e `planos/2026-12-16-campanha-fases-design.md`

- [ ] **Passo 1: Conferir os arquivos de fora.** Existem:
  - o `boss_rei_dos_esporos.fbx`
  - as 2 texturas dos olhos (`rei_cor_olhos.png` e `rei_brilho_olhos.png`) e as 2 da poça (`poca_acida.png` e `poca_acida_brilho.png`)
  - os 6 `.fbx` do Mixamo da tabela da Tarefa 2
  - `andar.res`, `dor.res`, `morte.res` e `pose_conferencia.json`
  - os 16 `.ogg` de `C:\Zombie\saidas\sons\rei_dos_esporos\`

  A seção do desenho diz que o Lucas aprovou os sons no ouvido. **Se faltar algo, pare e avise o Lucas.**
- [ ] **Passo 2: Criar o ramo.** `git checkout abominacao` e `git checkout -b rei-dos-esporos`.
- [ ] **Passo 3: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`. Se algum falhar, pare: o ramo de partida precisa estar limpo.
- [ ] **Passo 4: Commit.**
```bash
git add planos/2026-12-17-rei-dos-esporos-plano.md planos/2026-12-16-campanha-fases-design.md
git commit -m "Rei dos Esporos: plano 7 e desenho"
```

---

### Tarefa 1: A base de boss (`Boss`, `BossSpec`, `BossLook`)
Só reorganiza o código do plano 6. O Abominação continua igual no jogo.

**Arquivos:**
- Criar: `scripts/boss/boss.gd`, `scripts/boss/boss_spec.gd` e `scripts/boss/boss_look.gd`
- Modificar:
  - `scripts/boss/abominacao.gd` e `scripts/boss/abominacao_look.gd`
  - `scripts/boss/boss_fight.gd` e `scripts/boss/boss_screen.gd`
  - `scripts/hud/hud_boss_bar.gd`
  - `scripts/main.gd`: só o `start_boss_test`
- Teste: `tools/tests/test_boss_base.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Produz:**
  - **`class_name BossSpec extends RefCounted`**: só dados, sem lógica.
    - `var id: String`, `title: String`, `bar_name: String`, `arrival_text: String`
    - `var fell_text: String`: a faixa quando ele cai com extras vivos; `""` no boss que não chama ninguém
    - `var max_hp: float` e `height: float` (altura no jogo, em m)
    - `var capsule_radius: float`, `capsule_height: float` e `rise_depth: float`
    - `var arrival_sound: String`, `pain_sound: String` e `death_sound: String`
    - `var test_weapon: String`: a arma do atalho de teste
    - `var volumetric_fog: bool`: liga a névoa em volume do ambiente durante a luta
  - **`class_name Boss extends CharacterBody3D`:**
    - **sinal:** `signal killed(boss: Boss)`
    - **o que é igual nos dois** (as `const` saem do `Abominacao`, com os mesmos valores):
      - `const BOSS_LAYER := 4` e `const GROUP := "bosses"`
      - `const GRENADE_FACTOR := 4.0`
      - `const RISE_TIME := 2.0`, `DEATH_LIE_TIME := 5.0` e `SINK_TIME := 3.0`
      - `const PAIN_CHANCE := 0.3` e `PAIN_COOLDOWN := 1.2`
      - `const PUNCH_RANGE := 2.2`, `PUNCH_DAMAGE := 20.0`, `PUNCH_PUSH := 7.0` e `PUNCH_COOLDOWN := 1.5`
    - **variáveis:** `var spec: BossSpec`, `main: Node`, `target: Player`, `state: String`, `hp: float`, `model: Node3D` e `anim: AnimationPlayer`
    - **funções públicas:**
      - `func setup(p_main: Node, p_target: Player) -> void`
      - `func take_damage(amount: float, dir: Vector3, at: Vector3) -> void`: bala
      - `func explode_damage(amount: float, push: Vector3) -> void`: granada; o `push` é ignorado
      - `func is_dead() -> bool` e `func is_falling() -> bool`
      - `func on_screen() -> bool`: `BossScreen.on_screen(main.cam, global_position + Vector3(0, BossScreen.chest_height(spec.height), 0))`
      - `func soldier_distance() -> float`: na horizontal
    - **o que cada boss preenche** (funções que o boss de cima troca):
      - `func _build_look() -> Node3D`
      - `func _anim(n: String) -> String`: o nome completo da animação na biblioteca
      - `func _tick_alive(delta: float) -> void`: os estados próprios dele
      - `func _damage_factor(by_grenade: bool) -> float`: por padrão, `GRENADE_FACTOR` na granada e 1 no tiro
      - `func _on_grenade_hit() -> void`: a reação à granada; por padrão, nada
      - `func _on_risen() -> void`: por padrão, `state = "arrive"`
      - `func _on_death() -> void`: por padrão, nada
      - `func _play_punch() -> Vector2`: toca o tapa e devolve `(quando o golpe pega, quanto o tapa dura)`, em segundos
    - **o que o `Boss` faz sozinho** (sai do `Abominacao`):
      - **corpo:** camada `BOSS_LAYER`, grupo `GROUP` e nunca `"zombies"`; máscara `1 | 2`; cápsula do `spec`; o modelo de `_build_look()` girado 180°
      - **`"rise"`:**
        - imune e sem colisão
        - sobe de `-spec.rise_depth` até o chão em `RISE_TIME`
        - depois chama `_on_risen()`
      - **dano:**
        - imune em `"rise"` e em `"dead"`
        - tira `amount × _damage_factor(...)`
        - **tiro:** `blood_hit` e o som `hit`, sem cambalear; o som `spec.pain_sound` às vezes, com `PAIN_CHANCE` e `PAIN_COOLDOWN`
        - **granada:** chama `_on_grenade_hit()` e toca `spec.pain_sound`
      - **morte, uma vez só:**
        - `"dead"`, sem colisão, sai do grupo
        - toca `Death` e `spec.death_sound`
        - `killed.emit(self)` e `_on_death()`
        - fica `DEATH_LIE_TIME` deitado depois do fim da `Death`, afunda em `SINK_TIME` e some
      - **tapa:**
        - `func _try_punch() -> bool`: com o soldado a menos de `PUNCH_RANGE` e a espera zerada, vira `"punch"`, chama `_play_punch()` e toca `whoosh`
        - no momento do golpe, se o soldado ainda estiver a menos de `PUNCH_RANGE + 0.5`: `take_damage(PUNCH_DAMAGE)`, `push(direção boss → soldado × PUNCH_PUSH)` e o som `boss_hit`
        - no fim do tapa, `state = "walk"`
      - **andar:** `func _chase(speed: float, anim_speed: float, delta: float) -> void`, com `ChasePath`, virando para onde anda, com a animação a `speed / anim_speed`
      - **soldado morto:** `"idle"`, com `Idle`, e para
  - **`class_name BossLook extends RefCounted`** (o que hoje está dentro do `AbominacaoLook`):
    - `static func build_model(model_path: String, skin_path: String, roughness: float, target_height: float, cull_margin: float) -> Node3D`: o modelo na altura certa, com o material da pele em todas as malhas, `layers = ZombieLook.RENDER_LAYER` e `extra_cull_margin = cull_margin`
    - `static func build_library(files: Dictionary, looped: Array, skeleton_path: NodePath, mixamo_anim: String) -> AnimationLibrary`:
      - `files` vai do nome no jogo ao caminho completo
      - **`.fbx`:** a animação `mixamo_anim` de dentro do arquivo
      - **`.res`:** a própria `Animation`, duplicada
      - cada uma passa por `fit_tracks`; laço (`LOOP_LINEAR`) só nas de `looped`
    - `static func fit_tracks(a: Animation, skeleton_path: NodePath) -> void`: o `_fit_tracks` do plano 6
    - `static func skeleton_of(model_root: Node3D) -> Skeleton3D`
  - **cada boss** põe `spec = make_spec()` no `_init()`, para o `Boss` já ter o cartão antes do `_ready`
  - **`Abominacao extends Boss`:**
    - `static func make_spec() -> BossSpec`, montado com as `const` que já existem
    - `height` = `AbominacaoLook.TARGET_HEIGHT`
    - arma de teste `"ak"`
    - `volumetric_fog = false`
    - `fell_text = ""`
  - **`AbominacaoLook`:** as mesmas `const` e funções de hoje, por dentro chamando o `BossLook`
  - **`BossScreen`:**
    - `const CHEST_FACTOR := 0.6`
    - `static func chest_height(boss_height: float) -> float`
    - a `CHEST_HEIGHT` sai
  - **`BossFight`:**
    - `static func spec_of(boss_id: String) -> BossSpec`: `BOSSES[boss_id].make_spec()`
    - `var spec: BossSpec` (o do boss da vez) e `var boss: Boss`
    - `title(boss_id)` passa a devolver `spec_of(boss_id).title`
    - a chegada, a terra (`GroundBreak.start(..., spec.height, ...)`), o ponto (`pick_arrival_point(..., spec.height, ...)`), o texto e o som da chegada leem o `spec`
  - **`HudBossBar`:** o nome e a vida máxima vêm de `main.boss_fight.spec`
  - **`main.start_boss_test(n)`:** a arma vem de `BossFight.spec_of(Phases.boss_of(n)).test_weapon`, e `shop.owned = ["rifle", <essa arma>]`

- [ ] **Passo 1: Escrever `test_boss_base.gd`.**
  - **Cartão do Abominação:** `BossFight.spec_of("abominacao")`:
    - `title == "O ABOMINAÇÃO"`, `bar_name == "ABOMINAÇÃO"` e `arrival_text == "O ABOMINAÇÃO CHEGOU"`
    - `max_hp == 10540.0` e `height == AbominacaoLook.TARGET_HEIGHT` *(o plano 6 já subiu de 6.000 para 10.540, pedido do Lucas em 17/12; o número certo está em `Abominacao.MAX_HP`. Não volte para 6.000.)*
    - `test_weapon == "ak"`, `volumetric_fog == false` e `fell_text == ""`
  - **Herança:** um `Abominacao` novo `is Boss`, e `killed` manda o próprio boss.
  - **Peito:** `BossScreen.chest_height(2.7)` fica em 1,62 ± 0,001, e `chest_height(3.0)` em 1,8 ± 0,001.
  - **Biblioteca com `.res`:** `BossLook.build_library` com um arquivo `.res` de teste:
    - salve uma `Animation` de 1 faixa (`Skeleton3D:mixamorig_Hips`) em `user://teste_anim.res`
    - a animação aparece na biblioteca, com a faixa apontando para o `skeleton_path` dado
    - sem laço, se não estiver em `looped`
  - **Atalho:** `start_boss_test(3)` deixa a arma `"ak"` e `shop.owned == ["rifle", "ak"]`.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar** a base e passar o `Abominacao`, o `AbominacaoLook`, o `BossFight`, o `BossScreen`, o `HudBossBar` e o `main` para ela. O que o `Abominacao` faz de próprio (corrida pesada, investida, tonto e a dor de granada) fica nele, em `_tick_alive`, `_damage_factor` e `_on_grenade_hit`.
- [ ] **Passo 4: Rodar** `test_boss_base.gd` e todos os testes do plano 6: `test_abominacao.gd`, `test_abominacao_look.gd`, `test_boss_screen.gd`, `test_boss_game.gd`, `test_ground_break.gd`, `test_hud_layout.gd`, `test_hud_screens.gd` e `test_campaign.gd`. Esperado: todos `OK`, sem mudar número nem verificação nesses testes.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/boss scripts/hud/hud_boss_bar.gd scripts/main.gd tools/tests/test_boss_base.gd* tools/tests/test_abominacao.gd tools/tests/test_boss_screen.gd tools/tests/test_boss_game.gd
git commit -m "Bosses: base em comum, cartão de dados e o Abominação em cima dela"
```

---

### Tarefa 2: Modelo, animações, sons e créditos (`ReiLook`)

**Arquivos:**
- Criar:
  - `assets/models/bosses/rei_dos_esporos/rei_dos_esporos.fbx`, copiado de `boss_rei_dos_esporos.fbx`, **com as opções de importação padrão** (sem mapa de ossos e sem "rest fixer"): as `.res` foram montadas assim
  - `assets/models/bosses/rei_dos_esporos/pele_fungo.png`, copiado de `rei_cor_olhos.png` (a pele com os olhos pintados)
  - `assets/models/bosses/rei_dos_esporos/pele_brilho.png`, copiado de `rei_brilho_olhos.png`
  - `assets/models/bosses/rei_dos_esporos/anims/<nome>`: as 9 animações, copiadas e renomeadas pela tabela abaixo
  - `assets/sounds/<nome>_<n>.ogg`: os 16 sons, copiados de `C:\Zombie\saidas\sons\rei_dos_esporos\`
  - `tools/tests/dados/rei_pose_conferencia.json`, copiado de `pose_conferencia.json`
  - `scripts/boss/rei_look.gd`
- Modificar: `assets/CREDITS.txt`, `tools/tests/test_sound_files.gd`, `tools/tests/test_sfx.gd` e `scripts/zombie_eye_beam.gd` (o feixe do plano 5 passa a servir para outros olhos)
- Teste: `tools/tests/test_rei_look.gd` (novo). O `tools/tests/test_zombie_eye_beam.gd` do plano 5 tem que continuar passando **sem mudar**.

| Arquivo de origem | Copiar como (`anims/`) | Nome no jogo |
|---|---|---|
| `Mutant Breathing Idle.fbx` (Mixamo) | `parado.fbx` | `Idle` |
| `andar.res` (Opus) | `andar.res` | `Walk` |
| `Mutant Run.fbx` (Mixamo) | `andar_rapido.fbx` | `Run` |
| `Mutant Roaring.fbx` (Mixamo) | `grito.fbx` | `Roar` |
| `Zombie Scream.fbx` (Mixamo) | `chamado.fbx` | `Scream` |
| `Zombie Headbutt.fbx` (Mixamo) | `cuspe.fbx` | `Spit` |
| `Zombie Punching.fbx` (Mixamo) | `tapa.fbx` | `Punch` |
| `dor.res` (Opus) | `dor.res` | `HitReact` |
| `morte.res` (Opus) | `morte.res` | `Death` |

| Som (`assets/sounds/`) | Variações | Uso |
|---|---|---|
| `rei_scream_long` | 1 | chegada e fúria |
| `rei_scream` | 3 | chamado |
| `rei_pain` | 3 | dor (granada; e tiro, às vezes) |
| `rei_death` | 1 | morte |
| `rei_spit` | 3 | a bola saindo |
| `rei_splat` | 2 | a bola caindo no chão |
| `spore_burst` | 3 | cada nuvem estourando (chamado e queda da bola) |

O tapa usa o `boss_hit` do Abominação, e os extras saindo do chão usam o som de sempre.

**Interfaces:**
- **Consome:** `BossLook` (Tarefa 1).
- **Produz `class_name ReiLook extends RefCounted`:**
  - `const MODEL := "res://assets/models/bosses/rei_dos_esporos/rei_dos_esporos.fbx"`, `SKIN_TEXTURE := ".../pele_fungo.png"` e `ANIM_DIR := ".../anims/"`
  - `const TARGET_HEIGHT := 3.0`, `ROUGHNESS := 0.8`, `LIB := "rei"` e `MIXAMO_ANIM := "mixamo_com"`
  - `const CULL_MARGIN := 2.5`: a morte leva o corpo 2,1 m para a frente da cápsula, e o grito e o tapa vão uns 0,7 m; com essa folga ele nunca some perto da borda da tela
  - `const ANIMS := {"Idle": "parado.fbx", "Walk": "andar.res", "Run": "andar_rapido.fbx", "Roar": "grito.fbx", "Scream": "chamado.fbx", "Spit": "cuspe.fbx", "Punch": "tapa.fbx", "HitReact": "dor.res", "Death": "morte.res"}`
  - `const LOOPED := ["Idle", "Walk", "Run"]`
  - `static func build() -> Node3D`: como o `AbominacaoLook.build()`, pelo `BossLook`
  - `static func anim_name(n: String) -> String`, que devolve `"rei/" + n`
  - `static func skeleton_of(model_root: Node3D) -> Skeleton3D`
  - **os olhos verdes** (pedido do Lucas, 17/12: iguais ao vermelho do magro, só que verdes):
    - `const EYES_TEXTURE := ".../pele_brilho.png"`
    - `const EYE_GLOW := 4.0`: a força do brilho dos olhos (acertada na Tarefa 7)
    - `const EYE_COLOR := Color(0.59, 1.0, 0.24)`: o verde-ácido do meio dos olhos pintados
    - `const EYES: Array[Vector3] = [Vector3(-0.036, 1.694, 0.282), Vector3(0.036, 1.694, 0.282)]`: onde ficam os olhos, no espaço da raiz do modelo **sem escala**, medidos pelo Opus no Blender (pés no chão, olhando para `+Z`)
    - no `build`, o material da pele ganha:
      - `emission_enabled = true`, `emission = Color.BLACK` e `emission_operator = EMISSION_OP_ADD`
      - `emission_texture` = a `pele_brilho.png` e `emission_energy_multiplier = EYE_GLOW`
      - só os olhos brilham, porque o resto da textura de brilho é preto
    - no `build`, depois de pôr a escala: `ZombieEyeBeam.attach_at(model_root, skeleton, EYES, EYE_COLOR)`. É o mesmo feixe de 2 cm do magro, em verde, e nasce apagado.
- **Muda o `ZombieEyeBeam`** (plano 5), sem mudar nada no magro:
  - `static func attach_at(model_root: Node3D, skeleton: Skeleton3D, eyes_root: Array[Vector3], color: Color) -> Node3D`:
    - faz o que o `attach` faz hoje, mas com os pontos dos olhos (no espaço da raiz, sem escala) e a cor vindo de fora
    - preso ao osso `ZombieLook.HEAD`, com o mesmo `LENGTH`, abertura, inclinação e `STRENGTH`
  - `attach(model_root, skeleton)` passa a só calcular os 2 pontos do magro e chamar `attach_at(..., COLOR)`
  - a malha continua uma só. O material fica guardado por cor (um `Dictionary` de cor para material): os magros dividem um, e o Rei usa outro.
  - a conta que leva um ponto da raiz para o espaço do osso em descanso vira `static func to_bone_rest(model_root: Node3D, skeleton: Skeleton3D, bone: int, root_point: Vector3) -> Vector3`. Os jatos da Tarefa 4 usam a mesma.

- [ ] **Passo 1: Escrever `test_rei_look.gd`.** Ele verifica:
  - **Arquivos:**
    - os 9 arquivos de `anims/`, o modelo e a pele existem
    - a `pele_fungo.png.import` tem `compress/mode=2`, `mipmaps/generate=true` e `detect_3d/compress_to=0`
  - **Altura:** `ZombieLook.model_height(build())` × a escala fica em 3,0 ± 0,03.
  - **Material:** toda `MeshInstance3D` do modelo:
    - tem `layers == ZombieLook.RENDER_LAYER`
    - tem `extra_cull_margin >= ReiLook.CULL_MARGIN`
    - usa um `StandardMaterial3D` com `albedo_texture` = a pele e `roughness == 0.8`
    - e com `emission_enabled`, `emission == Color.BLACK`, `emission_texture` = a `pele_brilho.png` e `emission_energy_multiplier == EYE_GLOW`
    - a `pele_brilho.png.import` tem as mesmas opções da `pele_fungo.png.import`
  - **Olhos verdes:**
    - `build()` tem o nó `ZombieEyeBeam.NODE_NAME` com 2 `MeshInstance3D`, invisível ao montar
    - o `beam_color` do material é `EYE_COLOR`, e esse material não é o mesmo do magro
    - com o modelo na raiz, sem girar e sem tocar animação: cada olho (`mi.global_transform * Vector3(0, altura/2, 0)`, como no teste do plano 5) fica a menos de 0,03 de `EYES[i] × model_root.scale.x`, um de cada lado
  - **Biblioteca:**
    - as 9 animações estão em `"rei"`, com laço só nas 3 de `LOOPED`
    - toda faixa de toda animação aponta para um osso que existe no esqueleto do modelo
  - **Igual ao Blender** (é este teste que pega uma importação diferente da que o Opus usou):
    - para `Walk`, `HitReact` e `Death`, em cada quadro do `rei_pose_conferencia.json`, toque a animação pelo `AnimationPlayer` do `build()`, com `seek(quadro / fps, true)`
    - compare a posição de cada osso do arquivo (`skeleton.get_bone_global_pose(i).origin`) com a do arquivo × `s`
    - `s` = `get_bone_global_rest(<quadril>).origin.length()` ÷ o comprimento de `rest_hips`
    - **a maior diferença, dividida por `s`, fica abaixo de 0,5** (meio centímetro no tamanho do arquivo)
    - a conta é a mesma do `verify_anim.gd` que o Opus deixou em `C:\Zombie\saidas\zumbi\rei_dos_esporos_anims\_como_foi_feito\godot\`
  - **Mexe de verdade:** com `Walk` tocando, a pose do `mixamorig_LeftUpLeg` muda entre 0 s e metade da animação.
  - **No lugar** (medido em metros do jogo, no mundo):
    - em `Walk`, o quadril anda menos de 0,3 m na horizontal durante o ciclo (é o balanço do corpo)
    - em `Run`, menos de 0,15 m
  - **Pés presos na dor:** durante `HitReact`, `mixamorig_LeftFoot` e `mixamorig_RightFoot` andam menos de 0,02 m.
  - **Pés no chão:** parado em `Idle`, o osso mais baixo entre `mixamorig_LeftToeBase` e `mixamorig_RightToeBase` fica a 0 ± 0,12 m do chão.
  - **Deitado no fim:** no último quadro da `Death`, o quadril e a cabeça ficam abaixo de 0,6 m do chão.
  - **Virado certo:** com o modelo girado 180° (como o boss vai usar), a mão esquerda fica em `x < 0` no `Idle`.
  - **Créditos:** `assets/CREDITS.txt` cita:
    - "adhamasalah", "Necromorph Horror Creature" e "Mixamo"
    - os autores dos sons: "Wolfsinger", "Joao_Janz", "Andromadax24", "rubberduck9999", "goony124", "nebulasnails", "mrickey13", "pengo_au", "Planman" e "baidonovan"
- [ ] **Passo 2: Pôr os sons nos testes que já existem.**
  - Em `test_sound_files.gd`, ponha os 7 nomes da tabela de sons em `MIN_VARIATIONS`, com as variações da tabela.
  - Em `test_sfx.gd`, ponha os 7 nomes em `NAMES`.
- [ ] **Passo 3: Rodar** `test_rei_look.gd`, `test_sound_files.gd` e `test_sfx.gd`. Esperado: falham (faltam os arquivos e a classe).
- [ ] **Passo 4: Copiar os arquivos.** Abra o Godot uma vez sem janela (`--headless --import`) para gerar os `.import`. Depois ponha na `pele_fungo.png.import` as opções de textura do plano 5 e importe de novo. **Não mude as opções de importação do `.fbx` do modelo.**
- [ ] **Passo 5: Implementar o `ReiLook`** pelo `BossLook`. Nada de travar o quadril: a `Death` anda para a frente de propósito.
- [ ] **Passo 6: Créditos.** Em `assets/CREDITS.txt`, num bloco "O Rei dos Esporos (boss da fase 6)", ponha:
  - **o modelo:** "Necromorph Horror Creature - Dead Space Inspired", de adhamasalah, CC BY 4.0, https://sketchfab.com/3d-models/necromorph-horror-creature-dead-space-inspired-9c3a86c5ffed48ba86ba53712812f307
    - o que mudou: "de muitos para 24 mil triângulos, tentáculos encolhidos para brotos, pele verde de fungo nova, esqueleto e animações do Mixamo"
  - **as animações:** Mixamo (Adobe). Andar, dor e morte foram feitas pelo Opus a partir das do Mixamo.
  - **os sons**, com o número do Freesound e a licença como está na tabela do desenho:
    - Wolfsinger, "inhuman screech" (25713), CC BY
    - Joao_Janz, "crazy creature screeching 1_1" e "1_3" (483763 e 483761), CC0
    - Andromadax24, "s_pain_slith" (177451, 177438 e 177441) e "s_death_slith_01" (177428), CC BY
    - rubberduck9999, "gross monster spitting belching effect 02" (676317), CC0
    - goony124, "zombiespit" (712957), CC BY
    - nebulasnails, "wet splat 1" (495118), CC0
    - mrickey13, "splatsquish 2" (515619), CC0
    - pengo_au, "steam_burst" (90143), CC0
    - Planman, "poof of smoke" (208111), CC0
    - baidonovan, "carbonation release and fizz" (187332), CC0
  - Diga também que os sons foram cortados, afinados no mesmo tom e nivelados pelo Opus.
- [ ] **Passo 7: Rodar** os 3 testes do passo 3, `test_abominacao_look.gd`, `test_zombie_eye_beam.gd` e `test_zombie_look.gd`. Esperado: todos `OK`.
- [ ] **Passo 8: Commit.**
```bash
git add assets/models/bosses/rei_dos_esporos assets/sounds/rei_* assets/sounds/spore_burst_* assets/CREDITS.txt scripts/boss/rei_look.gd* scripts/zombie_eye_beam.gd tools/tests/test_rei_look.gd* tools/tests/dados tools/tests/test_sound_files.gd tools/tests/test_sfx.gd
git commit -m "Rei dos Esporos: modelo, olhos verdes, 9 animações, sons e créditos"
```

---

### Tarefa 3: Queimadura no soldado, a névoa no ambiente e os extras no `main`

**Arquivos:**
- Modificar:
  - `scripts/player.gd`
  - `scripts/arena/arena_lighting.gd`
  - `scripts/main.gd`
  - `scripts/boss/boss_fight.gd`: só a contagem de extras
- Teste: `tools/tests/test_player_burn.gd` (`--fixed-fps 60`), `tools/tests/test_boss_extras.gd` (`--fixed-fps 60`) e `tools/tests/test_arena_lighting.gd` (acrescentar)

**Interfaces:**
- **Produz:**
  - **`Player`:**
    - `const BURN_FEEDBACK_INTERVAL := 0.6`
    - `func burn(amount: float) -> void`:
      - tira `amount` da vida na hora, a cada chamada; morto, não faz nada
      - zera a espera da cura sozinha, como o `take_damage`
      - o aviso de dor (`hurt.emit` com o que queimou desde o último aviso, e o som `hurt`) sai **no máximo a cada `BURN_FEEDBACK_INTERVAL`**, contando também o último `take_damage`
      - com a vida em 0, morre igual ao `take_damage`; a parte de morrer vira uma função só, usada pelos dois
  - **`ArenaLighting`:**
    - `const SPORE_FOG_LENGTH := 40.0`: alcance da névoa em volume; a câmera fica a uns 17 m do soldado
    - `func set_spore_fog(on: bool) -> void`:
      - ligada: `env.volumetric_fog_enabled = true`, com `volumetric_fog_density = 0.0` (o resto da arena não ganha névoa) e `volumetric_fog_length = SPORE_FOG_LENGTH`
      - desligada: `env.volumetric_fog_enabled = false`
      - não mexe na névoa comum de distância (`fog_*`)
    - `func spore_fog_on() -> bool`
    - `set_hour` e a troca de hora não mexem na névoa em volume
  - **`BossFight`:**
    - `const EXTRA_GROUP := "boss_extras"`
    - `static func count_extras(tree: SceneTree) -> int`: os nós de `EXTRA_GROUP` que ainda estão em `"zombies"`. A metade rastejando sai de `"zombies"` ao morrer, então não conta.
  - **`main`:**
    - `func _make_zombie(pos: Vector3) -> Zombie`:
      - o que o `_spawn_zombie` faz hoje com o ponto dado: `setup_phase` com `campaign.stats()`, giro sorteado, `zombies_node`, `fx.dirt_burst` e o som `zombie_rise`
      - o `_spawn_zombie` passa a usar esta função
    - `func spawn_extra(pos: Vector3) -> Zombie`: `_make_zombie(pos)` no grupo `BossFight.EXTRA_GROUP`, com o `killed` ligado a `_on_extra_killed`
    - `func _on_extra_killed(z: Zombie) -> void`:
      - `kills += 1`
      - se `player.dead`, para aí
      - senão, `_roll_drop(z.global_position, false)`
      - **não** chama `campaign.on_kill()` nem `hud.on_kill()`
    - `func _roll_drop(pos: Vector3, allow_grenade := true) -> void`: a mesma sorte de hoje; com `allow_grenade` falso, a faixa da granada não solta nada

- [ ] **Passo 1: Escrever `test_player_burn.gd`.** Cena do jogo, soldado parado, sem infectados.
  - **Queima o certo:** `burn(15.0 / 60.0)` a cada quadro por 120 quadros tira 30 ± 0,1.
  - **Aviso sem disparar:** nesses 120 quadros, o sinal `hurt` sai 3 ou 4 vezes, e o som `hurt` toca 3 ou 4 vezes (conte pelo `sfx.played`).
  - **Junto com tiro:** um `take_damage(10)` no meio da queimadura dá o aviso dele, e o próximo aviso da queimadura só sai 0,6 s depois.
  - **Não cura queimando:** 5 s queimando 1 por segundo, a vida só desce.
  - **Morre:** com 5 de vida, `burn(10)` deixa `dead == true`, vida 0 e o sinal `died` uma vez. Um `burn` depois disso não faz nada.
- [ ] **Passo 2: Em `test_arena_lighting.gd`, acrescente:**
  - começa com `spore_fog_on() == false` e `env.volumetric_fog_enabled == false`
  - `set_spore_fog(true)`: ligada, com `volumetric_fog_density == 0.0` e `volumetric_fog_length == SPORE_FOG_LENGTH`
  - `set_hour(5)` com ela ligada: continua ligada
  - `set_spore_fog(false)`: desligada, e `fog_density`, `fog_light_color` e `background_color` iguais aos de antes de ligar
- [ ] **Passo 3: Escrever `test_boss_extras.gd`.** Cena do jogo com `start_phase(6)`, sem infectados nascendo (`pending = 0`).
  - **Nasce certo:** `spawn_extra(Vector3(4, 0, 4))`:
    - está nos grupos `"zombies"` e `"boss_extras"`
    - começa em `(4, 0, 4)` na horizontal e sai do chão como os outros
    - tem a força da fase 6 (a mesma vida que um `_spawn_zombie` da fase 6)
    - `BossFight.count_extras(get_tree()) == 1`
  - **Morre certo:** matar o extra com tiro:
    - `kills` cresce 1
    - `campaign.phase_kills` e `HudTape.row_numbers(campaign)` não mudam
    - `count_extras` volta a 0
  - **Rastejando não conta:** um extra morto por granada que vira metade rastejando não conta em `count_extras`.
  - **Só munição:**
    - com `grenades = 0` e a reserva da principal pela metade, matar 300 extras seguidos (criar e matar) não cria nenhum `Pickup` de granada
    - e cria pelo menos um de munição
  - **Horda igual:** `_spawn_zombie` continua criando infectados fora do grupo `"boss_extras"`, com o `killed` ligado a `_on_zombie_killed`.
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar.**
- [ ] **Passo 6: Rodar** `test_player_burn.gd`, `test_boss_extras.gd`, `test_arena_lighting.gd`, `test_player_push.gd`, `test_phases_game.gd` e `test_hud_hooks.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/player.gd scripts/arena/arena_lighting.gd scripts/main.gd scripts/boss/boss_fight.gd tools/tests/test_player_burn.gd* tools/tests/test_boss_extras.gd* tools/tests/test_arena_lighting.gd
git commit -m "Rei dos Esporos: queimadura no soldado, névoa em volume desligada e extras no main"
```

---

### Tarefa 4: A névoa e as nuvens (`SporeFog`), os jatos dos ombros (`SporeJets`) e a bola com o círculo e a poça (`SporeSpit`)

**Arquivos:**
- Criar:
  - `scripts/fx/spore_fog.gd`, `scripts/fx/spore_jets.gd` e `scripts/boss/spore_spit.gd`
  - `assets/textures/fx/poca_acida.png` e `assets/textures/fx/poca_acida_brilho.png`, copiados de `C:\Zombie\saidas\rei_dos_esporos\poca\` (crie a pasta `fx`), com as opções de textura do plano 5 no `.import`
- Teste: `tools/tests/test_spore_fx.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:** `Player.burn` (Tarefa 3), `ZombieEyeBeam.to_bone_rest` e `ReiLook` (Tarefa 2; o `ReiLook` só no teste dos jatos), `ZombieLook.RENDER_LAYER`, `Fx.soft_texture()`, `HudStyle.SPORE` e `main.sfx`.
- **Produz:**
  - **`class_name SporeFog extends Node3D`:**
    - **constantes:**
      - `const GROUP := "spore_fogs"`
      - `const GROW_TIME := 0.4`: a nuvem aparece rápido
      - `const DISSOLVE_TIME := 3.0`
      - `const FLOW_SPEED := 0.35`
      - `const RAGE_DENSITY := 1.8`: a névoa da fúria fica mais grossa
      - `const RAGE_DARKEN := 0.6`: e mais escura
    - **`func setup(radius: float, height: float, life := -1.0) -> void`:**
      - `life` < 0 dura até `dissolve`
      - `life` > 0 dissolve sozinha depois de `life` s
    - `func follow(node: Node3D) -> void`: segue o nó na horizontal, sempre com `y = 0`
    - `func set_rage(on: bool) -> void`
    - `func dissolve(time := DISSOLVE_TIME) -> void`: some aos poucos e sai da cena
    - `func strength() -> float`: de 0 a 1, quanto ela está aparecendo agora
    - `var fog: FogVolume`, `var flow_time: float`
  - **`class_name SporeSpit extends Node3D`:**
    - **constantes:**
      - `const GROUP := "spore_spits"`
      - `const FLIGHT_TIME := 1.0`, `ARC_HEIGHT := 3.5` e `BALL_SIZE := 0.35` (o diâmetro)
      - `const RADIUS := 1.2`
      - `const HIT_DAMAGE := 20.0`
      - `const CLOUD_BURN := 10.0` e `CLOUD_TIME := 3.0`
      - `const RING_LIFT := 0.008`: o anel fica a 8 mm do chão, acima das rachaduras e do buraco do `GroundBreak`
      - `const RING_EDGE := 0.06`: a largura da borda, em fração do raio
      - `const PUDDLE_SIZE := 2.6`: o lado do quadrado da poça. A mancha da textura ocupa uns 80% dele, então a poça fica um pouco para dentro do anel.
      - `const PUDDLE_LIFT := 0.005`: a poça fica embaixo do anel
      - `const PUDDLE_GROW := 0.25` e `PUDDLE_FADE := 0.6`: a poça se espalha em 0,25 s e some nos últimos 0,6 s da nuvem
      - `const PUDDLE_GLOW := 1.5`
      - `const SPLASH_DROPS := 28`
    - **sinal:** `signal landed(hit: bool)`
    - `var stage: String`: `"flying"`, `"cloud"` ou `"done"`
    - `func launch(p_main: Node, from: Vector3, to: Vector3) -> void`
    - `static func ball_position(from: Vector3, to: Vector3, t: float) -> Vector3`, com `t` de 0 a 1
    - `func ring_fill() -> float`: de 0 a 1 durante o voo
    - `func ring_visible() -> bool`
    - `func puddle_fade() -> float`: de 0 a 1, quanto a poça está aparecendo
  - **`class_name SporeJets extends RefCounted`** (`scripts/fx/spore_jets.gd`): os jatos de esporos dos brotos dos ombros, como na foto 3 do Lucas (`3_nevoa_jatos.webp`)
    - `const NODE_NAME := "JatosEsporos"`
    - **os 4 jatos** (2 por ombro), medidos pelo Opus no Blender, no espaço da raiz **sem escala**, olhando para `+Z`. `s` é +1 para os do lado esquerdo do modelo e −1 para os do direito:

      | Jato | Osso | Ponto | Direção |
      |---|---|---|---|
      | de trás: o broto enrolado em cima do ombro | `mixamorig_LeftShoulder` / `mixamorig_RightShoulder` | `(0.25 s, 1.69, 0.05)` | `(0.35 s, 1.0, −0.25)`: para cima, um pouco para fora e para trás |
      | da frente: o cacho de espinhos na frente do ombro | `mixamorig_LeftArm` / `mixamorig_RightArm` | `(0.30 s, 1.68, 0.17)` | `(1.0 s, 0.7, 0.15)`: para fora e para cima |

      São os ossos que mais mexem a pele nesses pontos, então os jatos acompanham o corpo em todas as animações. A foto de conferência do Opus está em `C:\Zombie\saidas\rei_dos_esporos\referencias\jatos_no_modelo.png`.
    - **cada jato:** um `CPUParticles3D` dentro de um `BoneAttachment3D` do osso da tabela, com o ponto levado ao espaço do osso pelo `ZombieEyeBeam.to_bone_rest`, e com o `+Y` local (`direction = Vector3.UP`) virado para a direção da tabela
      - `local_coords = false`: a fumaça fica no mundo e, quando ele anda, vira rastro
      - `const AMOUNT := 14`, `LIFETIME := 1.4`, `SPEED := 2.0` (m/s, saindo) e `SPREAD_DEG := 12.0`
      - a fumaça cresce de 0,15 m para 0,7 m (`scale_amount_curve`), sobe devagar (gravidade `(0, 0.3, 0)`) e vai freando (`damping`)
      - `Fx.soft_texture()`, material **iluminado** e transparente, `const COLOR := Color(0.55, 0.85, 0.35, 0.55)`, sumindo até o fim da vida, com um brilho próprio fraco para aparecer na noite fechada
      - sem sombra e com `layers = ZombieLook.RENDER_LAYER`
    - `const RAGE_SPEED := 1.5`: na fúria, os jatos saem 1,5 vez mais rápidos e a cor escurece `SporeFog.RAGE_DARKEN`, como a névoa
    - `static func attach(model_root: Node3D, skeleton: Skeleton3D) -> Node3D`: monta os 4 com `emitting = false`
    - `static func set_on(model_root: Node3D, on: bool) -> void` e `static func set_rage(model_root: Node3D, on: bool) -> void`: acham o `NODE_NAME` como o `ZombieEyeBeam.set_on`; se não acharem, não fazem nada
    - `static func emitters(model_root: Node3D) -> Array[CPUParticles3D]`
- **Como fica** (o desenho manda; aqui estão as decisões de código):
  - **`SporeFog`:**
    - **a névoa:**
      - um `FogVolume` em forma de cilindro, do raio dado e da altura dada, com o pé no chão
      - o material é um `ShaderMaterial` com `shader_type fog`, numa `const SHADER`
      - **uniforms:** `density`, `fade`, `flow_time`, `rage`, `radius` e `height`
      - **densidade:**
        - ruído 3D na posição **do mundo** (`WORLD_POSITION`), andando com `flow_time`
        - mais densa embaixo, sumindo para cima
        - sumindo para a borda até **zero exatamente no `radius`**: a área que se vê é a área que queima
      - **cor:** `ALBEDO` verde-acinzentado escuro, escurecendo com `rage`; `EMISSION` verde bem fraco, da cor `HudStyle.SPORE`, para aparecer na noite fechada
      - **pausa:** o movimento usa o uniform `flow_time`, que anda no `_process` (nunca o `TIME` do shader). Com o Esc, ela para.
    - **as partículas** (`CPUParticles3D`, com `local_coords = false`):
      - **fiapos:**
        - fumaça verde-acinzentada com `Fx.soft_texture()`
        - material **iluminado** e transparente
        - subindo devagar e escapando para os lados
      - **esporos:** pontinhos verdes pequenos, com brilho fraco (`HudStyle.SPORE`)
      - as quantidades ficam proporcionais à área: a névoa dele (3 m) tem uns 24 fiapos e 60 esporos, e uma nuvem de 1 m, uns 6 e 12
    - **no grupo `GROUP`**, para o `BossFight` saber quando a última sumiu
    - `strength()` vai de 0 a 1 em `GROW_TIME` e volta a 0 no `dissolve`; a densidade e as partículas acompanham
  - **`SporeSpit`:**
    - **o arco:** `ball_position` é uma parábola: a altura é a reta entre os dois pontos mais `4 × ARC_HEIGHT × t × (1 − t)`
    - **a bola** (como a foto 2 do Lucas, `2_bola_acida.png`: ácido verde vivo, molhado e brilhante):
      - esfera de `BALL_SIZE` de diâmetro, com um `ShaderMaterial` numa `const BALL_SHADER`
      - **a superfície treme:** no `vertex()`, a esfera se deforma até 12% do raio com um ruído que anda com o uniform `flow_time`. Ele anda no `_physics_process`, então para no pause.
      - **a cor:** verde-ácido (`ALBEDO` uns `(0.30, 0.85, 0.10)`), lisa e molhada (`ROUGHNESS` 0,06 e `SPECULAR` 0,8)
      - **o brilho de dentro:** `EMISSION` verde-amarelado, uns `(0.70, 1.0, 0.20)`. É forte no meio e fraco na borda (`(1 − fresnel)²`), para o miolo parecer aceso como na foto.
      - **um pouco transparente:** `ALPHA` de 0,8 no meio a 1,0 na borda (pelo `fresnel`)
      - **o rastro:** dois `CPUParticles3D` com `local_coords = false`, soltando só durante o voo:
        - **gotas:** umas 24 esferas pequenas (3 a 7 cm), com o mesmo verde molhado (um `StandardMaterial3D` dividido por todas). Ficam esticadas no sentido do movimento (`particle_flag_align_y`, com a malha mais comprida em `y`), saem para trás devagar, caem com a gravidade e vivem 0,45 s.
        - **esporos:** uns 8 fiapos de fumaça verde (`Fx.soft_texture()`), com vida de 0,6 s
    - **o círculo** (um plano deitado em `to`, a `RING_LIFT` do chão):
      - `ShaderMaterial` `unshaded`, numa `const RING_SHADER`, na cor `HudStyle.SPORE`
      - **borda:** o anel de raio `RADIUS` e largura `RING_EDGE × RADIUS`, opaco e com brilho
      - **preenchimento:** de `RADIUS × (1 − fill)` até a borda, mais fraco (35%), fechando da borda para o centro durante o voo
    - **a queda:** quando o tempo de voo chega a `FLIGHT_TIME` (contado em `_physics_process`, então pausa junto):
      - se o soldado está vivo e a até `RADIUS` do centro, na horizontal: `take_damage(HIT_DAMAGE)`
      - o som `rei_splat`, `landed.emit(hit)`, e uma `SporeFog` de raio `RADIUS` e vida `CLOUD_TIME` no lugar
      - a bola some e o rastro para de soltar (as gotas que já saíram terminam de cair)
      - **o respingo:** um `CPUParticles3D` de tiro único (`one_shot` e `explosiveness = 1`) com `SPLASH_DROPS` gotas iguais às do rastro. Elas saem para cima e para os lados (abertura de 70°, de 2,5 a 5,5 m/s), caem com a gravidade e vivem 0,8 s.
      - **a poça** (como a foto 1 do Lucas, `1_poca_acida.png`): um plano deitado de `PUDDLE_SIZE`, a `PUDDLE_LIFT` do chão, embaixo do anel, girado num ângulo sorteado para as poças não ficarem iguais
        - `ShaderMaterial` numa `const PUDDLE_SHADER`: `ALBEDO` e `ALPHA` da `poca_acida.png`, molhada (`ROUGHNESS` 0,08), e `EMISSION` = `poca_acida_brilho.png` × `PUDDLE_GLOW`, pulsando devagar com o `flow_time`
        - `depth_draw_never` e sem sombra. Ela recebe a luz da cena, então a lanterna brilha nela.
        - cresce de 0 ao tamanho cheio em `PUDDLE_GROW`, fica durante a nuvem e some nos últimos `PUDDLE_FADE` s dela, junto com o anel (`puddle_fade()` vai de 1 a 0)
      - o preenchimento some, e a borda continua acesa
    - **a nuvem que queima:** durante `CLOUD_TIME`, a cada quadro, com o soldado vivo dentro de `RADIUS`: `burn(CLOUD_BURN × delta)`. No fim, o anel some e o nó sai da cena.
    - **fica no `main.world`**, fora do boss: as bolas que já estavam no ar caem normalmente mesmo que ele morra

- [ ] **Passo 1: Escrever `test_spore_fx.gd`.** Cena do jogo, sem infectados.
  - **Arco:**
    - `ball_position(a, b, 0.0) == a` e `ball_position(a, b, 1.0) == b`
    - em `t = 0.5`, a altura passa da média das duas pontas mais `ARC_HEIGHT` × 0,99
    - para `t` de 0 a 1, nenhuma altura fica abaixo da reta entre as pontas
  - **A bola cai na hora e no lugar:** `launch(main, Vector3(0, 2.7, -7), Vector3(0, 0, 0))`, com o soldado em `(0, 0, 0)` parado:
    - o círculo aparece no mesmo quadro, centrado em `(0, 0, 0)`
    - `ring_fill()` cresce de 0 até perto de 1
    - `landed` sai depois de **60 quadros ± 1**
    - a bola está a menos de 0,05 m do centro do círculo nessa hora
    - o soldado perde **exatamente 20** na queda
  - **Nuvem queima:** o soldado parado no centro perde mais 30 ± 0,5 nos 3 s seguintes, e o anel fica visível até o fim deles. Depois, o nó saiu da cena.
  - **Escapou:** o soldado anda 2 m para o lado logo depois do lançamento e fica lá. Ele perde 0, e `landed` sai com `hit == false`.
  - **Na borda:** com o soldado a 1,15 m do centro, perde 20; a 1,25 m, perde 0.
  - **A bola e a poça:**
    - a bola usa um `ShaderMaterial` com o uniform `flow_time`, e o rastro está soltando durante o voo
    - na queda: a bola fica invisível, o rastro para, o respingo (`one_shot`) começa a soltar e a poça aparece centrada no ponto da queda, a `PUDDLE_LIFT` do chão
    - `puddle_fade()` é 1 no meio da nuvem e 0 no fim dela
    - a poça e o anel somem juntos
  - **Jatos** (com `ReiLook.build()` na raiz, sem girar e sem tocar animação, e `SporeJets.attach(model, ReiLook.skeleton_of(model))`):
    - são 4 `CPUParticles3D`, todos com `emitting == false` e `local_coords == false`, cada um dentro de um `BoneAttachment3D` com o `bone_name` da tabela
    - cada um fica a menos de 0,05 m do ponto da tabela × `model.scale.x`, e o `+Y` dele aponta para a direção da tabela (`dot` > 0,95)
    - `set_on(model, true)` liga os 4, e `set_on(model, false)` desliga
    - `set_rage(model, true)`: a velocidade de saída fica `SPEED × RAGE_SPEED`
    - num modelo sem jatos, `set_on` e `set_rage` não dão erro
  - **Névoa:**
    - `setup(3.0, 2.0)`: o `FogVolume` tem o raio e a altura dados, e o shader tem `radius == 3.0`
    - `strength()` chega a 1 em `GROW_TIME` ± 2 quadros
    - `follow(n)`: com `n` em `(5, -3, 2)`, a névoa fica em `(5, 0, 2)`
    - `set_rage(true)`: a densidade do material sobe `RAGE_DENSITY` vezes e o albedo escurece
    - `dissolve(3.0)`: `strength()` chega a 0 em 3 s ± 2 quadros, e o nó sai da cena e do grupo
    - `setup(1.0, 1.0, 2.5)`: sai da cena sozinha em `2.5 + DISSOLVE_TIME` ± 0,1 s
    - nenhum nó dentro dela é um `CollisionObject3D`
  - **Pausa** (Review Focus 3): com a bola a 0,4 s do lançamento e uma `SporeFog` viva, `get_tree().paused = true` por 60 quadros:
    - a posição da bola, o `ring_fill()` e o `flow_time` da bola e da névoa não mudam
    - despausado, `landed` sai 0,6 s ± 2 quadros depois
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar** `SporeFog`, `SporeJets` e `SporeSpit`, e copiar as 2 texturas da poça.
- [ ] **Passo 4: Rodar** `test_spore_fx.gd` e `test_player_burn.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.**
```bash
git add scripts/fx/spore_fog.gd* scripts/fx/spore_jets.gd* scripts/boss/spore_spit.gd* assets/textures/fx tools/tests/test_spore_fx.gd*
git commit -m "Rei dos Esporos: névoa, jatos dos ombros, bola ácida, poça e nuvem que queima"
```

---

### Tarefa 5: O boss (`ReiDosEsporos`)

**Arquivos:**
- Criar: `scripts/boss/rei_dos_esporos.gd`
- Modificar: `scripts/boss/boss_fight.gd` (só pôr o Rei na tabela `BOSSES`) e `tools/boss_shots.gd` (a cena `rei_anim`)
- Teste: `tools/tests/test_rei.gd` (`--fixed-fps 60`)

**Interfaces:**
- **Consome:**
  - `Boss`, `BossSpec`, `BossScreen.chest_height` (Tarefa 1)
  - `ReiLook` (Tarefa 2)
  - `Player.burn`, `main.spawn_extra` e `BossFight.count_extras` (Tarefa 3)
  - `SporeFog`, `SporeJets` e `SporeSpit` (Tarefa 4)
  - `ZombieEyeBeam.set_on` (plano 5)
- **Produz `class_name ReiDosEsporos extends Boss`:**
  - **textos:**
    - `const TITLE := "O REI DOS ESPOROS"` e `const BAR_NAME := "REI DOS ESPOROS"`
    - `const ARRIVAL_TEXT := "O REI DOS ESPOROS CHEGOU"` e `const FELL_TEXT := "O REI DOS ESPOROS CAIU"`
  - **vida e teste:**
    - `const MAX_HP := 12000.0`: **pedido do Lucas, 17/12** (no desenho era 8.000; a proposta era 14.000 e ele escolheu 12.000). Ele quer que quem mira melhor leve vantagem, como no Abominação (10.540 = 310 dos 330 tiros da AK).
      - a conta: a bullpup grande leva 420 tiros (60 no pente e 360 de reserva) de 35 = 14.700. Os 12.000 são 343 desses tiros (82% da munição)
      - com as 3 granadas na mão (3 × 1.080 = 3.240), ele cai com uns 251 tiros de bullpup e sobram uns 169 para os extras
      - com a pistola (munição sem fim) dá para terminar a luta, mais devagar
      - fica 14% acima do Abominação (10.540), e sobra mais munição para os extras do que sobrava no Abominação, porque aqui a luta tem infectados em volta
    - `const TEST_WEAPON := "bullpup_big"`
    - `const RAGE_AT := 0.5`
  - **velocidade:**
    - `const WALK_SPEED := 1.0` e `RAGE_WALK_SPEED := 1.6`
    - `const HURRY_SPEED := 3.5` e `RAGE_HURRY_SPEED := 4.5`
    - `const HURRY_START_DIST := 12.0` e `HURRY_STOP_DIST := 10.0`
  - **névoa:**
    - `const FOG_RADIUS := 3.0` e `FOG_HEIGHT := 2.0`: o Lucas pediu a névoa "maior e mais névoa" (17/12). A área que queima acompanha a que se vê.
    - `const FOG_BURN := 15.0`
  - **chamado:**
    - `const SUMMON_INTERVAL := 8.0` e `RAGE_SUMMON_INTERVAL := 5.0`
    - `const SUMMON_CLOUDS := 3` e `EXTRAS_PER_CLOUD := 2`
    - `const EXTRA_GAP := 0.4`: o segundo extra de cada nuvem sobe 0,4 s depois do primeiro
    - `const CLOUD_DIST_MIN := 2.0` e `CLOUD_DIST_MAX := 3.5`
    - `const CLOUD_RADIUS := 1.0`, `CLOUD_HEIGHT := 1.2` e `CLOUD_LIFE := 2.5`
    - `const CLOUD_TRIES := 12` e `CLOUD_SPACING := 1.5`
    - `const EXTRA_LIMIT := 18` e `RAGE_EXTRA_LIMIT := 24`
    - `const OFFSCREEN_SUMMON_INTERVAL := 2.0` e `OFFSCREEN_CLOUDS := 1`: o chamado fora da tela (pedido do Lucas, 17/12, veja "Chamado fora da tela")
  - **cuspe:**
    - `const SPIT_CD_MIN := 3.5` e `SPIT_CD_MAX := 4.5`
    - `const SPIT_MIN_DIST := 5.0`
    - `const FAN_SIDE := 2.5` e `RAGE_BALLS := 3`
    - `const ARENA_KEEP := 0.5`: as bolas do leque caem pelo menos 0,5 m dentro do muro
  - **o resto:**
    - `const HURT_TIME := 1.0`
    - `const RISE_DEPTH := 3.2`
    - `const CAPSULE_RADIUS := 0.55` e `CAPSULE_HEIGHT := 2.8`
  - **medidos pelo construtor no Passo 3:**
    - `WALK_ANIM_SPEED` e `RUN_ANIM_SPEED`
    - `SCREAM_BURST_TIME`: o pico do grito do chamado
    - `SPIT_RELEASE_TIME` e `SPIT_ANIM_SCALE`
    - `PUNCH_FROM`, `PUNCH_TO` e `PUNCH_HIT_TIME`
    - `ROAR_RAGE_FROM` e `ROAR_RAGE_TO`
  - **estado:** `var state`: `"rise"`, `"arrive"`, `"walk"`, `"hurry"`, `"summon"`, `"spit"`, `"punch"`, `"hurt"`, `"rage"`, `"idle"` ou `"dead"`
  - **variáveis:**
    - `var raged: bool`
    - `var aura: SporeFog`
    - `var pending_spawns: Array`: os extras que ainda vão subir, cada um com o tempo que falta e o ponto
  - **funções:**
    - `static func make_spec() -> BossSpec`:
      - os textos e a vida acima
      - `height = ReiLook.TARGET_HEIGHT`
      - os sons `rei_scream_long`, `rei_pain` e `rei_death`
      - `test_weapon = TEST_WEAPON` e `volumetric_fog = true`
    - `static func keeps_hurrying(hurrying: bool, dist: float, visible: bool) -> bool`
    - `static func summon_budget(alive: int, limit: int) -> int`: `clampi(limit - alive, 0, SUMMON_CLOUDS × EXTRAS_PER_CLOUD)`
    - `static func wants_spit(dist: float, visible: bool, cd_left: float) -> bool`
    - `static func fan_targets(boss_pos: Vector3, soldier_pos: Vector3, count: int) -> Array[Vector3]`
    - `static func cloud_ok(p: Vector3, others: Array[Vector3]) -> bool`
    - `static func pick_cloud_points(center: Vector3, count: int, rng: RandomNumberGenerator) -> Array[Vector3]`
    - `static func in_fog(boss_pos: Vector3, soldier_pos: Vector3) -> bool`
    - `func extras_planned() -> int`: os extras vivos (`BossFight.count_extras`) mais `pending_spawns.size()`
- **Como ele se comporta** (o desenho manda; aqui estão as decisões de código):
  - **Modelo:** `ReiLook.build()`. `_anim(n)` é `ReiLook.anim_name(n)`.
  - **Nascer:**
    - no `setup`, ele cria a `aura`: uma `SporeFog` no `main.world`, `setup(FOG_RADIUS, FOG_HEIGHT)` e `follow(self)`. A névoa já sai do buraco junto com ele.
    - no `_build_look`, depois do `ReiLook.build()`: `SporeJets.attach(model, ReiLook.skeleton_of(model))`. No `setup`, `SporeJets.set_on(model, true)`: os jatos também já saem do buraco.
    - no `_on_risen()`, além do que o `Boss` já faz: `ZombieEyeBeam.set_on(model, true)`. O feixe verde acende quando ele termina de sair do chão.
    - `"rise"`: toca o `Roar` desde o começo
    - `"arrive"`: termina o `Roar` parado (já leva dano)
    - depois disso, `"walk"`, com a espera do chamado zerada: o primeiro chamado vem logo depois do grito
  - **Andar e apressar:**
    - `"walk"` usa `WALK_SPEED`, e `"hurry"` usa `HURRY_SPEED` (`Run`); furioso, `RAGE_WALK_SPEED` e `RAGE_HURRY_SPEED`
    - a troca entre os dois segue `keeps_hurrying`, com o `on_screen()` do `Boss`:
      - parado no passo normal, ele apressa com o soldado a mais de 12 m ou fora da tela
      - apressado, volta ao passo normal quando chega a 10 m e está na tela
  - **As esperas** do chamado e do cuspe só correm em `"walk"` e `"hurry"`.
  - **Ordem quando duas coisas estão prontas no mesmo quadro:** fúria, tapa (`_try_punch`), chamado e cuspe.
  - **Névoa queima:** de `"arrive"` até morrer, a cada quadro, com o soldado vivo e `in_fog`: `target.burn(FOG_BURN × delta)`. A área não muda na fúria.
  - **Chamado:**
    - **começo:**
      - `budget = summon_budget(extras_planned(), limite)`, e o limite é `EXTRA_LIMIT` ou, furioso, `RAGE_EXTRA_LIMIT`
      - com `budget == 0`, nada acontece e a espera recomeça
      - senão, `"summon"`, com `Scream` e o som `rei_scream`
    - **em `SCREAM_BURST_TIME`:**
      - `pick_cloud_points(global_position, ceili(budget / 2.0), rng)`
      - em cada ponto: uma `SporeFog` (`CLOUD_RADIUS`, `CLOUD_HEIGHT`, `CLOUD_LIFE`), o som `spore_burst` e 2 extras em `pending_spawns` (um agora e outro `EXTRA_GAP` depois), sem passar do `budget`
      - nuvem sem lugar não estoura
    - **fim:** no fim do `Scream`, `"walk"`; a espera recomeça com `SUMMON_INTERVAL` ou `RAGE_SUMMON_INTERVAL`
  - **Chamado fora da tela** (pedido do Lucas, 17/12: perdeu o Rei de vista, ele "começa a gerar infectado sem parar"):
    - uma espera própria, `var _offscreen_summon_left: float`, que só corre em `"walk"` e `"hurry"` e só com `on_screen()` falso. Ela começa zerada e não mexe na espera do chamado normal, que continua correndo do mesmo jeito.
    - quando ela acaba: `budget = mini(summon_budget(extras_planned(), limite), OFFSCREEN_CLOUDS × EXTRAS_PER_CLOUD)`, com o mesmo limite do chamado normal (18, ou 24 furioso)
    - com `budget > 0`: `pick_cloud_points(global_position, OFFSCREEN_CLOUDS, rng)`, e o ponto que sair ganha a nuvem, o som `spore_burst` e os extras em `pending_spawns`, como no chamado normal
    - **sem mudar de estado:** ele continua andando ou apressado; não toca `Scream` nem `rei_scream`
    - a espera recomeça com `OFFSCREEN_SUMMON_INTERVAL`, com ou sem `budget`
    - **ordem:** no mesmo quadro, o chamado normal vem antes; se ele começou, o de fora da tela espera o próximo quadro em `"walk"` ou `"hurry"`
    - `pending_spawns` anda a cada quadro, em qualquer estado, e chama `main.spawn_extra(ponto)` na hora de cada um
    - as nuvens do chamado não queimam e não têm anel
  - **Onde estoura uma nuvem (`cloud_ok`):**
    - dentro da arena, a `ArenaLayout.SPAWN_WALL_MARGIN` do muro
    - fora dos obstáculos (`not ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN)`)
    - a pelo menos `CLOUD_SPACING` das outras nuvens do mesmo chamado
  - **`pick_cloud_points`:** para cada nuvem, até `CLOUD_TRIES` sorteios de direção e de distância entre `CLOUD_DIST_MIN` e `CLOUD_DIST_MAX`. A primeira que passar em `cloud_ok` fica.
  - **Cuspe:**
    - **quando:** em `"walk"` ou `"hurry"`, se `wants_spit(soldier_distance(), on_screen(), espera)`
      - `wants_spit` é verdadeiro quando a distância é pelo menos `SPIT_MIN_DIST`, ele está na tela e a espera acabou
    - **o movimento:** `"spit"`, para, vira para o soldado e toca `Spit` a `SPIT_ANIM_SCALE`
    - **em `SPIT_RELEASE_TIME`:**
      - os alvos são `fan_targets(global_position, target.global_position, 1)` ou, furioso, `RAGE_BALLS`
      - para cada alvo, um `SporeSpit` no `main.world`, com `launch(main, <posição do osso mixamorig_Head>, alvo)`
      - o som `rei_spit`
    - **fim:** no fim da animação, `"walk"`; a espera é sorteada entre `SPIT_CD_MIN` e `SPIT_CD_MAX`
    - **`fan_targets`:**
      - o primeiro alvo é o soldado
      - com 3, os outros dois ficam a `FAN_SIDE` para cada lado, na reta que cruza a linha boss → soldado
      - todos com `y = 0`, presos a `ARENA_KEEP` do muro
  - **Tapa:** pelo `Boss`. `_play_punch()` toca só o trecho de um golpe da `Punch` (`PUNCH_FROM` a `PUNCH_TO`) e devolve `(PUNCH_HIT_TIME, PUNCH_TO − PUNCH_FROM)`.
  - **Fúria:**
    - com `hp <= MAX_HP × RAGE_AT`, uma vez só (`raged`), na primeira vez que ele estiver em `"walk"` ou `"hurry"`
    - `"rage"`: para, toca o trecho `ROAR_RAGE_FROM` a `ROAR_RAGE_TO` do `Roar` e o som `rei_scream_long`; não fica imune
    - `aura.set_rage(true)` e `SporeJets.set_rage(model, true)`
    - no fim do trecho, `"walk"`, já com as velocidades, o intervalo, o limite e o leque da fúria
  - **Granada:** `_on_grenade_hit()`: em `"walk"` ou `"hurry"`, vira `"hurt"` por `HURT_TIME`, com `HitReact`. Nos outros estados, só tira vida. Não corta ao meio (ele não é um `Zombie`).
  - **Morte** (`_on_death()`):
    - `aura.dissolve()`, `SporeJets.set_on(model, false)` e `ZombieEyeBeam.set_on(model, false)`
    - `pending_spawns` esvazia: os extras que ainda não subiram não sobem *(decisão do Opus: "para de chamar")*. Os que já subiram continuam e contam no "RESTAM".
    - as `SporeSpit` que já estavam no ar e as nuvens no chão seguem sozinhas
  - **Soldado morto:** `"idle"` pelo `Boss`. A névoa para de queimar, porque o `burn` não faz nada com ele morto.

- [ ] **Passo 1: Pôr o Rei na tabela.** Em `BossFight.BOSSES`, acrescente `"rei_dos_esporos": preload("res://scripts/boss/rei_dos_esporos.gd")`.
- [ ] **Passo 2: Escrever `test_rei.gd`.** Monta a cena do jogo com `start_phase(6)`, `pending = 0`, sem infectados, e põe um `ReiDosEsporos` já em `"walk"` (o teste pode pular a subida). Em cada caso, as esperas que o caso não testa (tapa, chamado, chamado fora da tela e cuspe) ficam altas, para não atrapalhar a conta.
  - **Regras puras:**
    - **`keeps_hurrying`:**
      - `(false, 12.5, true)` é verdadeiro
      - `(false, 9.0, false)` é verdadeiro (fora da tela)
      - `(true, 11.0, true)` é verdadeiro (ainda não chegou a 10 m)
      - `(true, 9.5, true)` é falso
      - `(false, 11.0, true)` é falso
    - **`summon_budget`:** `(0, 18) == 6`, `(15, 18) == 3`, `(18, 18) == 0`, `(20, 18) == 0` e `(20, 24) == 4`
    - **`wants_spit`:**
      - verdadeiro com `(6.0, true, 0.0)`
      - falso com `(4.9, true, 0.0)`, `(6.0, false, 0.0)` e `(6.0, true, 0.1)`
    - **`fan_targets`:**
      - com 1: só o ponto do soldado, com `y = 0`
      - com 3: o do meio é o soldado; os outros dois ficam a 2,5 m ± 0,01 dele, na reta que cruza a linha boss → soldado (`dot` com essa direção ≈ 0)
      - com o soldado colado no muro, todos ficam dentro da arena, a pelo menos `ARENA_KEEP`
    - **`in_fog`:** verdadeiro a 2,9 m na horizontal e falso a 3,1 m, mesmo com alturas diferentes
  - **Corpo:**
    - `collision_layer == 4`
    - está em `"bosses"` e não em `"zombies"`
    - `make_spec()` tem os textos, a vida e a arma de teste acima, e `volumetric_fog == true`
  - **Apressa:** soldado parado a 14 m. Ele entra em `"hurry"` e anda a 3,5 m/s ± 0,3. Com o soldado trazido a 9 m e na tela, volta a `"walk"` a 1,0 m/s ± 0,15.
  - **Névoa queima:** soldado a 2,9 m dele, mantido a 2,9 m a cada quadro, com a espera do tapa alta. Em 1 s, perde 15 ± 0,5. A 3,1 m, perde 0.
  - **Chamado:** sem extras, espera do chamado zerada, soldado a 8 m.
    - Ele entra em `"summon"`, e as 3 nuvens (`SporeFog` no grupo) aparecem em `SCREAM_BURST_TIME` ± 2 quadros.
    - Em 1 s, existem 6 extras (`BossFight.count_extras`).
    - Cada ponto de nuvem passa em `cloud_ok` e fica a 2,0–3,5 m dele.
    - `campaign.phase_kills` não mudou.
    - Com o soldado longe da névoa dele e em cima de uma nuvem do chamado, a vida não muda.
  - **Limite:** com 17 extras vivos (`main.spawn_extra`), um chamado cria só 1 extra a mais. Com 18, nenhum `"summon"` em 10 s.
  - **Limite com extras subindo** (Review Focus 5): no meio de um chamado, entre o primeiro e o segundo extra de cada nuvem, `extras_planned()` já conta os 6.
  - **Chamado fora da tela** (pedido do Lucas, 17/12): soldado a 30 m, com o Rei fora da tela (`on_screen()` falso), espera do chamado normal alta e `_offscreen_summon_left = 0`.
    - em 5,0 s acontecem 3 chamados (em 0, 2 e 4 s): `extras_planned() == 6` e 3 `SporeFog` de chamado apareceram
    - o estado nunca passa por `"summon"`, e o som `rei_scream` não toca
    - furioso, o mesmo: 2 a cada 2 s
  - **Fora da tela respeita o limite:** com 17 extras vivos, o primeiro chamado de fora da tela cria só 1; com 18, nenhum extra novo em 6 s.
  - **Na tela, a espera de fora não vale:** soldado a 8 m, com o Rei na tela, espera do chamado normal alta e `_offscreen_summon_left = 0`: nenhum extra novo em 4 s.
  - **Chamado no canto** (Review Focus 5): com o Rei a 1 m de um canto da arena, e depois colado em cada obstáculo de `ArenaLayout.OBSTACLES`, 20 chamados seguidos (rng com 20 sementes):
    - todo extra nasce em ponto que passa em `cloud_ok`
    - nunca nascem mais de 6 por chamado
  - **Cuspe:** soldado parado a 7 m, de lado na tela (mesmo `z`), espera do cuspe zerada e espera do chamado alta.
    - Ele entra em `"spit"`, e um `SporeSpit` aparece com o círculo onde o soldado estava.
    - A bola cai 1 s depois, e o soldado perde 20 na queda.
  - **Sem cuspe fora da tela:** com o Rei a 15 m, fora da tela, nenhum `"spit"` em 6 s.
  - **Tapa:** soldado a 1,8 m. Ele dá o tapa; o soldado perde 20 (fora a queimadura da névoa, que o teste desconta) entre 0,3 e 1,0 s depois do começo e é empurrado. Não dá outro antes de 1,5 s.
  - **Fúria:** `hp = MAX_HP × 0.5 − 1` em `"walk"`.
    - Ele entra em `"rage"` uma vez, e `aura` fica com `rage` ligado.
    - Depois: anda a 1,6 m/s ± 0,15, o intervalo do chamado é 5 s, o limite é 24, e um cuspe cria 3 `SporeSpit` que caem juntos.
    - Mais dano não traz outra `"rage"`.
  - **Granada:** `explode_damage(270, Vector3.ZERO)` tira 1080. Em `"walk"`, vira `"hurt"` por 1,0 s ± 2 quadros, com `HitReact` tocando.
  - **Tiro não faz cambalear:** depois de 20 `take_damage` em sequência, `state` continua `"walk"`.
  - **Imune subindo:** em `"rise"`, `explode_damage` e `take_damage` não tiram vida, e a névoa não queima.
  - **Morre uma vez:** com `hp = 100`, duas `explode_damage(270, ...)` no mesmo quadro e mais um `take_damage`:
    - `killed` sai uma vez só
    - `pending_spawns` fica vazio
    - a `aura` some em 3 s ± 0,2
    - nenhum `"summon"` nem `"spit"` novo
  - **Bola no ar quando ele morre:** cuspe lançado e boss morto logo depois. A bola cai e machuca do mesmo jeito.
  - **Não fica preso:** para cada obstáculo de `ArenaLayout.OBSTACLES`, ponha o soldado colado no lado de trás e o Rei a 9 m do outro lado.
    - O soldado fica parado e imortal (vida cheia a cada quadro).
    - O Rei chega a menos de 3 m do soldado em 25 s.
  - **Soldado morto:** com `player.dead = true`, ele vai para `"idle"` em até 1 quadro e para.
  - **Jatos e olhos:**
    - recém-criado, em `"rise"`: os 4 jatos já soltam e o feixe está apagado
    - em `"arrive"`: o feixe está aceso
    - na fúria: os jatos saem `RAGE_SPEED` vezes mais rápidos
    - morto: os jatos param e o feixe apaga
- [ ] **Passo 3: Medir e anotar os números das animações.** No `tools/boss_shots.gd`, acrescente a cena `rei_anim <nome>`: quadros a cada 0,1 s da animação, de lado e com luz própria, salvos em `C:\Zombie\saidas\rei_dos_esporos\anim\`. Meça e ponha nas `const`:
  - **`WALK_ANIM_SPEED` e `RUN_ANIM_SPEED`:** quanto o pé (`mixamorig_LeftFoot`) vai para a frente e para trás num ciclo, × 2, ÷ a duração do ciclo, em metros do jogo. O `andar.res` deve dar perto de 1,0 m/s.
  - **`SCREAM_BURST_TIME`:** o momento em que a boca e os braços do `Scream` mais abrem.
  - **`SPIT_RELEASE_TIME` e `SPIT_ANIM_SCALE`:**
    - o momento do tranco da cabeça no `Spit`: a cabeça (`mixamorig_Head`) mais à frente do corpo
    - escolha uma escala que deixe o cuspe inteiro entre 1,2 e 2,0 s
  - **`PUNCH_FROM`, `PUNCH_TO` e `PUNCH_HIT_TIME`:**
    - o trecho de **um golpe só** da `Punch` (a animação tem vários seguidos), começando e terminando perto da pose parada
    - `PUNCH_HIT_TIME` é quando a garra (`mixamorig_RightHand` ou `LeftHand`, a que bate) passa mais à frente, contado do começo do trecho, entre 0,3 e 0,8 s
  - **`ROAR_RAGE_FROM` e `ROAR_RAGE_TO`:** o trecho de uns 2 s do `Roar` em que a boca e os braços abrem mais.

  No `test_rei_look.gd`, acrescente: `WALK_ANIM_SPEED` e `RUN_ANIM_SPEED` ficam a ±15% da medida.
- [ ] **Passo 4: Rodar e ver falhar.**
- [ ] **Passo 5: Implementar o `ReiDosEsporos`.** Uma função por estado (`_tick_walk`, `_tick_summon`...), cada uma com menos de 40 linhas.
- [ ] **Passo 6: Rodar** `test_rei.gd`, `test_rei_look.gd`, `test_spore_fx.gd`, `test_boss_base.gd` e `test_abominacao.gd`. Esperado: todos `OK`.
- [ ] **Passo 7: Commit.**
```bash
git add scripts/boss/rei_dos_esporos.gd* scripts/boss/boss_fight.gd tools/boss_shots.gd tools/tests/test_rei.gd* tools/tests/test_rei_look.gd
git commit -m "Rei dos Esporos: o boss, com névoa que queima, chamado, cuspe, tapa e fúria"
```

---

### Tarefa 6: A luta no jogo: extras até o fim, "RESTAM N" e o atalho 6b

**Arquivos:**
- Modificar:
  - `scripts/phases.gd`: a linha 6 ganha `"boss": "rei_dos_esporos"`
  - `scripts/boss/boss_fight.gd`
  - `scripts/main.gd`
  - `scripts/hud/hud_screens.gd`: só a chamada do `death_subtitle`, no `_draw_death`
  - `Jogar fase.bat`
- Teste: `tools/tests/test_rei_fight.gd` (`--fixed-fps 60`) e `tools/tests/test_campaign.gd` (acrescentar)

**Interfaces:**
- **Consome:** tudo das Tarefas 1 a 5, mais `Campaign.on_boss_killed` e `main._phase_done` (planos 3 e 6).
- **Produz:**
  - **`BossFight`:**
    - `const FELL_MESSAGE_TIME := 2.0`
    - `const STICKY_MESSAGE_TIME := 3600.0`: a faixa "RESTAM" fica até ser trocada
    - `signal fight_over`: o boss morreu **e** `extras_alive() == 0`
    - `func extras_alive() -> int`: `count_extras(get_tree())`
    - `static func remain_text(n: int) -> String`: `"RESTA 1 INFECTADO"` com 1, senão `"RESTAM %d INFECTADOS"`
    - `func missing_title() -> String`: `spec.title` enquanto o boss não morreu (inclusive antes de ele subir), e `""` depois
    - `func on_extra_killed() -> void`
    - `func is_over() -> bool`
  - **`main`:**
    - `func _on_boss_killed() -> void`: só `kills += 1`
    - `func _on_fight_over() -> void`: o resto do `_on_boss_killed` do plano 6 (se `player.dead`, para; senão `campaign.on_boss_killed()` e `_phase_done()` ou `_win()`)
    - `_on_extra_killed` passa a chamar `boss_fight.on_extra_killed()` no fim, se houver `boss_fight`, inclusive com o soldado morto
- **Como fica:**
  - **Fim da luta:**
    - quando o boss morre: `boss_killed.emit()`; se `extras_alive() == 0`, `fight_over.emit()` na hora (o Abominação é sempre assim)
    - senão:
      - `main.hud.notify(spec.fell_text, FELL_MESSAGE_TIME)`
      - `FELL_MESSAGE_TIME` depois (contado no `_process`, pausa junto): `notify(remain_text(extras_alive()), STICKY_MESSAGE_TIME)`
    - **`on_extra_killed`**, com o boss já morto:
      - se `extras_alive() == 0`: `fight_over.emit()`
      - senão, passados os 2 s do "CAIU": a faixa troca para o `remain_text` novo
    - `fight_over` sai **uma vez só** (`is_over()`), e nunca com `extras_alive() > 0`
    - com o boss vivo, `on_extra_killed` não faz nada
  - **A névoa em volume:**
    - no estouro da terra, com `spec.volumetric_fog`: `main.arena.lighting.set_spore_fog(true)`
    - no `_process`: com o boss morto e nenhum nó no grupo `SporeFog.GROUP`, `set_spore_fog(false)`, uma vez
  - **`free_now()`** (troca de fase ou recomeço) também:
    - tira na hora todos os nós dos grupos `SporeFog.GROUP` e `SporeSpit.GROUP`
    - desliga a névoa em volume
    - se a faixa "RESTAM" ou "CAIU" estiver na tela, limpa com `main.hud.notify("", 0.0)`
    - os extras saem junto com a horda: confira que o `start_phase` apaga os filhos de `zombies_node`; se não apagar, o `free_now` tira os do grupo `EXTRA_GROUP`
  - **O `main`** liga `boss_killed` a `_on_boss_killed` e `fight_over` a `_on_fight_over`.
  - **Morte do soldado** (`HudScreens._draw_death`): no `"boss"`, com `hud.main.boss_fight`:
    - `death_subtitle(camp.phase, fight.extras_alive(), fight.missing_title())`
    - com o boss vivo: `"FASE 6 · FALTAVA O REI DOS ESPOROS"`
    - com o boss morto: a frase de sempre, com o número de extras vivos
  - **`Jogar fase.bat`:** a pergunta vira `Comecar em qual fase (1 a 7, 3b para o Abominacao ou 6b para o Rei dos Esporos)? `.

- [ ] **Passo 1: Em `test_campaign.gd`, acrescente:**
  - `Phases.boss_of(6) == "rei_dos_esporos"` e `boss_of(3)` continua `"abominacao"`
  - `wants_boss_arg(["--fase=6b"])` é verdadeiro, e `parse_phase_arg(["--fase=6b"]) == 6`
  - fase 6, kill 199 → 200: `on_kill()` devolve `"boss"`
- [ ] **Passo 2: Escrever `test_rei_fight.gd`.** Cena do jogo com `start_phase(6)`.
  - **Fechar a fase:** feche a fase 6 como no plano 6 (`phase_kills = 199` e `_on_zombie_killed(z)`).
    - `campaign.state == "boss"`, `boss_fight.spec.id == "rei_dos_esporos"`
    - a fita mostra 200/200 (`HudTape.row_numbers(campaign) == [6, 200, 200]`) e continua assim até a fase fechar
  - **Chegada:** antes do estouro, deixe o soldado com 40 de vida, a reserva e o pente vazios e 1 granada. No estouro:
    - existe um `ReiDosEsporos` em `"rise"`, com a `aura` no ponto da terra
    - a faixa mostra `"O REI DOS ESPOROS CHEGOU"`
    - a munição está cheia, `grenades == 3` e **a vida continua 40**
    - `arena.lighting.spore_fog_on()` e `env.volumetric_fog_density == 0.0`
    - a barra mostra `"REI DOS ESPOROS"`, e `HudBossBar.fill(boss.hp, spec.max_hp)` vai a 0,9 ± 0,001 depois de `take_damage(1200, ...)`
  - **Ninguém normal nasce:** até a fase fechar, nenhum nó de `"zombies"` fora de `"boss_extras"` aparece (espere 15 s, com chamados acontecendo).
  - **Extras não andam a campanha:** matar 5 extras não muda `campaign` nem a fita, e `kills` cresce 5.
  - **Sem extras, fecha na hora:** com 0 extras vivos, `boss.take_damage(99999, ...)`:
    - `kills` cresce 1
    - a fase fecha no mesmo quadro (o estado e o dinheiro ficam como o último kill de uma fase sem boss deixaria, com os $4.000 da fase 6)
    - nenhuma caixa nova
    - a loja não abre enquanto `boss_falling()`
  - **Com extras, quem joga termina:** com 5 extras vivos e o boss morto:
    - a faixa mostra `"O REI DOS ESPOROS CAIU"` e, 2 s ± 2 quadros depois, `"RESTAM 5 INFECTADOS"`
    - a fase **não** fecha, e o dinheiro não muda
    - nenhum extra some sozinho: em 20 s sem atirar (soldado imortal), continuam 5
    - matar 3: `"RESTAM 2 INFECTADOS"`; matar mais 1: `"RESTA 1 INFECTADO"`
    - matar o último: a fase fecha uma vez, com o dinheiro uma vez
  - **"CAIU" primeiro:** com 3 extras e o boss morto, matar 1 extra dentro dos 2 s do "CAIU" não troca a faixa antes da hora; depois dos 2 s ela mostra `"RESTAM 2 INFECTADOS"`.
  - **Tudo no mesmo quadro** (Review Focus 1): com 3 extras em volta do boss com pouca vida, uma `main.explode` mata o boss e os 3:
    - `fight_over` sai uma vez só e a fase fecha uma vez, com o dinheiro uma vez
    - a faixa nunca mostra `"RESTAM 0 INFECTADOS"`
    - a metade rastejando dos extras segura a loja como hoje
  - **Morte com extras** (Review Focus 2):
    - com o boss vivo, `player.take_damage(999)`: o subtítulo é `"FASE 6 · FALTAVA O REI DOS ESPOROS"`
    - recomece; com o boss morto e 12 extras, `player.burn(999)`: o subtítulo é `"FASE 6 · FALTAVAM 12 INFECTADOS"`; com 1, `"FASE 6 · FALTAVA 1 INFECTADO"`
    - depois disso, matar todos os extras não muda `campaign.state` nem `phase`, e a loja não abre
  - **A névoa em volume desliga sozinha:** boss morto com uma bola no ar. A névoa em volume desliga depois que a `aura` e a nuvem da bola somem (em até 7 s), e não antes.
  - **Pausa** (Review Focus 3): com a bola no ar e o chamado no meio, `get_tree().paused = true` por 60 quadros. A bola, os `pending_spawns`, o `flow_time` da `aura` e a espera do "CAIU" não mudam.
  - **Troca de fase** (Review Focus 4): no meio da luta, com 2 bolas no ar, nuvens e 6 extras, `start_phase(2)`:
    - não sobra nenhum `ReiDosEsporos`, `SporeFog`, `SporeSpit`, `GroundBreak`, extra ou nó em `"bosses"`
    - `spore_fog_on() == false` e `boss_fight == null`
    - nos 2 s seguintes, a vida do soldado não muda
    - repita com o boss morto e a faixa "RESTAM" na tela: depois do `start_phase(2)`, a faixa não mostra mais "RESTAM"
  - **Grade de chegada com 3 m:** para o soldado em cada ponto de uma grade de 4 em 4 m dentro da arena (fora dos obstáculos), `pick_arrival_point(..., 3.0, ...)` devolve um ponto que passa em `arrival_ok`, a 4–10 m.
  - **Atalho 6b:**
    - `start_boss_test(6)` deixa `campaign.state == "boss"`, a arma `"bullpup_big"`, a luz da fase 6 e um `BossFight` com o Rei começando
    - a loja não abre
  - **O Abominação continua igual:** rode também o `test_boss_game.gd` do plano 6 (passo 4).
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar** as mudanças no `Phases`, no `BossFight`, no `main`, no `HudScreens` e no `Jogar fase.bat`.
- [ ] **Passo 5: Rodar** `test_rei_fight.gd`, `test_campaign.gd`, `test_boss_game.gd`, `test_boss_extras.gd`, `test_phases_game.gd`, `test_shop_game.gd`, `test_hud_screens.gd`, `test_hud_layout.gd` e `test_arena_lighting.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.**
```bash
git add scripts/phases.gd scripts/boss/boss_fight.gd scripts/main.gd scripts/hud/hud_screens.gd "Jogar fase.bat" tools/tests/test_rei_fight.gd* tools/tests/test_campaign.gd
git commit -m "Rei dos Esporos: a luta no jogo, extras até o fim, RESTAM N e o atalho 6b"
```

---

### Tarefa 7: Fotos para o Lucas (PARADA)

**Arquivos:**
- Modificar: `tools/boss_shots.gd`

- [ ] **Passo 1: Cenas novas no `tools/boss_shots.gd`.** Todas usam a câmera do jogo com o soldado no meio, a luz da fase 6 (`set_hour(6)`, a noite fechada), o HUD ligado e 1600×900.
  - **`rei_terra`:** `start_boss_test(6)`, com o soldado no centro. Salva 6 quadros: `rei_terra_1` a `rei_terra_6`, em 0,3 / 0,7 / 0,95 / 1,4 / 2,6 e 4,5 s depois do começo da terra.
  - **`rei_nevoa`:** o soldado mirando o Rei a uns 4 m, com a lanterna passando pela névoa. Salva `rei_nevoa`.
  - **`rei_perto`** (câmera própria, fora da do jogo): a câmera a uns 2,5 m do Rei, de frente, na altura do peito dele, com ele em `Idle`, os jatos ligados, o feixe aceso e a névoa. Mostra os olhos verdes, os jatos saindo dos brotos e a névoa no chão. Salva `rei_perto`, e de novo com ele furioso: `rei_perto_furioso`.
  - **`rei_bola_perto`** (câmera própria): uma bola no meio do voo, com o jogo pausado, e a câmera a 1,5 m dela, de lado. Salva `rei_bola_perto`.
  - **`rei_luta`:** salva:
    - `rei_chamado`: no estouro das nuvens, com os extras começando a subir
    - `rei_cuspe_aviso`, `rei_cuspe_voo`, `rei_cuspe_respingo` e `rei_cuspe_nuvem`: o círculo logo depois do tranco, a bola no meio do arco, 0,15 s depois da queda (o respingo no ar e a poça se espalhando) e a nuvem que queima em cima da poça
    - `rei_furioso`: no meio do grito da fúria, com a névoa mais grossa
    - `rei_caido`: 2 s depois de morrer
    - `rei_restam`: com a faixa "RESTAM N INFECTADOS"
  - **`rei_peso`:** fúria ligada, 24 extras, 3 bolas e as nuvens, por 5 s. Imprime a média de quadros por segundo.
  - **`chao_nevoa`:** a cena `chao` do plano 6, mas com `set_spore_fog(true)` e nenhuma névoa do Rei. Use o `comparar` com a `chao` de antes: a névoa ligada sem nenhuma nuvem não pode mudar a arena.
- [ ] **Passo 2: Tirar as fotos** em `C:\Zombie\saidas\rei_dos_esporos\fotos\`.
- [ ] **Passo 3: Conferir você mesmo antes de mostrar:**
  - **a chegada:** a terra se abre dentro da tela, e ele sai inteiro, até o alto da cabeça
  - **a névoa:**
    - das pernas até o peito dele (uns 2 m), grossa como a foto 3 do Lucas, verde-escura, com fiapos e pontinhos brilhando
    - o facho da lanterna aparece dentro dela
    - a borda dela bate com os 3 m que queimam
  - **os jatos e os olhos:**
    - os 4 jatos saem dos brotos dos ombros, para cima e para fora, como na foto 3, e aparecem com a câmera do jogo
    - na `rei_perto`, os dois olhos brilham verde, sem virar uma mancha grande; se estiverem fracos, suba `ReiLook.EYE_GLOW` (4 → 6 → 8)
  - **a bola e a poça** (compare com as fotos 1 e 2 do Lucas, em `C:\Zombie\saidas\rei_dos_esporos\referencias\`):
    - a bola parece ácido verde molhado, com o miolo aceso e um rastro de gotas
    - o respingo sai para os lados, e a poça tem os fios de fungo brilhando
  - **o cuspe:**
    - o anel verde aparece no escuro
    - o preenchimento fecha da borda para o centro
    - a nuvem que queima fica dentro do anel
  - **o resto:**
    - a faixa "RESTAM" não cobre a barra nem a fita
    - `comparar` entre `chao` e `chao_nevoa` dá no máximo 2 (em 255)
    - anote a média do `rei_peso` para contar ao Lucas

  Se algo falhar no visual, ajuste só as `const` e os shaders do `SporeFog`, do `SporeJets` e do `SporeSpit`, e o `ReiLook.EYE_GLOW`, e tire de novo.
- [ ] **Passo 4: PARADA.** Mostre as fotos ao Lucas, com a média de quadros por segundo do `rei_peso`, e espere o "ok". O que ele pedir de ajuste visual entra aqui, com os testes da Tarefa 4 rodando de novo.
- [ ] **Passo 5: Commit.**
```bash
git add tools/boss_shots.gd
git commit -m "Rei dos Esporos: fotos da chegada, da névoa, dos jatos, dos olhos, do chamado, do cuspe e da fúria"
```

---

### Tarefa 8: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.**
  - Na "Estrutura", ponha:
    - em `scripts/boss/`: a base de boss, o cartão de dados, o Rei dos Esporos e a bola de esporos
    - em `scripts/fx/`: a névoa de esporos
  - Em "Como jogar", diga que o `Jogar fase.bat` aceita "6b" para começar já no Rei dos Esporos, com o bullpup grande.
- [ ] **Passo 2: Rodar tudo.**
  - todos os testes de `tools/tests/`, com `--fixed-fps 60` nos que pedem
  - `tools/hud_shots.gd`
  - `tools/playtest.gd`

  Esperado: todos `OK`, e prints sem erro.
- [ ] **Passo 3: Commit.**
```bash
git add LEIA-ME.md
git commit -m "Rei dos Esporos: LEIA-ME"
```
- [ ] **Passo 4: Lembrar o Lucas da revisão (obrigatório, pedido dele).** Ainda **não** peça para ele jogar. Diga a ele exatamente isto:

> Terminei a parte 7 (o Rei dos Esporos, o boss da fase 6), no ramo `rei-dos-esporos`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo rei-dos-esporos procurando bugs, seguindo o plano planos/2026-12-17-rei-dos-esporos-plano.md". Depois da revisão, você joga e aprova.

Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.

**Testes do Lucas:**
- **Pelo atalho:** `Jogar fase.bat` → `6b`.
  - **Chegada:**
    - a terra se abre e ele sai do buraco com a névoa, dentro da tela
    - a faixa diz "O REI DOS ESPOROS CHEGOU" e a barra aparece
    - a munição enche e a vida não
  - **Névoa:** chegar perto e sentir a queimadura; ver a lanterna cortando a névoa
  - **Chamado:** ver as nuvens estourarem e os infectados subirem
  - **Cuspe:** desviar do círculo verde; ficar dentro de um para ver o dano e a nuvem que queima
  - **Fúria:** com metade da vida, ver a névoa engrossar e o leque de 3 bolas
  - **Fugir:** ficar longe e ver ele apressar o passo
  - **Perder ele de vista:** correr até ele sumir da tela, esperar uns 10 s e voltar: deve ter uma multidão em volta dele (2 infectados a cada 2 s, até 18)
  - **Matar:**
    - ver a faixa "O REI DOS ESPOROS CAIU" e depois "RESTAM N INFECTADOS" descendo
    - terminar o serviço
    - a loja só abre no último
  - **Morrer:** com ele vivo ("FALTAVA O REI DOS ESPOROS") e com ele morto e extras vivos ("FALTAVAM N INFECTADOS")
- **Pela campanha:** uma vez inteira até a fase 6, para sentir a chegada depois dos 200.

**Perguntas:**
- A luta ficou difícil demais ou fácil demais? (vida 12.000; névoa 15 por segundo; cuspe 20; chamado a cada 8 s; fora da tela, 2 a cada 2 s)
- O círculo verde dá tempo de desviar? (1 s)
- Ficou leve, mesmo com a fúria e muitos infectados?
- A névoa está bonita e dá para ver o Rei no escuro?
- Os sons combinam? (grito longo, grito do chamado, cuspe, bola caindo, nuvem estourando, dor e morte)

**Ajustes:**
- **números da luta:** só nas `const` do `ReiDosEsporos` (vida, velocidades, esperas, limites e a névoa) e do `SporeSpit` (dano, raio e tempos)
- **visual da névoa e do anel:** só nas `const` e nos shaders do `SporeFog` e do `SporeSpit`
- **volume dos sons:** nas chamadas do `sfx`
- **depois de cada ajuste:** rode `test_rei.gd`, `test_spore_fx.gd` e `test_rei_fight.gd`
- **commit:** `"Rei dos Esporos: ajuste depois de jogar"`

**Quando ele aprovar:** o próximo é o plano 8, os túneis nos muros: `planos/2026-12-17-tuneis-plano.md`. Ele usa o modelo da boca e o gemido que o Lucas aprovou em 17/12. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-tuneis-plano.md". A ordem completa está em "Ordem dos planos", no desenho.
