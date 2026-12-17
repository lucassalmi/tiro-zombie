# Loja e dinheiro — Plano de implementação (plano 3 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** entre uma fase e outra abre a loja "Vitrine". O jogador ganha dinheiro por fase vencida, compra armas principais novas, troca de volta para as que já comprou e melhora a pistola. Se morrer, perde tudo.

**Arquitetura:**
- **Dados:** os preços e a loja em que cada arma aparece ficam na `Weapons.TABLE` (plano 2). O dinheiro de cada fase fica na `Phases.TABLE` (plano 1).
- **Regras:** dinheiro, o que está à venda, comprar, equipar e melhorar ficam em `Shop` (`scripts/shop.gd`). É lógica pura, testada sem janela: não toca som, não mexe em nó e não lê tecla.
- **Fluxo:** o `main.gd` cuida da espera depois do último infectado, de abrir e fechar a loja e de aplicar as compras no `Player`. Ele avisa a tela por sinais.
- **Tela:** é feita com botões e caixas prontos do Godot (`scripts/shop/`), pintados com a letra e as cores do HUD. A tela só lê o estado e chama as ações do `main`.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Fotos das armas e prints da loja precisam de janela, sem `--headless`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seções **"Loja de armas"** (números) e **"Loja na tela"** (como funciona e aparece). Leia as duas antes de começar. O desenho aprovado abre no navegador: `C:\Zombie\saidas\loja\.superpowers\brainstorm\1003-1797486458\content\loja-vitrine-v3.html`.

## Estado atual e como continuar
- **Este plano só começa depois do plano 2 (armas na mão)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- Crie o ramo `loja-dinheiro` a partir do ramo `armas-na-mao`. Se o Lucas já tiver juntado esse ramo no `main`, crie a partir do `main`.
- Faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Do plano 1, este plano usa:**
  - `Phases`, `Campaign` (estados `"fight"`, `"break"` e `"won"`, `BREAK_TIME`) e os testes `test_campaign.gd` e `test_phases_game.gd`
  - no `main`: `_begin_break()`, `start_phase(n)`, `dev_run`, `parse_phase_arg`, `record_enabled`, `best_phase` e `_save_record`
  - `Player.refill_for_phase()`
  - `HudLogic.show_banner` e `phase_strip`
  - da Tarefa 7 do plano 1 (correções da revisão): `Campaign.done_phase`, `HudLogic.banner_on()` e `banner_wait`, `HudTape.row_numbers(camp)` e `main.hint_best()`. O `hud.on_kill()` fica no começo do `_on_zombie_killed`, para todo kill que conta, e não no `_begin_break`.
- **Do plano 2, este plano usa:**
  - `Weapons.TABLE`, `Weapons.PRIMARIES` e `test_weapons_table.gd`
  - `Player.primary`, `Player.give_primary(id)`, que troca direto, mesmo no meio da granada
  - a tecla T de teste
  - o tiro do `_shoot` e `test_weapon_shooting.gd`
- **Do jogo de hoje, este plano usa:**
  - a metade rastejando da granada: grupo `"crawlers"`, com `Zombie.CRAWL_TIME = 3.0` e `Zombie.CRAWL_SINK_TIME = 1.5`. Ela já conta como morta e não machuca o soldado.
  - os sons `pickup` e `click`
  - o `_release_lock` do `main`, que segura o soldado travado até soltar as teclas
- **Paradas para o Lucas aprovar** (só olhar, sem jogar):
  - as prints da loja, na Tarefa 5
  - pare, mostre e espere o "ok" antes de seguir
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - **Preço e loja de cada arma:** só na `Weapons.TABLE`. **Dinheiro de cada fase:** só na `Phases.TABLE`. Nenhum outro arquivo repete esses números nem pergunta `if id == "shotgun"`: lê a tabela.
  - **FORÇA e PENTE são calculados da tabela** (`Weapons.power`), nunca escritos à mão.
  - **O `Shop` é lógica pura**, e a tela não decide regra: pergunta ao `Shop` e chama o `main`.
  - **Uma dona para cada coisa:**
    - qual arma principal está na mão: `Player.primary`
    - o nível da pistola: `Player.pistol_level`
    - o dinheiro e as armas compradas: `Shop`
    - nada disso é copiado em outro lugar
  - **Número fixo sempre numa `const` com nome.**
  - **Funções curtas, de uma tarefa só:** quando uma passa de umas 40 linhas, divida.
  - **Mesmo estilo dos arquivos que já existem:** comentários em português e `##` no topo de cada arquivo.
  - **Nada de código morto:** nem `print` esquecido, nem função que ninguém chama.
- **Tabela da loja** (copiar para a `Weapons.TABLE`, chaves `"price"` e `"shop_phase"`; `shop_phase` = a fase que vai começar quando a arma aparece na loja):

  | id | price | shop_phase |
  |---|---|---|
  | rifle (M4) | 0 | 1 (já é do jogador) |
  | shotgun | 1000 | 2 |
  | ak | 2000 | 3 |
  | bullpup | 3000 | 4 |
  | shotgun_combat | 3000 | 5 |
  | bullpup_big | 4500 | 6 |

- **Melhorias da pistola:** ficam em `Weapons.TABLE["pistol"]["upgrades"]`, em ordem: `[{"dmg": 38.0, "price": 800, "shop_phase": 2}, {"dmg": 42.0, "price": 1500, "shop_phase": 7}]`. O nível 0 é o `"dmg"` de hoje (34). O nível 2 só é vendido depois do nível 1.
- **Dinheiro por fase:** fica em `Phases.TABLE`, chave `"reward"`, com os valores `[1000, 2000, 3000, 2000, 2500, 4000, 0]` (a fase 7 não tem loja). O total é $14.500.
- **Força** = `roundi(dano × pellets ÷ rate)`. Valores esperados:

  | Arma | Força |
  |---|---|
  | pistola nível 0 | 227 |
  | pistola nível 1 | 253 |
  | pistola nível 2 | 280 |
  | M4 | 289 |
  | escopeta | 320 |
  | AK-47 | 324 |
  | bullpup | 361 |
  | escopeta de combate | 419 |
  | bullpup grande | 422 |

  A maior força é 422 e o maior pente é 60.
- **Espera antes da loja:**
  - `Shop.MIN_WAIT := 1.5`
  - `Shop.WAIT_MARGIN := 0.5`
  - `Shop.MAX_WAIT := Zombie.CRAWL_TIME + Zombie.CRAWL_SINK_TIME + WAIT_MARGIN` (5,0 hoje)
  - a loja abre quando já passou `MIN_WAIT` **e** não há metade rastejando; ou quando passou `MAX_WAIT`, mesmo que ainda haja
- **Textos exatos** (copiar letra por letra):
  - **Faixa de mensagens:**
    - ao fechar a fase, `FASE %d CONCLUÍDA  +%s`, com **dois espaços** antes do `+`
    - exemplo: `FASE 1 CONCLUÍDA  +$1.000`
  - **Topo da loja:**
    - título: `ARSENAL DO POSTO`
    - subtítulo: `FASE %d CONCLUÍDA · +%s · PRÓXIMA: FASE %d`
    - subtítulo, quando nenhuma fase acabou de fechar (`--fase=N`): só `PRÓXIMA: FASE %d`
    - canto direito: `DINHEIRO` e o valor
  - **Dinheiro:**
    - `$` mais o número com ponto nos milhares: `$0`, `$800`, `$1.000`, `$14.500`, `$1.234.567`
  - **Cartão:**
    - rótulos `FORÇA` e `PENTE`
    - etiqueta `NOVO`
    - botões `EQUIPADA`, `EQUIPAR`, `COMPRAR %s` e `SEM $ SUFICIENTES`
    - o nome da arma é o `"name"` da `Weapons.TABLE`
  - **Faixa da pistola:**
    - o `"name"` da pistola (`PISTOLA`)
    - linha: `sempre com você · dano %d` (nível 0) ou `sempre com você · nível %d · dano %d`
    - ação: `MELHORAR %s`, `SEM $ SUFICIENTES`, `nível %d chega na loja da fase %d` ou `NÍVEL MÁXIMO`
  - **Botão grande:** `PRÓXIMA FASE`
  - A palavra "zumbi" não aparece em nenhum texto.
- **O sinal de visto (depois de `EQUIPADA`) e o triângulo (depois de `PRÓXIMA FASE`)** são desenhados com linhas e polígono. A Black Ops One não tem `✓` nem `▶`.
- **Cores:** as do `HudStyle`.
  - fita e botões de comprar: `YELLOW` (com letra `INK`)
  - `EQUIPADA` e o `+$X` do subtítulo: `SPORE`
  - `NOVO`: `RED` com letra branca
  - textos: `CREAM`
  - fundo das fotos: areia, `Color("#D8D0BB")`
  - fundo dos cartões: `Color(0.08, 0.09, 0.07, 0.88)`, com borda creme fraca
  - escurecer o jogo: `Color(0.03, 0.04, 0.03, 0.55)`
- **Sons:** comprar e melhorar tocam `pickup`; equipar e PRÓXIMA FASE tocam `click`. Botão que não clica não toca nada.
- **Fora deste plano:** vender arma, granada ou munição na loja, roupa do soldado, caixa de munição nova, bosses, posto avançado e helicóptero.

## Review Focus
1. **Clique duplo ou rápido em COMPRAR ou MELHORAR nunca cobra duas vezes.** O segundo clique encontra a arma já EQUIPADA (o botão não clica) ou o próximo nível ainda fechado. Coberto pela Tarefa 3 (`test_shop_game.gd`, compra repetida) e pela Tarefa 5 (`test_shop_view.gd`, dois `pressed`).
2. **O soldado morre na espera, com a própria granada:** a loja não abre e a tela de morte aparece normal. Coberto pela Tarefa 3 (`test_shop_game.gd`, morte na espera).
3. **Esc na espera e com a loja aberta:**
   - Esc na espera pausa normal, e a espera congela.
   - Esc com a loja aberta não faz nada.
   - O clique em PRÓXIMA FASE não vira tiro.
   - Coberto pela Tarefa 3 (`test_shop_game.gd`).
4. **Tecla T no `Jogar fase.bat`:** a T troca a arma sem passar pela loja. EQUIPADA segue sempre o `Player.primary`, mesmo numa arma que não foi comprada. Coberto pela Tarefa 2 (`test_shop.gd`, `card_state`).
5. **A loja cabe:** com 6 cartões e a faixa da pistola, nada sai da tela nem fica por cima de outra coisa, em 1600×900, 1280×720 e 2560×1080. Coberto pela Tarefa 5 (`test_shop_view.gd`, medidas).

---

### Tarefa 0: Ramo e plano
- [ ] **Passo 1:** `git checkout armas-na-mao` (ou `main`, se o Lucas já juntou) e `git checkout -b loja-dinheiro`.
- [ ] **Passo 2:** `git add planos/2026-12-17-loja-dinheiro-plano.md planos/2026-12-16-campanha-fases-design.md` e `git commit -m "Loja: plano 3 e desenho da loja"`.

---

### Tarefa 0b: Dois sons de munição (pedido do Lucas, 17/12)
O Lucas mandou dois sons depois que o plano 2 já estava sendo feito. Eles entram aqui, antes da loja. O Opus já tratou os dois (corte, mono, volume): estão prontos em `C:\Zombie\saidas\sons\municao\` (veja o `LEIA-ME.txt` de lá).

**Arquivos:**
- Copiar: `C:\Zombie\saidas\sons\municao\dry_fire_1.ogg` e `ammo_pickup_1.ogg` para `assets/sounds/`
- Modificar: `scripts/player.gd` (só a linha do clique sem bala), `scripts/pickup.gd` (só a linha do som) e `assets/CREDITS.txt`
- Teste: `tools/tests/test_sound_files.gd` (acrescentar) e criar `tools/tests/test_ammo_sounds.gd`

**Interfaces:**
- Consome do plano 2: `Weapons.is_primary(id)`, `Player.primary`, `Player.give_primary(id)` e o `pickup.gd` com `add_primary_ammo()`.
- **Clique sem bala:** no `player.gd`, onde hoje o gatilho com o pente vazio toca `"click"`:
  - arma principal (`Weapons.is_primary(weapon)`): toca `"dry_fire"`
  - pistola: continua `"click"`
  - o volume continua −9 dB nos dois, numa `const DRY_FIRE_DB := -9.0`
  - o resto fica como hoje: toca só quando o gatilho é **apertado** (segurar não repete), não toca durante a recarga, e se ainda tem bala guardada a recarga começa sozinha
  - o `"click"` de trocar de arma não muda
- **Pegar a caixa de munição:** no `pickup.gd`, a caixa (`kind == "ammo"`) toca `"ammo_pickup"` a −6 dB; a granada continua com `"pickup"` a −9 dB. Duas `const` com nome para os volumes.
- **Créditos** (`assets/CREDITS.txt`, no formato das linhas de som que já existem):
  - `dry_fire_1.ogg : flubek "outofammo" (cortado de 0,14 a 0,38 s) - https://freesound.org/s/547711/ - <licença>`
  - `ammo_pickup_1.ogg : zivs "ammo pickup 2" - https://freesound.org/s/433771/ - <licença>`
  - **a licença de cada um, pergunte ao Lucas** e escreva o que ele disser. Não pesquise na internet (pedido dele: licença é com ele).

- [ ] **Passo 1: Escrever os testes.**
  - `test_sound_files.gd`: em `MIN_VARIATIONS`, `"dry_fire": 1` e `"ammo_pickup": 1`; e os dois duram no máximo 0,6 s.
  - `test_ammo_sounds.gd` (jogo montado, como os outros testes de jogo; conte os sons pelo sinal `main.sfx.played`):
    - **Principal vazia, sem bala guardada:** `primary == "rifle"`, `ammo["rifle"] = 0`, `reserve["rifle"] = 0`. Apertar `shoot` por 1 quadro, soltar 2 quadros, apertar de novo 1 quadro: **2** `"dry_fire"` e **0** `"click"`.
    - **Segurar não repete:** apertar `shoot` e segurar 15 quadros: **1** `"dry_fire"`.
    - **Escopeta também:** `give_primary("shotgun")`, pente e reserva zerados, um aperto: **1** `"dry_fire"`.
    - **Pistola:** `_switch("pistol")`, `ammo["pistol"] = 0`, `reserve["pistol"] = 0`, um aperto: **1** `"click"` e **0** `"dry_fire"`.
    - **Com bala guardada:** `ammo["rifle"] = 0`, `reserve["rifle"] = 90`, um aperto: **1** `"dry_fire"` e `is_reloading()` fica verdadeiro; apertar de novo durante a recarga não toca nada.
    - **Caixa de munição:** um `Pickup` com `kind = "ammo"` posto em cima do soldado, com a reserva da principal pela metade: depois de 2 quadros, **1** `"ammo_pickup"` e **0** `"pickup"`.
    - **Granada:** o mesmo com `kind = "grenade"`: **1** `"pickup"` e **0** `"ammo_pickup"`.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: faltam os 2 arquivos e os sons tocados são os antigos.
- [ ] **Passo 3: Copiar os 2 `.ogg`, perguntar a licença ao Lucas e implementar** o que está nas Interfaces.
- [ ] **Passo 4: Rodar** `test_sound_files.gd`, `test_ammo_sounds.gd`, `test_weapon_slots.gd` e `test_sfx.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add assets/sounds/dry_fire_1.ogg assets/sounds/ammo_pickup_1.ogg scripts/player.gd scripts/pickup.gd assets/CREDITS.txt tools/tests/test_sound_files.gd tools/tests/test_ammo_sounds.gd` (e os `.import` e `.uid` que o Godot gerar) e `git commit -m "Sons: clique sem bala nas armas principais e som de pegar a caixa de munição"`

---

### Tarefa 0c: Som novo da granada (pedido do Lucas, 17/12)
O Lucas mandou um som novo de explosão para a granada HE. O Opus já tratou (corte, mono, volume igual ao de hoje e duas variações): está pronto em `C:\Zombie\saidas\sons\granada\` (veja o `LEIA-ME.txt` de lá). **O código não muda:** os arquivos têm os mesmos nomes de hoje.

**Arquivos:**
- Copiar por cima: `C:\Zombie\saidas\sons\granada\explosion_1.ogg` e `explosion_2.ogg` para `assets/sounds/`
- Modificar: `assets/CREDITS.txt` (só as duas linhas de `explosion_1.ogg` e `explosion_2.ogg`)
- Teste: `tools/tests/test_sound_files.gd` (acrescentar)

**Créditos** (trocar as duas linhas, no mesmo formato):
- `explosion_1.ogg : robinhood76 "10121 grenade mid-distant explosion" (cortado em 2,3 s) - https://freesound.org/s/569685/ - <licença>`
- `explosion_2.ogg : o mesmo, 6% mais grave (variação)`
- **a licença, pergunte ao Lucas** e escreva o que ele disser. Não pesquise na internet.

- [ ] **Passo 1: Escrever o teste.** Em `test_sound_files.gd`: cada `explosion_*.ogg` dura de 2,2 a 2,6 s (os de hoje têm 1,8 e 2,0 s; os novos, 2,30 e 2,45 s).
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: as duas explosões de hoje são curtas demais.
- [ ] **Passo 3: Copiar os 2 `.ogg` por cima, perguntar a licença ao Lucas e trocar os créditos.**
- [ ] **Passo 4: Rodar** `test_sound_files.gd` e `test_sfx.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add assets/sounds/explosion_1.ogg assets/sounds/explosion_2.ogg assets/CREDITS.txt tools/tests/test_sound_files.gd` e `git commit -m "Sons: explosão nova da granada"`

---

### Tarefa 1: Preços, dinheiro por fase e pistola reforçada

**Arquivos:**
- Modificar: `scripts/weapons.gd`, `scripts/phases.gd` e `scripts/player.gd` (só o `pistol_level` e a linha do dano no `_shoot`)
- Teste: `tools/tests/test_weapons_table.gd`, `tools/tests/test_campaign.gd` e `tools/tests/test_weapon_shooting.gd` (acrescentar verificações)

**Interfaces:**
- Produz em `Weapons`:
  - chaves `"price"` e `"shop_phase"` nas 6 principais, e `"upgrades"` na pistola (Regras gerais)
  - `static func pistol_max_level() -> int`: o tamanho de `upgrades` (2)
  - `static func damage(id: String, pistol_level := 0) -> float`:
    - na pistola, com `pistol_level` entre 1 e o máximo, devolve o `"dmg"` de `upgrades[pistol_level - 1]`
    - em qualquer outro caso, devolve o `"dmg"` da tabela
    - `pistol_level` fora do intervalo é tratado como 0 ou como o máximo (`clampi`)
  - `static func power(id: String, pistol_level := 0) -> int`: `roundi(damage(id, pistol_level) * pellets / rate)`
  - `static func max_power() -> int`: a maior força entre as principais e a pistola no nível máximo (422)
  - `static func max_mag() -> int`: o maior `"mag"` da tabela (60)
- Produz em `Phases`:
  - chave `"reward"` nas 7 linhas
  - `static func total_reward() -> int` (14500)
- Produz em `Player`:
  - `var pistol_level := 0`
  - no `_shoot`, o dano de cada tiro (ou de cada bago) passa a ser `Weapons.damage(weapon, pistol_level)`

- [ ] **Passo 1: Acrescentar as verificações.**
  - `test_weapons_table.gd`:
    - `price` e `shop_phase` de cada principal batem com a tabela das Regras gerais
    - `"price"` não existe na pistola
    - `pistol_max_level() == 2`
    - `damage("pistol") == 34.0`, `damage("pistol", 1) == 38.0`, `damage("pistol", 2) == 42.0`, `damage("pistol", 9) == 42.0`, `damage("pistol", -1) == 34.0` e `damage("ak", 2) == 34.0`
    - `power` das 9 linhas da tabela de força
    - `max_power() == 422` e `max_mag() == 60`
    - **a regra do Lucas** (principal sempre mais forte que a pistola) passa a ser, para cada principal, `power(p) > power("pistol", pistol_max_level())`. Ela troca a verificação antiga com `42.0 / 0.15`.
    - **a loja nunca vende o mesmo item duas vezes na mesma loja:** os `shop_phase` das principais, sem a M4, são todos diferentes e ficam entre 2 e 6
  - `test_campaign.gd`:
    - `reward` das 7 fases `== [1000, 2000, 3000, 2000, 2500, 4000, 0]`
    - `Phases.total_reward() == 14500`
  - `test_weapon_shooting.gd`:
    - com a pistola na mão, `player.pistol_level = 2`, `spread_bonus = 0` e um infectado a 3 m na mira, um `_shoot()` tira **exatamente 42**
    - com `pistol_level = 0`, tira exatamente 34
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro nas funções e chaves que ainda não existem.
- [ ] **Passo 3: Implementar** o que está nas Interfaces.
- [ ] **Passo 4: Rodar** `test_weapons_table.gd`, `test_campaign.gd`, `test_weapon_shooting.gd` e `test_weapon_keys.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add scripts/weapons.gd scripts/phases.gd scripts/player.gd tools/tests/test_weapons_table.gd tools/tests/test_campaign.gd tools/tests/test_weapon_shooting.gd` e `git commit -m "Loja: preços, dinheiro por fase e pistola reforçada"`

---

### Tarefa 2: Regras da loja (`Shop`)

**Arquivos:**
- Criar: `scripts/shop.gd`
- Teste: `tools/tests/test_shop.gd` (novo)

**Interfaces:**
- Consome: `Weapons.TABLE`, `Weapons.PRIMARIES`, `Weapons.pistol_max_level()`, `Phases.get_phase(n)["reward"]` e as constantes `Zombie.CRAWL_TIME` e `Zombie.CRAWL_SINK_TIME`.
- Produz `class_name Shop extends RefCounted`:
  - `const MIN_WAIT := 1.5`, `const WAIT_MARGIN := 0.5` e `const MAX_WAIT := Zombie.CRAWL_TIME + Zombie.CRAWL_SINK_TIME + WAIT_MARGIN`
  - `const START_OWNED: Array[String] = ["rifle"]`
  - os textos fixos em constantes: `TITLE`, `MONEY_LABEL`, `POWER_LABEL`, `MAG_LABEL`, `NEW_TAG`, `NEXT_BUTTON` e `MAX_LEVEL_TEXT`, com os valores das Regras gerais
  - `var money := 0` e `var owned: Array[String]` (começa com uma cópia de `START_OWNED`)
  - `func earn(finished_phase: int) -> int`: soma o `reward` daquela fase em `money` e devolve quanto entrou
  - `static func dev_money(phase: int) -> int`: a soma dos `reward` das fases 1 até `phase - 1`
  - `static func for_sale(shop_phase: int) -> Array[String]`: as principais com `shop_phase <= shop_phase`, na ordem de `PRIMARIES`
  - `static func is_new(id: String, shop_phase: int) -> bool`: o `shop_phase` da arma é igual ao da loja
  - `func card_state(id: String, shop_phase: int, equipped: String) -> String`, na ordem:
    - `""`, se a arma não está à venda
    - `"equipped"`, se `id == equipped` (mesmo que não tenha sido comprada; veja a Review Focus 4)
    - `"equip"`, se está em `owned`
    - `"buy"`, se `money >= price`
    - senão, `"poor"`
  - `func buy(id: String, shop_phase: int) -> bool`:
    - só compra se `card_state(id, shop_phase, "")` for `"buy"`
    - comprando: desconta o preço, põe em `owned` e devolve verdadeiro
    - senão, devolve falso e nada muda
  - `func pistol_state(level: int, shop_phase: int) -> String`:
    - `"max"`, se `level >= pistol_max_level()`
    - `"later"`, se a próxima melhoria tem `shop_phase` maior que o da loja
    - `"upgrade"`, se o dinheiro dá
    - senão, `"poor"`
  - `func pay_pistol_upgrade(level: int, shop_phase: int) -> bool`: só com `"upgrade"`; desconta o preço da próxima melhoria e devolve verdadeiro. **Não** muda o nível: quem muda é o `main`, no `Player`.
  - `static func ready_to_open(waited: float, crawlers: int) -> bool`: `waited >= MIN_WAIT and (crawlers == 0 or waited >= MAX_WAIT)`
  - textos:
    - `static func money_text(v: int) -> String`
    - `static func phase_done_text(finished: int, reward: int) -> String`
    - `static func subtitle(next_phase: int, reward: int) -> String`: com `reward == 0`, só `PRÓXIMA: FASE %d`
    - `static func card_button_text(state: String, id: String) -> String`
    - `static func pistol_line(level: int) -> String`
    - `static func pistol_action_text(state: String, level: int) -> String`: no `"later"`, `nível %d chega na loja da fase %d` com o próximo nível e o `shop_phase` dele

- [ ] **Passo 1: Escrever `tools/tests/test_shop.gd`.** Verificações:
  - **Dinheiro da campanha** (teste obrigatório do desenho):
    - soma dos preços das 5 principais compráveis + a pistola nível 1 = 14300, e é `<= Phases.total_reward()`
    - `Phases.total_reward()` é menor que o preço de tudo (as 5 principais + os 2 níveis = 15800)
  - **Caminho dos fuzis, loja por loja.** Começa com `s = Shop.new()`. Para cada loja `k` de 2 a 7, faz `s.earn(k - 1)` e depois as compras abaixo. Cada compra tem que devolver verdadeiro, e no fim de cada loja o dinheiro tem que bater com o da tabela.

    | Loja | Compras | Dinheiro no fim |
    |---|---|---|
    | 2 | `pay_pistol_upgrade(0, 2)` | 200 |
    | 3 | `buy("ak", 3)` | 200 |
    | 4 | `buy("bullpup", 4)` | 200 |
    | 5 | nada | 2200 |
    | 6 | `buy("bullpup_big", 6)` | 200 |
    | 7 | `pay_pistol_upgrade(1, 7)` | 2700 |
  - **`earn` e `dev_money`:**
    - `earn(1) == 1000` e `earn(7) == 0`
    - `dev_money(1) == 0`, `dev_money(2) == 1000`, `dev_money(4) == 6000` e `dev_money(7) == 14500`
  - **À venda:**
    - `for_sale(2) == ["rifle", "shotgun"]`, `for_sale(4) == ["rifle", "shotgun", "ak", "bullpup"]` e `for_sale(7).size() == 6`
    - `is_new("bullpup", 4)` é verdadeiro; `is_new("ak", 4)` e `is_new("rifle", 2)` são falsos
  - **`card_state` na loja 4.** Com `money = 3200`, `owned = ["rifle", "ak"]` e `equipped = "ak"`:
    - M4 `"equip"`, AK `"equipped"`, escopeta `"buy"`, bullpup `"buy"` e escopeta de combate `""`
    - com `money = 2600`, o bullpup fica `"poor"` e a escopeta continua `"buy"`
    - com `equipped = "bullpup"` (tecla T, sem compra), o bullpup fica `"equipped"`
  - **`buy`:**
    - com 2600, `buy("bullpup", 4)` é falso, `money == 2600` e o bullpup não está em `owned`
    - `buy("shotgun_combat", 4)` é falso (ainda não chegou)
    - `buy("ak", 4)` é falso e não cobra (já é sua)
    - `buy("pistol", 4)` e `buy("xyz", 4)` são falsos
    - com 3200, `buy("bullpup", 4)` é verdadeiro, `money == 200` e o bullpup está em `owned`; um segundo `buy("bullpup", 4)` é falso e `money` continua 200
  - **Pistola:**
    - nível 0, loja 2, $1000: `"upgrade"`; `pay_pistol_upgrade(0, 2)` é verdadeiro e sobra 200
    - nível 1, loja 2: `"later"`; `pay_pistol_upgrade(1, 2)` é falso e não cobra
    - nível 1, loja 7: com $1000 dá `"poor"`; com $1500 dá `"upgrade"`
    - nível 0, loja 7, $1500: `"upgrade"` (o nível 1 continua à venda)
    - nível 2: `"max"`
  - **Espera:** `ready_to_open(1.4, 0)` é falso; `(1.5, 0)` é verdadeiro; `(1.5, 1)` e `(4.9, 2)` são falsos; `(5.0, 1)` é verdadeiro; `Shop.MAX_WAIT == 5.0`
  - **Textos:**
    - `money_text`: `0` → `"$0"`, `800` → `"$800"`, `1000` → `"$1.000"`, `14500` → `"$14.500"`, `1234567` → `"$1.234.567"`
    - `phase_done_text(1, 1000) == "FASE 1 CONCLUÍDA  +$1.000"`
    - `subtitle(4, 3000) == "FASE 3 CONCLUÍDA · +$3.000 · PRÓXIMA: FASE 4"` e `subtitle(4, 0) == "PRÓXIMA: FASE 4"`
    - `card_button_text`: `("buy", "bullpup")` → `"COMPRAR $3.000"`, `("poor", "bullpup")` → `"SEM $ SUFICIENTES"`, `("equipped", "ak")` → `"EQUIPADA"`, `("equip", "rifle")` → `"EQUIPAR"`
    - `pistol_line(0) == "sempre com você · dano 34"` e `pistol_line(1) == "sempre com você · nível 1 · dano 38"`
    - `pistol_action_text`: `("upgrade", 0)` → `"MELHORAR $800"`, `("poor", 1)` → `"SEM $ SUFICIENTES"`, `("later", 1)` → `"nível 2 chega na loja da fase 7"`, `("max", 2)` → `"NÍVEL MÁXIMO"`
    - nenhum texto contém `"ZUMBI"` (comparando em maiúsculas)
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `Shop` ainda não existe.
- [ ] **Passo 3: Implementar `scripts/shop.gd`.**
- [ ] **Passo 4: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 5: Commit.** `git add scripts/shop.gd tools/tests/test_shop.gd` (e os `.uid`) e `git commit -m "Loja: regras (dinheiro, à venda, comprar, equipar, pistola)"`

---

### Tarefa 3: A loja no meio da campanha (espera, abrir, fechar, comprar)

**Arquivos:**
- Modificar: `scripts/campaign.gd`, `scripts/main.gd`, `scripts/hud.gd` e `scripts/hud/hud_logic.gd`
- Teste: `tools/tests/test_shop_game.gd` (novo); acertar `tools/tests/test_campaign.gd` e `tools/tests/test_phases_game.gd`

**Interfaces:**
- Consome: `Shop` (Tarefa 2), `Player.give_primary`, `Player.pistol_level` (Tarefa 1).
- **Produz em `Campaign`:**
  - estado novo `"shop"` (os estados ficam `"fight"`, `"shop"`, `"break"` e `"won"`)
  - **`on_kill` ao fechar as fases 1 a 6:** em vez de ir para `"break"`, vai para `"shop"`, com `break_t = 0.0`. O resto continua igual: o `done_phase`, o `phase += 1`, os zeros e o `"phase_done"`. Assim, durante a espera, a fita mostra a fase que acabou completa (`HudTape.row_numbers`).
  - `func enter_shop() -> void`: `state = "shop"` e `break_t = 0.0`
  - `func leave_shop() -> void`: só em `"shop"`; `state = "break"` e `break_t = BREAK_TIME`
  - `tick` em `"shop"` não muda de estado e devolve `""`
- **Produz em `HudLogic`:** `func clear_message() -> void`, que põe `message_t = 0.0`.
- **Produz em `Hud`:**
  - `func notify(t: String, duration := HudLogic.MESSAGE_TIME) -> void`
  - `func clear_notice() -> void`
  - o `_draw` não desenha nada enquanto `main.shop_open` for verdadeiro: some a fita, os cantos, a mira e o "PAUSADO"
- **Produz em `main.gd`:**
  - `signal shop_opened`, `signal shop_changed` e `signal shop_closed`
  - `var shop := Shop.new()`, `var shop_open := false`, `var shop_reward := 0` e `var _shop_wait := -1.0` (negativo = não está esperando)
  - **`_begin_break()` vira `_phase_done()`** (o `"phase_done"` do `_on_zombie_killed` passa a chamar ela):
    - `pending = 0` e `player.refill_for_phase()`
    - `shop_reward = shop.earn(campaign.phase - 1)`
    - `hud.notify(Shop.phase_done_text(campaign.phase - 1, shop_reward), Shop.MAX_WAIT)`
    - `_save_record(campaign.phase)`
    - `_shop_wait = 0.0`
    - o banner e o `NOVO RECORDE` **saem daqui** e vão para o `close_shop`
    - no lugar do banner, `hud.show_phase_banner(0.0)`: apaga uma faixa "FASE N" que ainda estivesse na tela (a do começo da fase, nos testes), para a fita mostrar a fase completa durante a espera
    - a `const DONE_SHOW_TIME` sai do `main.gd`, porque só o `_begin_break` usava. A espera opcional do `show_banner` fica: ela continua coberta pelo `test_hud_logic.gd`.
  - **`_process`:**
    - o Esc só pausa com `not shop_open`
    - logo depois do `campaign.tick` (no mesmo bloco "se o soldado não estiver morto"), se `_shop_wait >= 0.0`:
      - soma `delta`
      - se `Shop.ready_to_open(_shop_wait, get_tree().get_nodes_in_group("crawlers").size())`, chama `open_shop()`
  - **`func open_shop() -> void`:** `_shop_wait = -1.0`, `shop_open = true`, `get_tree().paused = true`, mouse visível e `shop_opened.emit()`
  - **`func close_shop() -> void`** (só com `shop_open`), nesta ordem:
    1. `shop_open = false`, `get_tree().paused = false` e mouse escondido
    2. `campaign.leave_shop()`, `hud.clear_notice()` e `hud.show_phase_banner(Campaign.BREAK_TIME)`
    3. o `NOVO RECORDE`, com a mesma condição que estava no `_begin_break`
    4. `player.controls_locked = true` e `_release_lock = true`, para o clique não virar tiro
    5. `sfx.play("click")` e `shop_closed.emit()`
  - **`func shop_buy(id: String) -> bool`:**
    - chama `shop.buy(id, campaign.phase)`
    - se der certo: `player.give_primary(id)`, `sfx.play("pickup")` e `shop_changed.emit()`
  - **`func shop_equip(id: String) -> bool`:**
    - falso se `id` não está em `shop.owned` ou se já é o `player.primary`
    - senão: `player.give_primary(id)`, `sfx.play("click")` e `shop_changed.emit()`
  - **`func shop_upgrade_pistol() -> bool`:**
    - chama `shop.pay_pistol_upgrade(player.pistol_level, campaign.phase)`
    - se der certo: `player.pistol_level += 1`, `sfx.play("pickup")` e `shop_changed.emit()`
  - **`func start_at_shop(n: int) -> void`:**
    - tira os vivos, como o `start_phase`
    - `campaign.start(n)`, `campaign.enter_shop()` e `pending = 0`
    - `shop.money = Shop.dev_money(n)` e `shop_reward = 0`
    - `_shop_wait = Shop.MIN_WAIT`, para a loja abrir no primeiro quadro, pelo mesmo caminho de sempre
  - **`_ready`:** se `dev_run` e `n >= 2`, chama `start_at_shop(n)` no lugar de `start_phase(n)`
  - morrer continua recarregando a cena, e isso zera tudo; não precisa de código novo

- [ ] **Passo 1: Acertar os testes do plano 1.**
  - `test_campaign.gd`, bloco **Pausa**:
    - depois do `"phase_done"`: `state == "shop"` e `break_t == 0.0`
    - `tick(10.0)` devolve `""` e continua `"shop"`. Esses 10 s também somam no `time`: a espera antes da loja é tempo de jogo, e com a loja aberta o jogo está pausado e o `tick` nem roda. Por isso a verificação "o tempo soma luta e pausa" passa a esperar 16,1 (`absf(c.time - 16.1) < 0.001`).
    - `leave_shop()` deixa `state == "break"` e `break_t == 6.0`
    - os blocos **Rajada** e **Fim da pausa** continuam como estão, depois do `leave_shop()`
    - acrescentar: `leave_shop()` em `"fight"` não muda nada
  - `test_phases_game.gd`, bloco **Fechar a fase**:
    - em vez de `"break"` e da faixa FASE esperando (`banner_t == 4.0` e `banner_wait == 2.0`), conferir `campaign.state == "shop"`, `hud.logic.banner_on() == false` e `HudTape.row_numbers(campaign) == [2, 70, 70]`
    - depois chamar `main.open_shop()` e `main.close_shop()`
    - aí sim conferir `campaign.state == "break"`, `hud.logic.banner_t == 6.0` e `paused == false` (o teste é um `SceneTree`, então é `paused`, sem `get_tree()`)
    - os blocos seguintes continuam iguais
  - `test_phases_game.gd`, bloco **Recorde:** depois de **cada** `_close_phase(1, z)` (são 4), chamar `main.open_shop()` e `main.close_shop()` antes da verificação seguinte. O `NOVO RECORDE` agora só aparece no `close_shop`.
- [ ] **Passo 2: Escrever `tools/tests/test_shop_game.gd`.**
  - Monta o `main.tscn` como o `test_phases_game.gd`. Nas esperas, mantém o soldado vivo, com vida cheia a cada quadro.
  - Para "fechar a fase 1": `start_phase(1)`, espere nascer um zumbi `z`, `campaign.phase_kills = 49` e `_on_zombie_killed(z)`. Depois, tire os vivos do caminho.
  - **Verificações:**
    - **Começo (é assim que o jogo fica depois de morrer, porque morrer recarrega a cena):** `shop.money == 0`, `shop.owned == ["rifle"]`, `player.pistol_level == 0`, `shop_open == false` e `_shop_wait < 0`
    - **Fecha a fase:**
      - `campaign.state == "shop"`, `shop.money == 1000` e `shop_reward == 1000`
      - `hud.logic.message == "FASE 1 CONCLUÍDA  +$1.000"`
      - a fita mostra a fase 1 completa: `HudTape.row_numbers(campaign) == [1, 50, 50]` e `hud.logic.banner_on() == false`
      - `shop_open == false` e o jogo não está pausado
    - **Espera:**
      - depois de 1,4 s de quadros, `shop_open == false`
      - mais 0,2 s: `shop_open == true`, o jogo está pausado e `shop_opened` disparou **uma vez**
    - **Esc com a loja aberta:**
      - `Input.action_press("pause")`, 1 quadro e `Input.action_release("pause")`, como no `test_intro.gd`
      - o jogo continua pausado e `shop_open == true`
    - **Comprar** (com `shop.money = 1000`):
      - `shop_buy("shotgun")` é verdadeiro: `player.primary == "shotgun"`, `player.weapon == "shotgun"`, `shop.money == 0` e `shop_changed` disparou
      - um segundo `shop_buy("shotgun")` é falso e o dinheiro continua 0
    - **Equipar:**
      - `shop_equip("rifle")` é verdadeiro e `player.primary == "rifle"`
      - `shop_equip("rifle")` de novo é falso
      - `shop_equip("ak")` é falso (não é sua)
    - **Pistola** (com `shop.money = 800`):
      - `shop_upgrade_pistol()` é verdadeiro, `player.pistol_level == 1` e `shop.money == 0`
      - de novo é falso (o nível 2 só na fase 7)
    - **Fechar:**
      - `close_shop()`: `shop_open == false`, o jogo não está pausado, `campaign.state == "break"`, `campaign.break_t == 6.0`, `hud.logic.banner_t == 6.0`, `hud.logic.message_t == 0.0` e `player.controls_locked == true`
      - poucos quadros depois, sem tecla apertada, `player.controls_locked == false`
    - **Metade rastejando:**
      - feche a fase de novo, com `start_phase(1)` e o resto
      - ponha um `Node3D` falso no grupo `"crawlers"`, filho do `zombies_node`
      - depois de 2,0 s, `shop_open == false`
      - `queue_free()` no falso: em poucos quadros, `shop_open == true`
      - `close_shop()`
    - **Tempo máximo:**
      - feche a fase com um `"crawlers"` falso que nunca sai
      - a loja abre entre 5,0 s e 5,2 s depois
      - `close_shop()` e tire o falso
    - **Esc na espera:**
      - feche a fase e, logo depois, `paused = true` por 3 s de quadros: `shop_open == false`
      - `paused = false`: a loja abre entre 1,4 s e 1,7 s depois; `close_shop()`
    - **Sem loja na fase 7:**
      - `start_phase(7)`, `campaign.phase_kills = 249` e um kill: `campaign.state == "won"`
      - depois de 6 s, `shop_open == false`
    - **Teste pelo `Jogar fase.bat`:**
      - `start_at_shop(4)`: `shop.money == 6000`, `campaign.phase == 4`, `campaign.state == "shop"`, `pending == 0` e `shop_reward == 0`
      - em 2 quadros, `shop_open == true`; `close_shop()`
    - **Morte na espera** (por último, porque o soldado morre):
      - feche a fase e pare de encher a vida
      - `player.take_damage(999.0)`
      - depois de 6 s, `shop_open == false` e `player.dead == true`
- [ ] **Passo 3: Rodar e ver falhar.** Esperado: erro, porque o estado `"shop"` e as funções novas ainda não existem.
- [ ] **Passo 4: Implementar** o que está nas Interfaces.
- [ ] **Passo 5: Rodar** `test_shop_game.gd`, `test_phases_game.gd`, `test_campaign.gd`, `test_shop.gd`, `test_hud_hooks.gd`, `test_intro.gd`, `test_weapon_keys.gd` e `test_hud_screens.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.** `git add scripts/campaign.gd scripts/main.gd scripts/hud.gd scripts/hud/hud_logic.gd tools/tests/test_shop_game.gd tools/tests/test_campaign.gd tools/tests/test_phases_game.gd` e `git commit -m "Loja: espera, abrir e fechar entre as fases, compras no soldado"`

---

### Tarefa 4: Fotos das armas

**Arquivos:**
- Criar: `tools/shop_icons.gd` e `assets/ui/guns/<id>.png` (7 fotos, com os `.import`)
- Modificar: `scripts/shop.gd` (só o `ICON_DIR` e o `icon_path`)
- Teste: `tools/tests/test_shop_icons.gd` (novo)

**Interfaces:**
- Consome: `Weapons.TABLE[id]["model"]`.
- Produz: `const ICON_DIR := "res://assets/ui/guns/"` em `Shop` e `static func icon_path(id: String) -> String` (`ICON_DIR + id + ".png"`).

- [ ] **Passo 1: Escrever `tools/tests/test_shop_icons.gd`.** Para cada `id` da `Weapons.TABLE`:
  - `Shop.icon_path(id)` existe e carrega como `Texture2D`
  - a imagem é mais larga do que alta
  - os 4 cantos são transparentes (alfa < 0,05), porque a foto foi recortada justa
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: falha, porque as fotos ainda não existem.
- [ ] **Passo 3: Escrever `tools/shop_icons.gd`** (`extends SceneTree`, com janela). Uso, no topo do arquivo: `godot --path . -s res://tools/shop_icons.gd`.
  - O Opus já testou este jeito em 17/12; as fotos de prova estão em `C:\Zombie\saidas\loja\armas\`.
  - **Para cada arma da tabela:**
    - uma `SubViewport` de 720×300, com `transparent_bg = true` e MSAA 4×
    - `Environment` com fundo `BG_CLEAR_COLOR` e luz ambiente cinza 0,8
    - uma `DirectionalLight3D` com rotação `(-35, 30, 0)` e energia 1,1
    - o modelo carregado da tabela; se o `AABB` for mais fundo que largo, gire 90° em Y
    - câmera ortogonal olhando o centro do `AABB` de +Z, com `size` que caiba o comprimento e a altura, mais 8% de folga
    - espere 4 quadros, pegue a imagem, recorte com `get_used_rect()` e salve em `Shop.icon_path(id)`
  - **O cano fica para a direita,** como nas fotos de prova. Se alguma sair virada, gire 180° em Y só nela, com uma constante com nome.
- [ ] **Passo 4: Rodar** o `shop_icons.gd`, depois `--headless --import`, e conferir com os olhos: as 7 fotos parecidas com as de prova.
- [ ] **Passo 5: Rodar `test_shop_icons.gd`.** Esperado: `OK`.
- [ ] **Passo 6: Commit.** `git add tools/shop_icons.gd assets/ui/guns tools/tests/test_shop_icons.gd scripts/shop.gd` e `git commit -m "Loja: fotos das armas"`

---

### Tarefa 5: A tela da loja (Vitrine)

**Arquivos:**
- Criar:
  - `scripts/shop/shop_view.gd`: `class_name ShopView extends Control`, a tela, a montagem e o abrir e fechar
  - `scripts/shop/shop_card.gd`: `class_name ShopCard extends PanelContainer`, um cartão
  - `scripts/shop/shop_widgets.gd`: `class_name ShopWidgets extends RefCounted`, as peças que se repetem (botão pintado, barra, fita do título, visto e triângulo)
  - `assets/ui/cinza.gdshader`: a foto em tons de cinza, no cartão apagado
  - `tools/shop_shots.gd`: as prints
- Modificar: `scripts/main.gd` (só criar a tela)
- Teste: `tools/tests/test_shop_view.gd` (novo)

**Interfaces:**
- Consome: `main.shop`, `main.campaign.phase`, `main.player.primary`, `main.player.pistol_level` e `main.shop_reward`; os sinais `shop_opened`, `shop_changed` e `shop_closed`; as ações `shop_buy`, `shop_equip`, `shop_upgrade_pistol` e `close_shop`; os textos de `Shop`; e `Weapons.power`, `max_power`, `max_mag` e `Shop.icon_path`.
- **Produz em `ShopView`:**
  - `func setup(main_node: Node) -> void`: liga os 3 sinais
  - `func build(vs: Vector2) -> void`: põe `size = vs` e monta a tela inteira para aquele tamanho. A tela anterior sai com `queue_free`, **nunca `free`**: o `build` é chamado de dentro do clique de um botão, pelo `shop_changed`, e apagar o botão na hora derruba o jogo.
  - para os testes: `cards: Array[ShopCard]`, `next_button: Button`, `pistol_button: Button` (null quando a pistola mostra só texto), `pistol_action: String` (o texto da ação da pistola), `money_label: Label` e `subtitle_text: String`
  - `process_mode = PROCESS_MODE_ALWAYS` e, aberta, `mouse_filter = MOUSE_FILTER_STOP`
  - **abrir** (`shop_opened`): `build` com o tamanho da tela e `visible = true`
  - **mudou** (`shop_changed`): `build` de novo
  - **fechar** (`shop_closed`): `visible = false`
  - se a janela mudar de tamanho com a loja aberta, monta de novo
- **Produz em `ShopCard`:** `id: String`, `state: String`, `button: Button` e os textos `power_text` e `mag_text`.
- **No `main._ready`:** cria a `ShopView` no mesmo `CanvasLayer` do HUD, depois do HUD (fica por cima), e chama `setup(self)`.

**Como a tela é** (medidas para 1600×900, vezes `HudStyle.scale_for(vs)`; o desenho aprovado está no navegador):
- **Fundo:** o jogo escurecido, a tela inteira.
- **Em cima, à esquerda:**
  - a fita `ARSENAL DO POSTO` em estêncil 34, amarela, girada −1,6° e com as pontas rasgadas, como a fita do HUD
  - embaixo, o subtítulo em label 15; quando tem o `+$X`, ele é uma parte separada, em `SPORE`
- **Em cima, à direita:** `DINHEIRO` (label 12) e, embaixo, o valor (estêncil 36).
- **Cartões:**
  - de `Shop.for_sale(campaign.phase)`, na ordem
  - até 4 numa fileira; com 5 ou 6, duas fileiras de 3, menores
  - **cada cartão, de cima para baixo:**
    - a foto, sobre o fundo areia, centralizada e sem esticar
    - o nome, em estêncil 19
    - `FORÇA`: o número à direita e a barra, `power ÷ max_power`
    - `PENTE`: o número à direita e a barra, `mag ÷ max_mag`
    - o botão
    - a etiqueta `NOVO`, girada +4°, no canto da foto, quando `Shop.is_new`
  - **o botão, pelo `card_state`:**

    | Estado | Aparência | Ao clicar |
    |---|---|---|
    | `"equipped"` | contorno `SPORE` e o visto desenhado; não clica | — |
    | `"equip"` | contorno creme | `main.shop_equip(id)` |
    | `"buy"` | amarelo, com letra `INK` | `main.shop_buy(id)` |
    | `"poor"` | cinza; não clica; o cartão inteiro apagado (foto com `cinza.gdshader`, textos e barras a 45%) | — |

- **Faixa da pistola** (embaixo, à esquerda):
  - a foto, `PISTOLA` e o `pistol_line`
  - 3 quadradinhos, cheios até `pistol_level + 1`
  - a ação pelo `pistol_state`:
    - `"upgrade"`: botão amarelo `MELHORAR $X`, que chama `main.shop_upgrade_pistol()`
    - `"poor"`: botão cinza que não clica
    - `"later"` e `"max"`: só o texto
- **Embaixo, à direita:** o botão `PRÓXIMA FASE`, amarelo e grande, com o triângulo desenhado; chama `main.close_shop()`.
- **Mouse em cima de um botão que clica:** ele fica um pouco mais claro.
- **Todos os botões da loja com `focus_mode = Control.FOCUS_NONE`.** Senão um botão com foco é apertado pelo Enter ou pelo Espaço, e o desenho diz que só o mouse fecha a loja.

- [ ] **Passo 1: Escrever `tools/tests/test_shop_view.gd`.**
  - Monta o `main.tscn` e mantém o soldado vivo.
  - Preparação: `main.start_at_shop(4)` e espere abrir. Depois, `shop.money = 3200`, `shop.owned = ["rifle", "ak"]`, `player.give_primary("ak")`, `player.pistol_level = 1` e `main.shop_changed.emit()`.
  - **Conteúdo:**
    - `view.visible`
    - os `id` dos cartões `== ["rifle", "shotgun", "ak", "bullpup"]`
    - estados `== ["equip", "buy", "equipped", "buy"]`
    - textos dos botões `== ["EQUIPAR", "COMPRAR $1.000", "EQUIPADA", "COMPRAR $3.000"]`
    - `NOVO` só no bullpup
    - `power_text == ["289", "320", "324", "361"]` e `mag_text == ["30", "6", "30", "40"]`
    - `money_label.text == "$3.200"` e `subtitle_text == "PRÓXIMA: FASE 4"`
    - `pistol_button == null` e `pistol_action == "nível 2 chega na loja da fase 7"`
  - **Sem dinheiro:** `shop.money = 2600` e `shop_changed`: o bullpup fica `"poor"`, com o botão `disabled` e o texto `"SEM $ SUFICIENTES"`.
  - **Clique:**
    - `pressed.emit()` no botão da escopeta, com $2600: `player.primary == "shotgun"`, `shop.money == 1600` e, na tela montada de novo, a escopeta fica `"equipped"`
    - **duas vezes seguidas** no botão de comprar do bullpup, com `shop.money = 3000`: o dinheiro termina em 0 (cobrou uma vez só)
  - **Medidas:** `start_at_shop(7)` com `shop.owned` = as 6 principais, para 6 cartões. Para cada tamanho (1600×900, 1280×720 e 2560×1080), chame `view.build(vs)`, espere 2 quadros e confira:
    - todo cartão, a faixa da pistola, o `next_button`, a fita e o dinheiro ficam inteiros dentro de `Rect2(Vector2.ZERO, vs)`
    - nenhum par deles se cruza
    - a fita do título não cruza o dinheiro
  - **Teclado não aperta nada:** todo `Button` dentro da `ShopView` tem `focus_mode == Control.FOCUS_NONE`.
  - **Fechar:** `next_button.pressed.emit()`: `view.visible == false` e `main.shop_open == false`.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque a `ShopView` ainda não existe.
- [ ] **Passo 3: Implementar** os arquivos da tarefa e criar a tela no `main._ready`.
- [ ] **Passo 4: Rodar** `test_shop_view.gd`, `test_shop_game.gd` e `test_hud_layout.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Escrever e rodar `tools/shop_shots.gd`** (com janela, 1600×900, saída em `C:\Zombie\saidas\loja\prints\`). Cada print monta a loja com `start_at_shop` e acerta dinheiro, armas e pistola antes da foto:

  | Print | Loja | Dinheiro | Compradas | Na mão | Pistola |
  |---|---|---|---|---|---|
  | `loja_fase2` | 2 | $1.000 | só a M4 | M4 | nível 0 |
  | `loja_fase4` | 4 | $3.200 | M4 e AK | AK | nível 1 |
  | `loja_fase4_sem_dinheiro` | 4 | $2.600 | M4 e AK | AK | nível 1 |
  | `loja_fase7` | 7 | $4.200 | as 6 | bullpup grande | nível 1 |

  Faça também `loja_fase7_1280`, igual à `loja_fase7`, em 1280×720.
- [ ] **Passo 6: Olhar as prints:** nada cortado nem por cima de outra coisa, acentos certos, e parecido com o desenho aprovado. **Mande as 5 ao Lucas e espere o "ok".** Se ele pedir mudança, ajuste e mande de novo.
- [ ] **Passo 7: Commit.** `git add scripts/shop scripts/main.gd assets/ui/cinza.gdshader tools/shop_shots.gd tools/tests/test_shop_view.gd` (e os `.uid`) e `git commit -m "Loja: tela Vitrine"`

---

### Tarefa 6: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`

- [ ] **Passo 1: `LEIA-ME.md`.**
  - Na Estrutura, acrescente:
    - `scripts/shop.gd` → regras da loja (dinheiro, à venda, comprar, equipar, pistola)
    - `scripts/shop/` → a tela da loja
    - `assets/ui/guns/` → fotos das armas, geradas pelo `tools/shop_icons.gd`
  - Embaixo do `Jogar fase.bat`, acrescente: `A partir da fase 2, o Jogar fase.bat começa na loja, com o dinheiro das fases anteriores.`
- [ ] **Passo 2: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`.
- [ ] **Passo 3: Rodar o `tools/hud_shots.gd`** (1600×900) e conferir que o HUD normal não mudou.
- [ ] **Passo 4: Jogo de verdade, rápido.** Rode o `tools/playtest.gd` do jeito que o topo dele explica e confira que não aparece erro no console.
- [ ] **Passo 5: Commit.** `git add LEIA-ME.md` e `git commit -m "Loja: LEIA-ME"`
- [ ] **Passo 6: Lembrar o Lucas da revisão** (obrigatório, pedido dele). Ainda **não** peça para ele jogar. Diga a ele exatamente isto:
  > Terminei a parte 3 (loja e dinheiro), no ramo `loja-dinheiro`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo loja-dinheiro procurando bugs, seguindo o plano planos/2026-12-17-loja-dinheiro-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.
- **Testes do Lucas:**
  - pelo `Jogar.bat`: passar a fase 1 e ver o aviso do dinheiro, a espera e a loja
  - comprar a escopeta, voltar para a M4 de graça e ir para a fase 2
  - matar o último da fase com granada e ver a metade rastejar até sumir antes da loja abrir
  - pelo `Jogar fase.bat`, abrir as lojas das fases 4 e 7 e testar comprar sem dinheiro, comprar, equipar e melhorar a pistola
  - morrer e conferir que voltou tudo para o começo
  - **sons novos (Tarefa 0b):** gastar toda a munição da M4 e ficar apertando o gatilho (clique seco); fazer o mesmo na pistola (clique de sempre); pegar uma caixinha de munição no chão
  - **som novo da granada (Tarefa 0c):** jogar umas granadas HE e ouvir a explosão nova
- **Perguntas:**
  - O dinheiro está dando certo?
  - Os preços estão bons?
  - A espera antes da loja está boa?
- **Ajustes:**
  - **preços:** só na `Weapons.TABLE`
  - **dinheiro das fases:** só na `Phases.TABLE`
  - depois de mexer em qualquer um dos dois, rode o `test_shop.gd`: ele confere que o dinheiro da campanha continua fechando e que o caminho dos fuzis continua cabendo
  - **espera:** só no `Shop.MIN_WAIT`
  - commit com `git commit -m "Loja: ajuste depois de jogar"`
- **Quando ele aprovar:** a próxima parte é o posto avançado e o dia passando (plano 4): `planos/2026-12-17-posto-dia-plano.md`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-posto-dia-plano.md". A ordem completa está em "Ordem dos planos", no desenho.
