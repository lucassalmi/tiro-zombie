# Zumbi realista — Plano de implementação (plano 5 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** a horda passa a ter 4 zumbis realistas do Sketchfab (magro, homem, mulher e roupa de proteção), com as 7 animações de hoje. O magro, que é sempre o corredor, ganha olhos vermelhos com um feixe pequeno que aparece de cima.

**Arquitetura:**
- **Ossos:** os 4 modelos e as 7 animações são importados pelo Godot com o mesmo mapa de ossos (`BoneMap` com `SkeletonProfileHumanoid`). Todos ficam com o esqueleto `GeneralSkeleton` e com os mesmos nomes de osso, e uma biblioteca de animações serve aos 4.
- **Visual:** o `ZombieLook` vira uma tabela de modelos (`MODELS`). Cada linha diz quais materiais do arquivo são quais partes (pele, cabelo...). O `Zombie` só pede um modelo pelo nome.
- **Feixe:** o `ZombieEyeBeam` (arquivo novo) prende dois cones de luz falsa no osso da cabeça do magro, e o `Zombie` liga e desliga o feixe.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Prints e o teste de estresse precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção **"Zumbi realista (plano 5)"**. Leia a seção inteira antes de começar.
- Prévia do feixe feita pelo Opus: `C:\Zombie\saidas\zumbi\magro_feixe_8cm.png`. O Lucas escolheu o feixe fraco, de 8 cm (17/12), porque o de 45 cm parecia um facho de luz. Depois pediu ainda menor: **2 cm só** (17/12). A prévia continua servindo para a cor e o lugar dos olhos.
- Olhos do magro: `C:\Zombie\saidas\zumbi\magro_olhos_vermelhos.png` e `C:\Zombie\saidas\zumbi\olhos-magro\LEIA-ME.txt`.

## Estado atual e como continuar
- **Este plano só começa depois do plano 4 (posto e o dia passando)** estar pronto, revisado pelo Opus e aprovado pelo Lucas. As fotos precisam das horas do dia.
- Crie o ramo `zumbi-realista` a partir do ramo `posto-dia`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- Faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Dos planos anteriores, este plano usa:**
  - do plano 1: `main.start_phase(n)`, `Phases.get_phase(n)` e `Phases.TABLE` (a fase 1 não tem corredor)
  - do plano 4: `main.arena.lighting.set_hour(n)`
  - do jogo de hoje: `Zombie`, `ZombieLook`, `tools/model_inspect.gd`, `tools/stress_test.gd`, `tools/zombie_shots.gd` e `tools/playtest.gd`
- **Arquivos de fora do projeto:**
  - `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\zumbi_{magro,homem,mulher,hazmat}.fbx`: os 4 zumbis que o Lucas passou no Mixamo em 17/12 (pré-requisito). O Opus conferiu no Blender:
    - esqueleto de 65 ossos com o prefixo `mixamorig`
    - os nomes dos materiais iguais aos da tabela `MODELS`
    - o corpo se dobra direito numa pose de teste
    - **mas o esqueleto do magro está com os braços 44° abaixo do T** (o da roupa de proteção, 11°), enquanto o das animações está em T. Por isso o `fix_silhouette` fica ligado (Tarefa 1).
  - `C:\Zombie\saidas\zumbi\texturas-prontas\<nome>\`: as texturas prontas do Opus, em 1024×1024
  - `C:\Zombie\saidas\zumbi\para-mixamo\LEIA-ME.txt`: autor, nome no Sketchfab e link de cada zumbi
- **Paradas para o Lucas** (pare, mostre e espere o "ok"):
  - na Tarefa 0, se faltar algum arquivo do Mixamo
  - na Tarefa 4, para aprovar as fotos (só olhar, sem jogar)
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Cada coisa numa tabela só:**
    - os modelos, as partes e os cortes de transparência: só em `ZombieLook.MODELS`
    - onde ficam os olhos e o tamanho e a força do feixe: só no `ZombieEyeBeam`
    - nenhum outro arquivo pergunta `if look == "magro"`: lê a tabela (`MODELS[look].has("eyes")`)
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo.
  - **Nada de código morto:**
    - nada de `print` esquecido nem de função que ninguém chama
    - nada de pele, roupa ou `mixamorig_` sobrando no código do zumbi
    - a pasta `assets/models/zombie2/` sai inteira
- **Fora deste plano:** os bosses (planos 6 e 7), o cachorro, e mudar velocidade, vida, dano, sorteio de corredor ou sons. A cápsula, o `ATTACK_RANGE`, o `ATTACK_DAMAGE` e a ordem dos sorteios de `setup_phase` ficam como estão.
- **O soldado não muda:** o `soldier_rig.gd` continua com os nomes `mixamorig_`, e os arquivos dele não ganham mapa de ossos.
- **Nenhuma luz de verdade (`Light3D`) por zumbi:** o feixe é só uma malha que brilha.
- **Conta como falha, mesmo se "funcionar"** (do desenho):
  - zumbi flutuando ou afundando
  - pé escorregando
  - animação torta
  - zumbi andando de costas
  - cabelo aparecendo como placa lisa
  - jogo abaixo de 90% da velocidade de hoje no teste de estresse
  - nem os olhos nem o feixe do magro aparecendo nas fotos com a câmera do jogo
- **Jeito B só com o Opus:** se um zumbi ficar torto e os testes ou as fotos da Tarefa 2 mostrarem isso, pare. Diga ao Lucas que esse zumbi precisa das animações próprias, e que o Opus decide como. Não baixe nem invente animação.
- **Licenças** (cada linha vai no `assets/CREDITS.txt`; o link está no `LEIA-ME.txt` de `para-mixamo`):

  | Pasta | Nome no Sketchfab | Autor | Licença |
  |---|---|---|---|
  | `magro` | Zombie_Smoke_Mummy_Character_12_MB | Mehdi Shahsavan | CC BY 4.0 |
  | `homem` | Zombie (Male 1) | LokitoBlu (martinezequielgorno) | CC BY 4.0 |
  | `mulher` | Zombie (Female 1) | LokitoBlu (martinezequielgorno) | CC BY 4.0 |
  | `hazmat` | Zombie Hazmat | LxNazarov | CC BY 4.0 |

  - Cada linha diz o que foi mudado: "esqueleto original retirado, esqueleto do Mixamo, texturas reduzidas para 1024x1024". A do magro também tem "olhos pintados de vermelho brilhante".
- **Texturas:** todas as de `assets/models/zombies/` são importadas com `compress/mode=2` (VRAM), `mipmaps/generate=true` e `detect_3d/compress_to=0`. As `*_normal.png` também levam `compress/normal_map=1`. Sem mipmaps, a pele fica chuviscando vista de longe pela câmera do jogo (decisão do Opus).

## Review Focus
1. **Pé fora do chão e corpo torto depois do encaixe das animações:**
   - o encaixe muda a altura do quadril de cada corpo
   - um corpo pode ficar flutuando, afundado ou com braço virado
   - coberto pela Tarefa 2 (`test_zombie_look.gd`, nos 4 modelos):
     - o dedo do pé toca o chão
     - a cabeça fica acima do quadril
     - as mãos ficam perto do corpo
     - braço e perna fazem o mesmo movimento nos 4 (o magro descansa com os braços em A, e as animações em T)
2. **Zumbi andando de costas:** um modelo pode voltar do Mixamo virado. Coberto pela Tarefa 2 (braço esquerdo do lado esquerdo com o giro de 180° do `zombie.gd`).
3. **Parte cinza ou cabelo como placa:**
   - o Mixamo pode devolver um material com nome que a tabela não conhece
   - coberto pela Tarefa 2:
     - toda superfície tem material da tabela
     - cabelo e roupa de proteção com corte de transparência, desenhados dos dois lados, com textura que tem transparência
4. **Feixe saindo do chão ou aceso no morto:** coberto pela Tarefa 3 (`test_zombie_eye_beam.gd`):
   - apagado enquanto sobe do chão
   - aceso correndo e rastejando
   - apagado quando morre e quando a metade afunda
5. **Pé escorregando no corpo de pernas mais compridas:** coberto por:
   - a Tarefa 2: `stride` entre 0,8 e 1,45, usado no `speed_scale`
   - as fotos andando da Tarefa 4

---

### Tarefa 0: Ramo, arquivos do Mixamo e a medida de antes
- [ ] **Passo 1: Conferir os 4 arquivos** em `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\`: `zumbi_magro.fbx`, `zumbi_homem.fbx`, `zumbi_mulher.fbx` e `zumbi_hazmat.fbx`. Se faltar algum, pare e diga ao Lucas:
  > Para começar o plano 5 eu preciso dos 4 zumbis passados no Mixamo. Falta: <nomes>. O passo a passo está em `C:\Zombie\saidas\zumbi\para-mixamo\LEIA-ME.txt`. Salve em `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\` com o mesmo nome.
- [ ] **Passo 2:** `git checkout posto-dia` (ou `main`, se o Lucas já juntou) e `git checkout -b zumbi-realista`.
- [ ] **Passo 3: Medida de antes.** Com o jogo ainda sem mudança, rode o teste de estresse **2 vezes**, com janela:
  - `"<godot>" --path . -s res://tools/stress_test.gd -- C:/Zombie/saidas/zumbi/estresse_antes_1.txt`
  - repita com `estresse_antes_2.txt`
  - anote a média dos dois `fps_media`; a Tarefa 5 compara com ela
- [ ] **Passo 4:** `git add planos/2026-12-17-zumbi-realista-plano.md planos/2026-12-16-campanha-fases-design.md` e `git commit -m "Zumbi realista: plano 5 e desenho"`.

---

### Tarefa 1: Os 4 modelos e as animações entram com o mapa de ossos

**Arquivos:**
- Criar:
  - `assets/models/zombies/<nome>/<nome>.fbx`, para `magro`, `homem`, `mulher` e `hazmat`, copiados de `zumbi_<nome>.fbx`, cada um com os `.png` de `texturas-prontas\<nome>\`
  - `assets/models/zombies/anims/`: **cópia** dos 7 `.fbx` de `assets/models/zombie2/anims/`. O `zombie2` só sai na Tarefa 2, porque até lá o jogo ainda usa ele.
  - `tools/zombie_bone_map.gd`, a ferramenta que grava o mapa de ossos
  - `assets/models/zombies/mixamo_bone_map.tres`, gravado pela ferramenta
- Modificar:
  - `tools/model_inspect.gd`: troque `ends_with("mixamorig_Hips")` por `ends_with("Hips")`, para servir antes e depois do mapa
  - `assets/CREDITS.txt`: as 4 linhas novas e a linha das animações em `assets/models/zombies/anims/` (copie a de hoje). As linhas do CGTrader saem na Tarefa 2.
- Teste: `tools/tests/test_zombie_models.gd` (novo)

**Interfaces:**
- **Produz `tools/zombie_bone_map.gd`** (`extends SceneTree`, sem janela):
  - uso no topo: `godot --headless --path . -s res://tools/zombie_bone_map.gd -- <prefixo> <saida.tres>`
  - padrão: `mixamorig_` e `res://assets/models/zombies/mixamo_bone_map.tres`
  - monta um `BoneMap` com `profile = SkeletonProfileHumanoid.new()` e grava com `ResourceSaver.save`
  - **para cada osso do perfil, `set_skeleton_bone_name(<osso do perfil>, <prefixo> + <osso do Mixamo>)`**, pela tabela `const PROFILE_TO_MIXAMO` da ferramenta. Em cada linha, `Left` vale também para `Right`:

    | Perfil | Mixamo |
    |---|---|
    | `Hips`, `Spine`, `Neck`, `Head` | os mesmos nomes |
    | `Chest`, `UpperChest` | `Spine1`, `Spine2` |
    | `LeftShoulder`, `LeftUpperArm`, `LeftLowerArm`, `LeftHand` | `LeftShoulder`, `LeftArm`, `LeftForeArm`, `LeftHand` |
    | `LeftThumbMetacarpal`, `LeftThumbProximal`, `LeftThumbDistal` | `LeftHandThumb1`, `2`, `3` |
    | `Left{Index,Middle,Ring}{Proximal,Intermediate,Distal}` | `LeftHand{Index,Middle,Ring}1`, `2`, `3` |
    | `LeftLittle{Proximal,Intermediate,Distal}` | `LeftHandPinky1`, `2`, `3` |
    | `LeftUpperLeg`, `LeftLowerLeg`, `LeftFoot`, `LeftToes` | `LeftUpLeg`, `LeftLeg`, `LeftFoot`, `LeftToeBase` |
    | `Root`, `LeftEye`, `RightEye`, `Jaw` | sem osso (o esqueleto de 65 ossos do Mixamo não tem) |

- **Produz os arquivos importados:**
  - modelo: `res://assets/models/zombies/<nome>/<nome>.fbx`, com um `Skeleton3D` chamado `GeneralSkeleton` e os ossos com os nomes do perfil (`Hips`, `Head`, `LeftUpperLeg`, `LeftToes`, `LeftHand`, `LeftUpperArm`...)
  - animação: `res://assets/models/zombies/anims/<walk|run|idle|punch|hit|death|crawl>.fbx`, com a animação `mixamo_com` e todas as trilhas em `%GeneralSkeleton:<osso>`
  - texturas: `res://assets/models/zombies/<nome>/<parte>_{cor,normal,aspereza}.png`, mais `pele_brilho.png` no magro. Algumas partes não têm `normal` nem `aspereza` (o cabelo do magro só tem `cor`).

- [ ] **Passo 1: Copiar e olhar os arquivos.**
  - Copie os arquivos e rode `"<godot console>" --headless --path . --import`.
  - Para cada modelo, rode `"<godot console>" --headless --path . -s res://tools/model_inspect.gd -- res://assets/models/zombies/<nome>/<nome>.fbx res://assets/models/zombies/anims walk,run,idle,punch,hit,death,crawl C:/Zombie/saidas/zumbi/inspecao_<nome>.txt`.
  - **Anote, de cada relatório:**
    - o caminho do esqueleto (`ESQUELETO:`) do modelo e das animações (`ANIM ... skeleton=`)
    - o prefixo dos ossos (`PRIMEIROS OSSOS:`): o esperado é `mixamorig_`
    - os nomes dos materiais (`MALHA ... mats=`), para conferir com a tabela `MODELS` da Tarefa 2
- [ ] **Passo 2: Escrever `tools/tests/test_zombie_models.gd`.** Verificações:
  - **nos 4 modelos** (`const NAMES := ["magro", "homem", "mulher", "hazmat"]` no teste):
    - a cena carrega e tem exatamente um `Skeleton3D`, chamado `GeneralSkeleton`
    - `find_bone` acha `Hips`, `Head`, `LeftUpperLeg`, `LeftToes`, `LeftHand` e `LeftUpperArm`
    - nenhum osso começa com `mixamorig`
  - **nas 7 animações:**
    - existe `mixamo_com`
    - toda trilha começa com `%GeneralSkeleton:`
    - existe a trilha `%GeneralSkeleton:Hips`
  - **texturas:**
    - toda textura de `assets/models/zombies/` tem no máximo 1024 de largura e de altura
    - o `.import` de cada uma (lido com `ConfigFile`) tem `params/compress/mode == 2` e `params/mipmaps/generate == true`
    - as `*_normal.png` têm `params/compress/normal_map == 1`
  - **créditos:** o `CREDITS.txt` contém:
    - `assets/models/zombies/<nome>/` para cada nome, e `assets/models/zombies/anims/`
    - os autores `Mehdi Shahsavan`, `LokitoBlu` e `LxNazarov`
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: `FALHOU` no `GeneralSkeleton`, porque o mapa ainda não foi aplicado.
- [ ] **Passo 4: Implementar.**
  - **O mapa:** escreva a ferramenta e rode-a para gravar o `mixamo_bone_map.tres`. Se algum modelo tiver outro prefixo (por exemplo `mixamorig1_`), rode de novo com esse prefixo, salvando em `mixamo_bone_map_<prefixo sem o _>.tres`, e use esse mapa só no `.import` daquele modelo.
  - **Os 11 `.import`** (4 modelos e 7 animações): troque a linha `_subresources={}` por esta, com o caminho do esqueleto anotado no Passo 1:
    ```
    _subresources={
    "nodes": {
    "PATH:<caminho do esqueleto>": {
    "retarget/bone_map": Resource("res://assets/models/zombies/mixamo_bone_map.tres"),
    "retarget/rest_fixer/fix_silhouette/enable": true,
    "retarget/rest_fixer/fix_silhouette/threshold": 5.0
    }
    }
    }
    ```
    - As outras opções do encaixe ficam no padrão do Godot: renomear os ossos, esqueleto único `GeneralSkeleton`, e o "rest fixer" com `apply_node_transforms`, `normalize_position_tracks`, `reset_all_bone_poses_after_import` e `overwrite_axis` ligados.
    - **Por que o `fix_silhouette` (decisão do Opus):** o encaixe zera o "jeito" de cada osso a partir da pose de descanso. O magro descansa com os braços 44° abaixo do T, e as animações descansam em T. Sem essa opção, os braços dele ficariam 44° mais baixos em todas as animações. Ela põe todos em T antes do encaixe. O limite de 5° (o padrão é 15°) pega também os 11° da roupa de proteção. Vai nos 11 arquivos, para os dois lados ficarem iguais.
    - Se o Godot ignorar o mapa e o teste continuar vendo `mixamorig_`, o caminho depois de `PATH:` está errado. Ele tem que ser o do `Skeleton3D` a partir da raiz, exatamente como o `model_inspect` imprime.
  - **Texturas:** ponha as opções da regra "Texturas" em cada `.png.import` de `assets/models/zombies/`.
  - **Créditos:** as linhas novas do `CREDITS.txt`.
  - Rode `--import` de novo.
- [ ] **Passo 5: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 6: Commit.** `git add assets/models/zombies tools/zombie_bone_map.gd tools/model_inspect.gd tools/tests/test_zombie_models.gd assets/CREDITS.txt` (com os `.import` e os `.uid`) e `git commit -m "Zumbi realista: 4 modelos e animações com o mapa de ossos"`

---

### Tarefa 2: O jogo usa os 4 zumbis (e o do CGTrader sai)

**Arquivos:**
- Modificar:
  - `scripts/zombie_look.gd` (reescrito)
  - `scripts/zombie.gd`
  - `tools/zombie_shots.gd`: só a primeira parte, onde a grade de peles × roupas vira os 4 modelos lado a lado (a Tarefa 4 completa a ferramenta)
  - `assets/CREDITS.txt`: saem as duas linhas de `assets/models/zombie2/` e o título "ZUMBI (NÃO é CC0...)" passa a falar dos 4 zumbis do Sketchfab (CC BY 4.0) e das animações do Mixamo
- Apagar:
  - `assets/models/zombie2/` inteira, com os `.import`
  - `tools/zombie_inspect.gd` e o `.uid` dele, que só servia ao zumbi do CGTrader. O `model_inspect.gd` fica, porque serve a qualquer modelo (decisão do Opus).
- Testes:
  - `tools/tests/test_zombie_look.gd` (reescrito)
  - acertar `test_zombie_new.gd`, `test_zombie_phase.gd` e `test_zombie_models.gd`
  - rodar `test_zombie_crawler.gd`, que não deve precisar de mudança

**Interfaces:**
- Consome: os arquivos da Tarefa 1.
- **Produz `class_name ZombieLook extends RefCounted`:**
  - `const MODEL_DIR := "res://assets/models/zombies/"` e `const ANIM_DIR := MODEL_DIR + "anims/"`
  - **`const MODELS`: nome → linha.** Os nomes dos materiais são os conferidos no Blender. Se o Passo 1 da Tarefa 1 mostrou outros, use os de lá.
    ```
    "magro":  {"parts": {"object_0": "pele", "object_1": "cabelo"}, "cut": {"cabelo": 0.17}, "eyes": "pele"},
    "homem":  {"parts": {"Body": "pele", "Top": "camisa", "Bottom": "calca", "Hair": "cabelo"}, "cut": {"cabelo": 0.5}},
    "mulher": {"parts": {"Body": "pele", "Top": "camisa", "Bottom": "calca", "Hair": "cabelo"}, "cut": {"cabelo": 0.5}},
    "hazmat": {"parts": {"HazMatSuit": "roupa", "ZombieHead": "cabeca"}, "cut": {"roupa": 0.18}},
    ```
  - `const RUNNER_MODEL := "magro"` e `const WALKER_MODELS := ["homem", "mulher", "hazmat"]`
  - ficam como estão: `TARGET_HEIGHT := 1.85`, `LIB`, `ANIMS`, `LOOPED`, `MIXAMO_ANIM`, `HIDDEN_LEG_SCALE` e `RENDER_LAYER := 2`
  - `const SKELETON_PATH := "%GeneralSkeleton"`, `const HIPS := "Hips"`, `const HEAD := "Head"` e `const LEG_BONES := ["LeftUpperLeg", "RightUpperLeg"]`
  - `const FLAT_ROUGHNESS := 0.6`, para a parte sem `_aspereza.png` (o cabelo do magro)
  - `const EYE_GLOW := 4.0`, a força do brilho dos olhos (acertada na Tarefa 4)
  - `const REF_HIPS_RATIO := 0.453`: a altura do quadril dividida pela altura do corpo no zumbi do CGTrader, medida pelo Opus no Blender. O `RUN_ANIM_SPEED` e o `WALK_ANIM_SPEED` do `zombie.gd` foram acertados com ele.
  - `static func pick_model(runner: bool, rng: RandomNumberGenerator) -> String`: o corredor recebe `RUNNER_MODEL`; quem anda sorteia um de `WALKER_MODELS` com `rng`, por igual
  - `static func anim_name(n: String) -> String`: fica como está
  - `static func build(model_name: String) -> Node3D`: o modelo pronto para entrar no zumbi:
    - escala para `TARGET_HEIGHT`, guardada por modelo
    - cada superfície de cada malha recebe o material da sua parte. A parte é achada pelo `resource_name` do material da superfície em `MODELS[model_name]["parts"]`; se o nome não estiver na tabela, `push_error`.
    - todas as malhas na camada `RENDER_LAYER`
    - a biblioteca `LIB` no `AnimationPlayer` do modelo; se o arquivo não tiver um, cria um `AnimationPlayer` filho da raiz
  - `static func stride(model_name: String) -> float`, guardado por modelo: (altura do osso `HIPS` em descanso, no espaço da raiz e já na escala) ÷ (`REF_HIPS_RATIO` × `TARGET_HEIGHT`). Calcule no espaço da raiz como o `_model_height` já faz para as malhas.
  - **Material de cada parte:** um `StandardMaterial3D` por `"<modelo>/<parte>"`, criado uma vez e dividido por todos:
    - `albedo_texture` = `<parte>_cor.png`
    - `normal_enabled` e `normal_texture` = `<parte>_normal.png`, se o arquivo existir
    - `roughness_texture` = `<parte>_aspereza.png` com `roughness = 1.0`, se existir; se não, `roughness = FLAT_ROUGHNESS`
    - `metallic = 0.0`
    - parte que está em `"cut"`: `transparency = TRANSPARENCY_ALPHA_SCISSOR`, `alpha_scissor_threshold` = o valor da tabela e `cull_mode = CULL_DISABLED`
    - parte que está em `"eyes"`: `emission_enabled`, `emission_texture` = `pele_brilho.png` e `emission_energy_multiplier = EYE_GLOW`
- **Produz em `Zombie`:**
  - `var look := ""`: o nome do modelo (o magro é o corredor). Entra no lugar de `skin` e `cloth`.
  - `_pick_look()`: `look = ZombieLook.pick_model(runner, rng)`, com o sorteador próprio de hoje
  - `_ready`: `model = ZombieLook.build(look)` e `_stride = ZombieLook.stride(look)`
  - `speed_scale` da corrida = `speed / (RUN_ANIM_SPEED * _stride)`, e o mesmo para andar com `WALK_ANIM_SPEED`
  - o `rotation_degrees.y = 180.0` do modelo fica

- [ ] **Passo 1: Reescrever `tools/tests/test_zombie_look.gd`.** Verificações:
  - **sorteio:**
    - 200 vezes `pick_model(true, rng)` dá sempre `"magro"`
    - 600 vezes `pick_model(false, rng)` dá só nomes de `WALKER_MODELS`, cada um entre 150 e 250 vezes
    - `MODELS.size() == 4`, e `RUNNER_MODEL` e os 3 de `WALKER_MODELS` estão em `MODELS`
  - **em cada modelo de `MODELS`**, montado com `build` e posto na raiz, sem girar e sem tocar animação:
    - **altura:** a caixa global das malhas tem `size.y` entre 1,83 e 1,87 e `position.y` entre −0,03 e 0,03
    - **materiais:**
      - toda superfície de toda malha tem um `StandardMaterial3D` de override (zero sem material)
      - toda malha está com `layers == RENDER_LAYER`
      - todo material tem `metallic == 0.0`
    - **corte:**
      - partes de `"cut"`: `TRANSPARENCY_ALPHA_SCISSOR`, `alpha_scissor_threshold` igual ao da tabela, `CULL_DISABLED`, e o `.png` de origem tem transparência (`Image.load_from_file(<caminho da cor>).detect_alpha() != Image.ALPHA_NONE`)
      - as outras partes: `TRANSPARENCY_DISABLED`
    - **brilho:**
      - só a parte `"eyes"` do magro tem `emission_enabled`, com `emission_texture != null` e `emission_energy_multiplier == EYE_GLOW`
      - os outros 3 não têm nenhum material com emissão
    - **passada:** `stride(nome)` entre 0,8 e 1,45
  - **materiais divididos:**
    - dois `build("homem")` usam o mesmo material na mesma superfície
    - a `pele` do `homem` e a da `mulher` são materiais diferentes
  - **animações**, nos 4 modelos:
    - a biblioteca `LIB` tem as 8 (`ANIMS` mais `CrawlHalf`) e as de `LOOPED` estão em `LOOP_LINEAR`
    - `Walk` mexe o osso `LeftUpperLeg` (ângulo > 0,02 depois de 0,3 s)
    - `CrawlHalf` deixa a escala global do `LeftUpperLeg` abaixo de 0,05
    - `Crawl` não anda sozinho: a posição z do `Hips` muda menos de 0,01 entre 0,1 s e 2,1 s
  - **pé no chão**, nos 4 modelos, em 8 tempos iguais ao longo da animação (`seek(t, true)`), medindo a altura global do dedo mais baixo (`LeftToes` ou `RightToes`):
    - `Idle` e `Walk`: entre −0,06 e 0,15 em todos os tempos
    - `Run`: entre −0,06 e 0,12 em algum tempo, e abaixo de 0,5 em todos
  - **nada torto**, nos 4 modelos, em `Idle`, `Walk`, `Run` e `Punch`, em 6 tempos:
    - a altura do `Head` passa a do `Hips` em mais de 0,35
    - `LeftHand` e `RightHand` ficam a menos de 1,2 do `Hips`
    - `LeftToes` e `RightToes` ficam abaixo do `Hips`
  - **o mesmo movimento nos 4:** em `Walk` e `Punch`, em 4 tempos iguais, a direção do braço (`LeftUpperArm` → `LeftHand`) e a da perna (`LeftUpperLeg` → `LeftFoot`), no espaço da raiz do modelo, não diferem mais de 20° entre um modelo e outro. Esse teste pega braço mais baixo ou mais alto num só modelo, que é o que acontece se o `fix_silhouette` não pegar.
  - **frente**, nos 4 modelos: o modelo fica dentro de um `Node3D` sem giro, com `rotation_degrees.y = 180.0` como no `zombie.gd`. Em `Idle`, depois de 0,5 s, `LeftUpperArm` tem x global < 0 < x do `RightUpperArm`, porque o corpo olha para −Z e o braço esquerdo fica no −X.
- [ ] **Passo 2: Acertar os outros testes.**
  - `test_zombie_new.gd` (a):
    - corredor ⇒ `t.look == ZombieLook.RUNNER_MODEL`
    - quem anda ⇒ `t.look in ZombieLook.WALKER_MODELS`
    - a verificação de roupa sai
  - `test_zombie_phase.gd`: a linha do visual vira `z.look != "" and (z.look == ZombieLook.RUNNER_MODEL) == z.runner`.
  - `test_zombie_models.gd`, verificações novas:
    - `ResourceLoader.exists("res://assets/models/zombie2/zombie.fbx")` é falso
    - o `CREDITS.txt` não contém `zombie2` nem `cgtrader` (sem ligar para maiúsculas)
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: erro no `test_zombie_look`, porque `pick_model` ainda não existe.
- [ ] **Passo 4: Implementar** o `ZombieLook` e o `Zombie` da seção Interfaces. Depois:
  - apague o `zombie2` e o `zombie_inspect.gd`
  - acerte o `CREDITS.txt`
  - troque a grade do `zombie_shots.gd` pelos 4 modelos
  - atualize o comentário do `RUN_ANIM_SPEED`: "no zumbi de referência; o `_stride` corrige para cada modelo"
- [ ] **Passo 5: Rodar e ver passar** `test_zombie_look`, `test_zombie_new`, `test_zombie_phase`, `test_zombie_crawler` e `test_zombie_models`. Os que dizem `--fixed-fps 60` no topo rodam com isso. Esperado: `OK` nos 5.
- [ ] **Passo 6: Olhar rápido**, com janela: `"<godot>" --path . -s res://tools/zombie_shots.gd -- C:/Zombie/saidas/zumbi/fotos-plano5`. Abra as fotos e confira os 4 de pé, inteiros e com a pele certa.
  - Se algum estiver torto mesmo passando nos testes, pare (regra "Jeito B só com o Opus").
  - **Se algum falhar só no teste da frente** (de costas), acrescente `"turn_y": 180.0` só na linha dele em `MODELS` e aplique esse giro a mais no `build`. Não mexa no giro do `zombie.gd`, que vale para todos.
- [ ] **Passo 7: Commit.** `git add -A scripts/zombie_look.gd scripts/zombie.gd tools/zombie_shots.gd tools/zombie_inspect.gd tools/zombie_inspect.gd.uid assets/models/zombie2 assets/CREDITS.txt tools/tests/test_zombie_look.gd tools/tests/test_zombie_new.gd tools/tests/test_zombie_phase.gd tools/tests/test_zombie_models.gd` e `git commit -m "Zumbi realista: a horda usa os 4 zumbis; sai o zumbi do CGTrader"`

---

### Tarefa 3: O feixe dos olhos do magro

**Arquivos:**
- Criar: `scripts/zombie_eye_beam.gd`
- Modificar:
  - `scripts/zombie_look.gd`: o `build` chama o `attach` quando a linha do modelo tem `"eyes"`
  - `scripts/zombie.gd`: liga e desliga o feixe
- Teste: `tools/tests/test_zombie_eye_beam.gd` (novo, rodar com `--fixed-fps 60`)

**Interfaces:**
- Consome: `ZombieLook.build`, `ZombieLook.HEAD`, `ZombieLook.TARGET_HEIGHT` e `ZombieLook.RENDER_LAYER` (Tarefa 2).
- **Produz `class_name ZombieEyeBeam extends RefCounted`:**
  - `const NODE_NAME := "FeixeOlhos"`
  - **onde ficam os olhos**, em frações da altura do corpo, medidas pelo Opus no modelo enviado ao Mixamo (pés no chão, olhando para a frente):
    - `const EYE_HEIGHT := 0.940`
    - `const EYE_SIDE := 0.0204` (para cada lado)
    - `const EYE_FORWARD := 0.048` (à frente do centro do corpo)
  - **o cone**, em metros do mundo:
    - `const LENGTH := 0.02` (2 cm, pedido do Lucas em 17/12: primeiro "fraco, com 8 cm só", depois "deixe o feixe em 2cm apenas")
    - `const HALF_ANGLE_DEG := 15.0` (30° de abertura total)
    - `const TILT_DEG := 10.0` (para baixo)
  - **a cor e a força:**
    - `const COLOR := Color(0.82, 0.16, 0.10)`
    - `const STRENGTH := 1.5` (acertada na Tarefa 4)
  - `static func attach(model_root: Node3D, skeleton: Skeleton3D) -> Node3D`:
    - cria um `BoneAttachment3D` chamado `NODE_NAME`, filho do `skeleton`, preso ao osso `ZombieLook.HEAD` e com `visible = false`
    - dentro dele, dois `MeshInstance3D`, um por olho, cada um com um `CylinderMesh`:
      - a ponta fina (`top_radius` 0,002) fica no `+Y` local e sai do olho
      - a boca (`bottom_radius` = `tan(HALF_ANGLE_DEG) × LENGTH`) aponta para a frente do rosto, `TILT_DEG` para baixo
    - **a frente do rosto** é o `+Z` da raiz do modelo, antes do giro de 180° do `zombie.gd`. A Tarefa 2 confirma isso no teste da frente.
    - `cast_shadow = SHADOW_CASTING_SETTING_OFF` e `layers = ZombieLook.RENDER_LAYER`
    - **onde fica cada cone:**
      - o ponto do olho, no espaço da raiz, é `(±EYE_SIDE, EYE_HEIGHT, EYE_FORWARD) × altura sem escala`
      - ele é levado para o espaço do osso da cabeça em descanso (`get_bone_global_rest`), passando pela transformação do esqueleto dentro da raiz
      - divida pela escala do modelo, para o `LENGTH` ficar em metros do mundo
    - a malha e o material são criados uma vez e divididos por todos os magros
    - o `build` chama o `attach` depois de pôr a escala, então a altura sem escala é `ZombieLook.TARGET_HEIGHT / model_root.scale.x`
  - **O material:** um `ShaderMaterial` com o código numa `const` do arquivo, como faz o `tracer.gd`:
    - `render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;`
    - uniforms `beam_color` e `strength`
    - **o quanto brilha:** `strength × (1 − along)² × abs(dot(NORMAL, VIEW))`, onde:
      - `along` vai de 0 no olho até 1 na boca: `0.5 − VERTEX.y / altura do cilindro`, calculado no `vertex()`
      - o `abs(dot(NORMAL, VIEW))` apaga as bordas do cone
  - `static func set_on(model_root: Node3D, on: bool) -> void`: acha o `NODE_NAME` (`find_child(NODE_NAME, true, false)`) e muda o `visible`; se não achar, não faz nada
- **Produz no `Zombie`** (`ZombieEyeBeam.set_on(model, ...)`):
  - liga (`true`) quando acaba de sair do chão, junto com o `state = "chase"`
  - no `_die`: se virou metade rastejando, continua ligado; se não, desliga
  - no `_crawl`: desliga quando a metade começa a afundar (`_t >= CRAWL_TIME`)

- [ ] **Passo 1: Escrever `tools/tests/test_zombie_eye_beam.gd`.** Verificações:
  - **montagem:**
    - `build("magro")` tem o nó `NODE_NAME` com 2 `MeshInstance3D`, invisível ao montar
    - `build` dos outros 3 não tem esse nó
    - dois magros dividem a mesma malha e o mesmo material
    - o material é `ShaderMaterial`, e o código do shader contém `blend_add`, `unshaded` e `depth_draw_never`
    - cada cone tem `cast_shadow == SHADOW_CASTING_SETTING_OFF`
  - **lugar**, com o magro na raiz, sem girar e sem tocar animação. Para cada cone, `olho = mi.global_transform * Vector3(0, altura/2, 0)` e `boca = mi.global_transform * Vector3(0, -altura/2, 0)`, com a altura do `CylinderMesh`:
    - o `olho` fica a menos de 0,03 de `Vector3(±EYE_SIDE, EYE_HEIGHT, EYE_FORWARD) * TARGET_HEIGHT` (com os números de hoje, uns (±0,038; 1,739; 0,089)), um cone de cada lado
    - `olho.distance_to(boca)` fica entre `LENGTH − 0,01` e `LENGTH + 0,01`
    - a boca fica à frente e abaixo do olho: `boca.z > olho.z` e `boca.y < olho.y`
  - **ligado e desligado no jogo** (com o `main`, `main.pending = 0` e o soldado sempre com a vida cheia, como no `test_zombie_crawler`):
    - **subindo:** um magro (`setup`, depois `runner = true` e `look = "magro"` antes de entrar na árvore) em (0, 0, −12) está com o feixe apagado no primeiro quadro, enquanto sobe do chão
    - **correndo:** depois de 60 quadros de física, está com `state == "chase"` e o feixe aceso
    - **morto a tiro:** `take_damage(9999, ...)` deixa `state == "dead"` e o feixe apagado
    - **morto por granada:**
      - outro magro, já fora do chão, recebe `explode_damage(9999, Vector3(0, 0, 1))` e fica com `state == "crawl"` e o feixe aceso
      - depois de `(CRAWL_TIME + 0,2) × 60` quadros, o feixe está apagado
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque o `ZombieEyeBeam` ainda não existe.
- [ ] **Passo 3: Implementar** o `ZombieEyeBeam`, a chamada no `build` e os 3 pontos do `Zombie`.
- [ ] **Passo 4: Rodar e ver passar** o `test_zombie_eye_beam`, e de novo o `test_zombie_look` e o `test_zombie_crawler`. Esperado: `OK` nos 3.
- [ ] **Passo 5: Commit.** `git add scripts/zombie_eye_beam.gd scripts/zombie_look.gd scripts/zombie.gd tools/tests/test_zombie_eye_beam.gd` (e os `.uid`) e `git commit -m "Zumbi realista: feixe vermelho dos olhos do magro"`

---

### Tarefa 4: Fotos para o Lucas e o acerto do brilho

**Arquivos:**
- Modificar: `tools/zombie_shots.gd`, `scripts/zombie_look.gd` (`EYE_GLOW`) e `scripts/zombie_eye_beam.gd` (`STRENGTH`)

**Interfaces:**
- Consome: `main.arena.lighting.set_hour(n)` (plano 4), `Zombie` e `ZombieLook` (Tarefa 2) e `ZombieEyeBeam` (Tarefa 3).

- [ ] **Passo 1: Completar `tools/zombie_shots.gd`.**
  - **Uso no topo:** `godot --path . -s res://tools/zombie_shots.gd -- <pasta_saida> <fase>`, com janela.
  - Põe a hora da fase com `set_hour(fase)` e tira 4 fotos, com nomes terminados em `_<fase>.png`:
    1. **`perto`:** os 4 modelos lado a lado, em `Idle`, de frente, com a luz de apoio que a ferramenta já tem
    2. **`olhos`:** o rosto do magro bem de perto (câmera a uns 0,8 m da cabeça, na altura dos olhos), com o feixe aceso
    3. **`andando`:**
       - a câmera do jogo, com o soldado no meio
       - 2 magros correndo e um de cada um dos outros, nascidos a uns 7 m acima do soldado na tela (−Z), vindo na direção da câmera
       - a foto sai 1,5 s depois de todos saírem do chão
    4. **`rastejando`:** a câmera do jogo, com um de cada modelo morto por granada (`explode_damage`), 1 s depois
- [ ] **Passo 2: Tirar as fotos** das fases 2 (pôr do sol) e 4 (noite), em `C:\Zombie\saidas\zumbi\fotos-plano5\`.
- [ ] **Passo 3: Olhar e acertar.**
  - **O vermelho do magro, nas fotos `andando` das duas fases:**
    - tem que aparecer na câmera do jogo, nos olhos ou no feixe, sem virar uma mancha grande branca ou rosa
    - se estiver fraco, suba `EYE_GLOW` (4 → 6 → 8) e `STRENGTH` (1,5 → 2 → 3)
    - o comprimento fica em 2 cm (pedido do Lucas): só a força muda
    - se estourar, desça
  - **Na foto `olhos`:** o feixe sai dos dois olhos. Se estiver fora do lugar, acerte `EYE_HEIGHT`, `EYE_SIDE` e `EYE_FORWARD` olhando a foto, e rode o `test_zombie_eye_beam` de novo.
  - **A lista "Conta como falha"** das Regras gerais, nas 8 fotos:
    - pés no chão
    - nada torto
    - todos de frente para onde andam
    - cabelo com fios, sem placa lisa
    - se o cabelo sumir de longe, desça o corte daquela parte em `MODELS` (por exemplo, de 0,5 para 0,35)
  - Tire as fotos de novo depois de cada acerto.
- [ ] **Passo 4: Parada para o Lucas.** Mostre as 8 fotos e diga:
  > Os 4 zumbis novos estão no jogo. Mandei 8 fotos: de perto, o rosto do magro, andando e rastejando, no pôr do sol (fase 2) e de noite (fase 4). O magro é o corredor, com o olho vermelho e o feixe pequeno. Eles estão bons? Quer o feixe mais fraco ou mais forte?

  Espere o "ok". Se ele pedir o feixe mais fraco ou mais forte, mude só o `STRENGTH` e mostre de novo.
- [ ] **Passo 5: Commit.** `git add tools/zombie_shots.gd scripts/zombie_look.gd scripts/zombie_eye_beam.gd` e `git commit -m "Zumbi realista: fotos e brilho dos olhos acertados"`

---

### Tarefa 5: Peso e fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: Medida de depois.** Rode o teste de estresse 2 vezes, como na Tarefa 0, em `estresse_depois_1.txt` e `estresse_depois_2.txt`.
  - **Esperado:** a média dos dois `fps_media` dá pelo menos 90% da média de antes.
  - Se não der, pare e diga ao Lucas:
    > Os zumbis novos deixaram o jogo mais lento do que o combinado (antes: <x> quadros por segundo, agora: <y>). O Opus precisa fazer versões mais leves do homem e da mulher, e você vai subir essas duas de novo no Mixamo. Chame o Opus.
- [ ] **Passo 2: `LEIA-ME.md`.** Na Estrutura:
  - a linha do `scripts/zombie_look.gd` vira: "visual do zumbi: os 4 modelos da horda (o magro é o corredor), materiais e animações do Mixamo"
  - acrescente:
    - `scripts/zombie_eye_beam.gd` → feixe vermelho dos olhos do magro
    - `assets/models/zombies/` → os 4 zumbis do Sketchfab e as animações (licenças no CREDITS.txt)
    - `tools/zombie_bone_map.gd` → grava o mapa de ossos que encaixa as animações nos 4 zumbis
- [ ] **Passo 3: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`.
- [ ] **Passo 4: Jogo de verdade, rápido.** Rode o `tools/playtest.gd` do jeito que o topo dele explica e confira que não aparece erro no console.
- [ ] **Passo 5: Commit.** `git add LEIA-ME.md` e `git commit -m "Zumbi realista: LEIA-ME"`
- [ ] **Passo 6: Lembrar o Lucas da revisão** (obrigatório, pedido dele). Ainda **não** peça para ele jogar. Diga a ele exatamente isto:
  > Terminei a parte 5 (zumbi realista), no ramo `zumbi-realista`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo zumbi-realista procurando bugs, seguindo o plano planos/2026-12-17-zumbi-realista-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.
- **Testes do Lucas:**
  - pelo `Jogar.bat`, jogar as fases 1 e 2: na 1 só aparecem homem, mulher e roupa de proteção andando; na 2 já chegam os magros correndo, de olho vermelho
  - pelo `Jogar fase.bat`, jogar a fase 4 (noite) e ver se o feixe vermelho aparece de cima sem atrapalhar a mira
  - matar zumbis com granada e ver a metade de cima rastejar, nos 4 modelos
  - reparar se algum zumbi flutua, afunda, escorrega o pé ou anda de lado
- **Perguntas:**
  - Os zumbis estão com cara de zumbi de verdade agora?
  - O feixe do magro está bom de tamanho e de força?
  - Algum dos 4 ficou estranho?
- **Ajustes:**
  - **modelos e partes:** só em `ZombieLook.MODELS`
  - **brilho:** `ZombieLook.EYE_GLOW`
  - **feixe:** só nas constantes do `ZombieEyeBeam`
  - depois de mexer, rode `test_zombie_look.gd` e `test_zombie_eye_beam.gd`
  - commit com `git commit -m "Zumbi realista: ajuste depois de jogar"`
- **Quando ele aprovar:** a próxima parte é o Abominação, o boss da fase 3 (plano 6; o Mixamo e os sons já estão prontos): `planos/2026-12-17-abominacao-plano.md`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-abominacao-plano.md". A ordem completa está em "Ordem dos planos", no desenho.
