# HUD "Quarentena" — Plano de implementação

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** trocar o HUD provisório por um HUD de "fita de quarentena". Ele tem uma fita rasgada no topo com INFECTADOS e MORTES, munição em anel na mira, fôlego em arco embaixo do soldado, vida em gomos, arma e granadas no canto, e telas de pausa e morte no mesmo estilo.

**Arquitetura:** o `scripts/hud.gd` (`class_name Hud`) continua sendo o HUD e mantém a API pública de hoje. Toda a lógica de tempo e de estado (somar +N, pulsar, recorde, mensagens, troca de arma, lista de teclas, fôlego) vai para `HudLogic`, que não desenha e é testada sem janela. O desenho é dividido por assunto em `scripts/hud/`, no mesmo jeito de `scripts/arena/`, com um arquivo por pedaço da tela e funções `static func draw(hud: Hud)`.

**Tecnologia:** Godot 4.7, GDScript, desenho em `_draw()`. Testes sem janela no padrão `tools/tests/` (estendem `test_base.gd`). Prints com janela no padrão `tools/arena_shots.gd`.

**Desenho (spec):** `planos/2026-12-15-hud-quarentena-design.md`. Leia antes: ele traz o porquê de cada item e as referências visuais.

## Estado atual e como continuar
- **Só comece depois que a abertura estiver pronta.** O plano `planos/2026-12-15-abertura-fungo-plano.md` está sendo executado agora: `tools/tests/test_intro.gd` já existe e o `player.gd` já tem a trava. A abertura e este plano mexem em `hud.gd` e `main.gd`. Confira no `git log` os dois commits "Abertura: ..." antes de começar. Se a abertura ainda não estiver pronta, pare e avise o Lucas.
- Ramo: `verde-zumbis-armas`. Faça os commits nele, com `git add` só dos arquivos de cada tarefa. A pasta `planos/` está fora do git.
- **A letra já foi baixada:** `C:\Zombie\downloads\black-ops-one\arquivos\` tem `BlackOpsOne-Regular.ttf` e `OFL.txt`. Ela já foi conferida: tem todos os acentos (Ê Ç Ã Ô Í Á É Ó Ú À Õ) e os símbolos `· ∞ × / + —`.
- Se a abertura já chama `hud.show_controls()` no `end_intro`, mantenha essa função com o mesmo nome. Ela passa a mandar no `HudLogic` (Tarefa 3).

## Regras gerais
- **Cores** (`HudStyle`, use sempre as constantes):
  - `CREAM #EFE9DC`: normal
  - `YELLOW #E8B923`: quarentena / algo acontecendo
  - `RED #E0433A`: perigo
  - `DARK_RED #9C1C14`: número de INFECTADOS
  - `INK #1D1604`: texto sobre a fita
  - `SPORE #B9C76A`: só os esporos
  - `TIRED Color(0.9, 0.5, 0.3)`: fôlego travado
- **Letras:** `HudStyle.stencil()` (Black Ops One) **só** nos números grandes e títulos: números da fita, número da munição, nome da arma, +N, "NOVO RECORDE", "PAUSADO", "VOCÊ MORREU", teclas da lista e mensagens da faixa. Todo o resto usa `HudStyle.label()` (letra padrão com espaço entre letras), em MAIÚSCULAS.
- **Tamanhos:** os valores em px deste plano são para 1600×900. Multiplique por `HudStyle.scale_for(vs)`. Nada de posição fixa em pixels sem escala.
- **Textos exatos** (copiar letra por letra):
  - Rótulos: `INFECTADOS`, `MORTES`, `VIDA`
  - Recorde: `NOVO RECORDE`, `RECORDE %d · FALTAM %d`, `RECORDE %d · FALTA 1`
  - Mira: `SEM MUNIÇÃO`, `RECARREGANDO`
  - Frase da lista: `CADA INFECTADO MORTO SOLTA ESPOROS: +2`
  - Pausa: `PAUSADO`, `ESC PARA VOLTAR`
  - Morte: `VOCÊ MORREU`, `MÁXIMO DE INFECTADOS`, `MORTES`, `RECORDE`, `ENTER PARA RECOMEÇAR`
- A palavra "zumbi" não aparece em nenhum texto do HUD.
- Não mexer em jogabilidade (dano, munição, horda, armas). O HUD só lê.

## Review Focus
1. **Outras resoluções** (1280×720, 1920×1080, ultrawide 2560×1080): a fita, os cantos e as telas não podem cortar nem sobrepor. Coberto pela Tarefa 4 (`test_hud_layout.gd`) e pelos prints em 1280×720 da Tarefa 6.
2. **Números grandes** (1234 infectados, 1500 mortes): tudo tem que caber na fita. Coberto pelo print `numeros_grandes` (Tarefa 4).
3. **Rajada de mortes** (granada matando 5, M4 matando seguido): um +N só, somando. Coberto pelo `test_hud_logic.gd` (Tarefa 2) e pelo print `topo_mais6`.
4. **Pausa no meio de animação:** as mensagens e o +N não podem andar nem sumir com o jogo pausado. Coberto pelo `test_hud_hooks.gd` (Tarefa 3).
5. **Começo da partida e Enter depois de morrer:** a troca de arma não pode piscar no primeiro quadro, e a lista de teclas não volta depois do Enter. Coberto pelo `test_hud_logic.gd` (Tarefa 2).

---

### Tarefa 1: Letra e estilo

**Arquivos:**
- Criar: `assets/fonts/BlackOpsOne-Regular.ttf`, `assets/fonts/OFL.txt` (copiados do download) e o `.import` que o Godot gerar
- Criar: `scripts/hud/hud_style.gd`
- Modificar: `assets/CREDITS.txt`
- Teste: `tools/tests/test_hud_style.gd`

**Interfaces:**
- Produz `class_name HudStyle extends RefCounted` com:
  - as constantes de cor das Regras gerais e `const FONT_PATH := "res://assets/fonts/BlackOpsOne-Regular.ttf"`
  - `static func stencil() -> Font`: carrega uma vez (cache em `static var`) e põe `fallbacks = [ThemeDB.fallback_font]`. Se o arquivo faltar, dá `push_warning` e devolve `ThemeDB.fallback_font`.
  - `static func label() -> Font`: uma `FontVariation` sobre `ThemeDB.fallback_font` com `spacing_glyph = 2`, também com cache.
  - `static func scale_for(vs: Vector2) -> float`: `clamp(vs.y / 900.0, 0.75, 1.6)`.
  - `static func text(ci: CanvasItem, font: Font, pos: Vector2, t: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void`: sombra preta (60% do alfa) deslocada (2, 2) e depois o texto. É o `_text` de hoje, generalizado.

- [ ] **Passo 1: Escrever `tools/tests/test_hud_style.gd`.** Verificações:
  - `FileAccess.file_exists("res://assets/fonts/BlackOpsOne-Regular.ttf")` e `FileAccess.file_exists("res://assets/fonts/OFL.txt")`
  - `HudStyle.stencil() is FontFile` e `HudStyle.stencil().fallbacks.size() >= 1`
  - Para cada letra de `"VOCÊMUNIÇÃOINFECTADOSMÁXIMORECOMEÇAR·∞×"`: `HudStyle.stencil().has_char(letra.unicode_at(0))`
  - `HudStyle.label() is FontVariation` e `HudStyle.label().spacing_glyph == 2`
  - `HudStyle.scale_for(Vector2(1600, 900)) == 1.0`, `scale_for(Vector2(1280, 720)) == 0.8`, `scale_for(Vector2(3840, 2160)) == 1.6`
  - O texto de `res://assets/CREDITS.txt` contém `Black Ops One` e `OFL`
- [ ] **Passo 2: Rodar e ver falhar.** `godot --headless --path . -s res://tools/tests/test_hud_style.gd` (o executável do Godot é o que `tools/achar-godot.bat` acha). Esperado: erro, porque `HudStyle` ainda não existe.
- [ ] **Passo 3: Copiar a letra e importar.**
  - Copiar os 2 arquivos de `C:\Zombie\downloads\black-ops-one\arquivos\` para `assets/fonts/`.
  - Rodar `godot --headless --path . --import` para gerar o `BlackOpsOne-Regular.ttf.import`, que vai para o git como os outros `.import`.
- [ ] **Passo 4: Implementar `HudStyle`** e acrescentar ao `assets/CREDITS.txt` uma seção nova no fim:
  ```
  Fonte - NAO e CC0 (excecao aceita pelo Lucas em 15/12/2026):
  - assets/fonts/BlackOpsOne-Regular.ttf : "Black Ops One" - The Black-Ops Project Authors - SIL Open Font License 1.1 (OFL) - https://fonts.google.com/specimen/Black+Ops+One - licenca em assets/fonts/OFL.txt
  ```
- [ ] **Passo 5: Rodar e ver passar.** Esperado: `OK: N verificações`.
- [ ] **Passo 6: Commit**
  `git add assets/fonts scripts/hud/hud_style.gd assets/CREDITS.txt tools/tests/test_hud_style.gd` (e os `.uid` novos) e `git commit -m "HUD Quarentena: letra Black Ops One (OFL) e estilo do HUD"`

### Tarefa 2: Lógica do HUD (sem desenho)

**Arquivos:**
- Criar: `scripts/hud/hud_logic.gd`
- Teste: `tools/tests/test_hud_logic.gd`

**Interfaces:**
- Consome: `HudStyle.YELLOW` (cor padrão das mensagens).
- Produz `class_name HudLogic extends RefCounted`:
  - **Constantes:** `POP_TIME := 0.2`, `GAIN_TIME := 0.8`, `GAIN_MERGE := 0.6`, `PULSE_START := 30`, `PULSE_MAX := 90`, `MESSAGE_TIME := 1.8`, `RECORD_NEAR := 10`, `NEW_RECORD_TIME := 2.0`, `WEAPON_FLASH_TIME := 0.6`, `CONTROLS_TIME := 7.0`, `STAMINA_RISE := 0.15`, `STAMINA_HOLD := 1.0`, `STAMINA_FADE := 0.3`, `LOW_AMMO := 5`, `HEALTH_SEGMENTS := 10`
  - `static var controls_seen := false`: sobrevive ao `reload_current_scene`
  - **Leitura pelo desenho:** `pop_t`, `gain: int`, `gain_t`, `spore_seed: int`, `message: String`, `message_color: Color`, `message_t`, `new_record_t`, `weapon_flash_t`, `controls_t`, `stamina_alpha`
  - `func tick(delta: float) -> void`: desconta todos os tempos, sem passar de 0
  - `func on_kill() -> void`:
    - se `gain_t > 0` e a última morte foi há `<= GAIN_MERGE`, faz `gain += 2`; senão `gain = 2`
    - `gain_t = GAIN_TIME`, `pop_t = POP_TIME`
    - `spore_seed = randi()` só quando o +N começa de novo
  - `func pulse(infected: int) -> float`: 0 até `PULSE_START`, 1 a partir de `PULSE_MAX`, linear entre os dois
  - `func show_message(t: String, col: Color = HudStyle.YELLOW, duration: float = MESSAGE_TIME) -> void`: uma por vez, a nova substitui a antiga. O `duration` é para o rádio e o resgate do futuro; hoje todos usam o padrão.
  - `func record_hint(kills: int, best: int) -> String`: com `faltam = best + 1 - kills`, só quando `best > 0` e `1 <= faltam <= RECORD_NEAR`. `faltam == 1` usa "FALTA 1".
  - `func strip_text(kills: int, best: int) -> String`: a mensagem se `message_t > 0`, senão `record_hint`
  - `func update_record(kills: int, best: int) -> void`: uma vez por partida, quando `best > 0` e `kills > best`, faz `new_record_t = NEW_RECORD_TIME`
  - `func update_weapon(w: String) -> void`: pisca (`weapon_flash_t = WEAPON_FLASH_TIME`) só quando muda de uma arma já conhecida. A primeira chamada só guarda a arma.
  - `func start_match() -> void`: se `not controls_seen`, faz `controls_seen = true` e `controls_t = CONTROLS_TIME`
  - `func show_controls() -> void`: `controls_seen = true` e `controls_t = CONTROLS_TIME`
  - `func update_stamina(stamina: float, delta: float) -> void`:
    - abaixo de 100, `stamina_alpha` sobe até 1 em `STAMINA_RISE`
    - cheio, espera `STAMINA_HOLD` e desce até 0 em `STAMINA_FADE`
  - `static func ammo_state(ammo: int, reloading: bool) -> String`:
    - `"reload"` se `reloading`
    - senão `"empty"` se `ammo == 0`
    - senão `"low"` se `ammo <= LOW_AMMO`
    - senão `"ok"`
  - `static func health_fill(health: float, max_health: float) -> Array[float]`: 10 valores de 0 a 1, cada gomo vale `max_health / 10`

- [ ] **Passo 1: Escrever `tools/tests/test_hud_logic.gd`** (sem cena, só `HudLogic.new()`). Use `is_equal_approx` para números quebrados. Verificações:
  - **+N:**
    - `on_kill()` → `gain == 2`, `gain_t == GAIN_TIME`, `pop_t == POP_TIME`
    - mortes seguidas: 3 × (`on_kill()`, `tick(0.1)`) → `gain == 6`
    - fora da janela: novo `HudLogic`, `on_kill()`, `tick(0.7)`, `on_kill()` → `gain == 2`
    - `tick(1.0)` → `gain_t == 0.0` (sem ficar negativo)
  - **Pulsar:** `pulse(29) == 0.0`, `pulse(30) == 0.0`, `pulse(60) ≈ 0.5`, `pulse(90) == 1.0`, `pulse(500) == 1.0`
  - **Mensagens e recorde:**
    - `show_message("+1 GRANADA")` → `strip_text(105, 112) == "+1 GRANADA"`; depois de `tick(1.9)` → `strip_text(105, 112) == "RECORDE 112 · FALTAM 8"`
    - duração própria: `show_message("RÁDIO", HudStyle.CREAM, 4.0)` → `message_t == 4.0` e `message_color == HudStyle.CREAM`
    - `record_hint(102, 112) == ""`
    - `record_hint(103, 112) == "RECORDE 112 · FALTAM 10"`
    - `record_hint(112, 112) == "RECORDE 112 · FALTA 1"`
    - `record_hint(113, 112) == ""`
    - `record_hint(5, 0) == ""`
  - **Novo recorde:**
    - `update_record(112, 112)` → `new_record_t == 0`
    - `update_record(113, 112)` → `new_record_t == NEW_RECORD_TIME`
    - `tick(0.5)`, `update_record(114, 112)` → `new_record_t ≈ 1.5` (não reinicia)
    - novo `HudLogic`, `update_record(5, 0)` → `new_record_t == 0`
  - **Troca de arma:**
    - novo `HudLogic`, `update_weapon("rifle")` → `weapon_flash_t == 0`
    - `update_weapon("rifle")` → `weapon_flash_t == 0`
    - `update_weapon("pistol")` → `weapon_flash_t == WEAPON_FLASH_TIME`
  - **Lista de teclas:**
    - `HudLogic.controls_seen = false`; `a.start_match()` → `a.controls_t == CONTROLS_TIME`
    - `b := HudLogic.new()`, `b.start_match()` → `b.controls_t == 0`
    - `b.show_controls()` → `b.controls_t == CONTROLS_TIME`
  - **Fôlego:**
    - novo `HudLogic`, `update_stamina(100, 0.5)` → `stamina_alpha == 0`
    - `update_stamina(80, 0.2)` → `stamina_alpha == 1`
    - `update_stamina(100, 0.5)` → `== 1` (ainda esperando)
    - `update_stamina(100, 0.6)` → `< 1`
    - `update_stamina(100, 0.5)` → `== 0`
  - **Munição:** `ammo_state(30, false) == "ok"`, `(6, false) == "ok"`, `(5, false) == "low"`, `(1, false) == "low"`, `(0, false) == "empty"`, `(0, true) == "reload"`, `(12, true) == "reload"`
  - **Vida:**
    - `health_fill(100, 100)` tem 10 valores 1.0
    - `health_fill(75, 100)` é 7 × 1.0, depois 0.5, depois 2 × 0.0
    - `health_fill(34, 100)[3] ≈ 0.4`
    - `health_fill(0, 100)` tem 10 valores 0.0
  - No fim, `HudLogic.controls_seen = false`.
- [ ] **Passo 2: Rodar e ver falhar.** `godot --headless --path . -s res://tools/tests/test_hud_logic.gd`. Esperado: erro, porque `HudLogic` ainda não existe.
- [ ] **Passo 3: Implementar `HudLogic`.**
- [ ] **Passo 4: Rodar e ver passar.** Esperado: `OK: N verificações`.
- [ ] **Passo 5: Commit**
  `git add scripts/hud/hud_logic.gd tools/tests/test_hud_logic.gd` (e `.uid`) e `git commit -m "HUD Quarentena: lógica do HUD (+N, recorde, mensagens, fôlego, troca de arma)"`

### Tarefa 3: Ligar a lógica no jogo

**Arquivos:**
- Modificar: `scripts/hud.gd`, `scripts/main.gd`
- Teste: `tools/tests/test_hud_hooks.gd`

**Interfaces:**
- Consome: `HudLogic` (Tarefa 2).
- Produz, em `main.gd`:
  - `func infected_count() -> int`: `alive_count() + pending`
  - `var max_infected := 0`: atualizado todo quadro no `_process` com `max(max_infected, infected_count())`, também durante a abertura e a pausa
  - em `_on_zombie_killed`: chamar `hud.on_kill()` depois de `pending += 2`
- Produz, em `hud.gd`. Mantém `class_name Hud`, `main`, `player`, `flash_hit()`, `flash_hurt()`, `notify(t)` e `show_controls()`, e acrescenta:
  - `var logic := HudLogic.new()`
  - `func on_kill() -> void`: chama `logic.on_kill()`
  - `notify(t)`: chama `logic.show_message(t)`
  - `show_controls()`: chama `logic.show_controls()`
  - `_ready()`: chama `logic.start_match()`
  - `_process(delta)`:
    - com o jogo pausado: só `queue_redraw()`
    - fora da pausa: `logic.tick(delta)`, `logic.update_weapon(player.weapon)`, `logic.update_record(main.kills, main.best)`, `logic.update_stamina(player.stamina, delta)` e `queue_redraw()`
    - os tempos de `flash_hit` e `flash_hurt` continuam onde estão
  - Saem do `hud.gd`: `_msg`, `_msg_t` e `_intro_t`, que viram `logic`. O `_draw` antigo continua funcionando até a Tarefa 4. Troque só a origem dos dados.

- [ ] **Passo 1: Escrever `tools/tests/test_hud_hooks.gd`** (carrega `main.tscn` como o `test_weapon_keys.gd`). Verificações:
  - `main.hud.logic != null`
  - `main.infected_count() == main.alive_count() + main.pending`
  - **Morte de zumbi:**
    - esperar até existir um zumbi no grupo `"zombies"` (limite de 4 s)
    - guardar `k := main.kills` e `p := main.pending` e chamar `main._on_zombie_killed(z)`
    - verificar `main.kills == k + 1`, `main.pending == p + 2` e `main.hud.logic.gain == 2`
  - **Máximo de infectados:** depois de 2 quadros, `main.max_infected >= main.infected_count()`
  - **Mensagem:** `main.hud.notify("+1 GRANADA")` → `main.hud.logic.message == "+1 GRANADA"`
  - **Pausa congela:**
    - `get_tree().paused = true`, guardar `main.hud.logic.message_t`
    - esperar 30 quadros: `message_t` igual ao guardado
    - `paused = false`
  - **Troca de arma:** apertar a tecla `2` e depois a `1` (como no `test_weapon_keys.gd`) → `main.hud.logic.weapon_flash_t > 0`
  - **Lista de teclas:** `main.hud.show_controls()` → `main.hud.logic.controls_t == HudLogic.CONTROLS_TIME`
  - No fim, `HudLogic.controls_seen = false` e `main.queue_free()`.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: FALHAS ou erro (`logic` e `infected_count` ainda não existem).
- [ ] **Passo 3: Implementar** as mudanças das Interfaces.
- [ ] **Passo 4: Rodar e ver passar.** Rodar também `test_intro.gd`, `test_weapon_keys.gd` e `test_hud_logic.gd`, que devem continuar `OK`.
- [ ] **Passo 5: Commit**
  `git add scripts/hud.gd scripts/main.gd tools/tests/test_hud_hooks.gd` e `git commit -m "HUD Quarentena: HUD usa a lógica nova; jogo avisa mortes e guarda máximo de infectados"`

### Tarefa 4: Topo (fita rasgada, +N com esporos e faixa de mensagens)

**Arquivos:**
- Criar: `scripts/hud/hud_tape.gd`, `tools/hud_shots.gd`
- Modificar: `scripts/hud.gd` (o `_draw` chama `HudTape.draw(self)`; saem o placar antigo, a frase do +2, o "RECORDE" do canto e a mensagem do meio da tela)
- Teste: `tools/tests/test_hud_layout.gd`

**Interfaces:**
- Consome: `HudStyle`, `HudLogic`, `main.infected_count()`, `main.kills`, `main.best`.
- Produz `class_name HudTape extends RefCounted`:
  - `static func tape_rect(vs: Vector2) -> Rect2`: centralizado, largura `vs.x * 0.42`, topo `14 * s`, altura `46 * s` (`s = HudStyle.scale_for(vs)`). Sem a rotação.
  - `static func draw(hud: Hud) -> void`
- Produz `tools/hud_shots.gd` (`extends SceneTree`, uso `godot --path . -s res://tools/hud_shots.gd -- <pasta>`, precisa de janela). Ele monta o `main.tscn` como o `arena_shots.gd`, com `main.pending = 0`, e tem uma função `_shot(name: String)` que espera ~5 quadros e salva `<pasta>/hud_<name>.png`. Para pôr a mira num lugar, use `root.warp_mouse(Vector2(1070, 420))`. As Tarefas 5 e 6 acrescentam prints nele.

**Como desenhar (valores em 1600×900):**
- **Fita:**
  - polígono amarelo em volta do `tape_rect`, girado -1,5° no centro dele (`draw_set_transform`)
  - nas duas pontas, 6 dentes de serra com cerca de ±4 px de fundo
  - linha tracejada `INK` (2 px) logo dentro da borda de cima e da de baixo
- **Conteúdo da fita** (centralizado, em linha):
  - `INFECTADOS` (label 12, `INK` 75%)
  - número `%03d` (estêncil 30, `DARK_RED`). Escala `1 + 0.25 * (pop_t / POP_TIME)`. Com `pulse(n) > 0`, oscila a escala (±8%) e a cor até `RED`, mais rápido quanto maior o `pulse` (de 1 a 3 batidas/s).
  - `//` (estêncil 14, `INK` 50%)
  - `MORTES` (label 12)
  - número `%03d` (estêncil 18, `INK`)
- **Com `new_record_t > 0`:** a fita mostra só `NOVO RECORDE` (estêncil 24, `INK`).
- **+N:**
  - com `gain_t > 0`, `"+%d" % gain` (estêncil 22, `RED`), centralizado, começando 18 px abaixo da fita
  - sobe 30 px ao longo de `GAIN_TIME` e some nos últimos 0,3 s
  - 5 esporos (`SPORE`, raio 2,5) com posições e direções sorteadas de `spore_seed` (`RandomNumberGenerator` com essa seed). Eles se afastam até 40 px e somem junto.
- **Faixa de mensagens:**
  - centralizada, 52 px abaixo da fita
  - `logic.strip_text(main.kills, main.best)`: com `message_t > 0`, a mensagem em estêncil 16 na `message_color`; senão, o `record_hint` em label 12 `CREAM` 70%
  - vazia não desenha nada

- [ ] **Passo 1: Escrever `tools/tests/test_hud_layout.gd`.** Verificações para `vs` em `(1600, 900)`, `(1280, 720)` e `(2560, 1080)`:
  - `HudTape.tape_rect(vs).get_center().x ≈ vs.x / 2`
  - `size.x ≈ vs.x * 0.42`
  - `position.y >= 0`
  - `end.y < vs.y * 0.12`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `HudTape` ainda não existe.
- [ ] **Passo 3: Implementar `HudTape`** e trocar o topo no `hud.gd`.
- [ ] **Passo 4: Rodar e ver passar** (e os testes das Tarefas 1 a 3).
- [ ] **Passo 5: Prints do topo** em `hud_shots.gd`:
  - `topo_normal`: `pending = 40`, `kills = 23`
  - `topo_mais6`: 3 × `hud.on_kill()`, foto 0,15 s depois
  - `topo_recorde`: `best = 20`, `kills = 21`
  - `topo_perto_recorde`: `best = 112`, `kills = 105`
  - `topo_mensagem`: `hud.notify("+30 MUNIÇÃO M4")`
  - `numeros_grandes`: `pending = 1234`, `kills = 1500`
- [ ] **Passo 6: Olhar os prints.** Conferir que:
  - a fita é rasgada, torta e só no centro
  - os acentos aparecem certos
  - os números grandes cabem
  - o +6 tem esporos
  - a mensagem fica embaixo da fita e não no meio da tela

  Compare com o desenho `tiro_zombie_hud_quarentena_revisado` descrito no spec.
- [ ] **Passo 7: Commit**
  `git add scripts/hud/hud_tape.gd scripts/hud.gd tools/hud_shots.gd tools/tests/test_hud_layout.gd` e `git commit -m "HUD Quarentena: fita rasgada com INFECTADOS, +N com esporos e faixa de mensagens"`

### Tarefa 5: Mira, fôlego, vida e arma

**Arquivos:**
- Criar: `scripts/hud/hud_aim.gd`, `scripts/hud/hud_corners.gd`
- Modificar: `scripts/hud.gd` (o `_draw` chama `HudAim.draw(self)` e `HudCorners.draw(self)`; saem a mira, a vida, a stamina e a caixa de arma antigas; a vinheta de dano fica), `tools/hud_shots.gd`
- Teste: os prints (o comportamento já está testado na Tarefa 2)

**Interfaces:**
- Consome: `HudStyle`, `HudLogic.ammo_state`, `HudLogic.health_fill`, `logic.stamina_alpha`, `logic.weapon_flash_t`, `player.*`, `main.cam`.
- Produz `class_name HudAim extends RefCounted` e `class_name HudCorners extends RefCounted`, cada um com `static func draw(hud: Hud) -> void`.

**Como desenhar (valores em 1600×900):**
- **Anel da mira** (na posição do mouse): raio 22, linha de 3, fundo branco 13%.
  - `"ok"`: arco `CREAM` com fração `ammo / mag`, começando no topo (-90°) e indo no sentido horário.
  - `"low"`: o mesmo arco em `RED`.
  - `"empty"`: só o fundo; o número treme ±2 px e aparece `SEM MUNIÇÃO` (label 12, `RED`) 40 px abaixo.
  - `"reload"`: arco `YELLOW` com fração `reload_progress()` e `RECARREGANDO` (label 12, `YELLOW`) 40 px abaixo.
  - O número da munição fica em estêncil 15, 32 px à direita e centrado na altura do anel, em `CREAM` ou `RED`. Não aparece em `"reload"`.
  - Os 4 tracinhos e o X de acerto continuam como hoje (escalados).
  - Com `state` `"sprint"` ou `"slide"`, tudo da mira fica com alfa 0,3.
- **Arco do fôlego:**
  - centro em `main.cam.unproject_position(player.global_position)`, raio 24, de 30° a 150° (a metade de baixo), linha de 3
  - fundo branco 13% e preenchimento `stamina / 100` em `YELLOW` (ou `TIRED` com `player._sprint_lock`)
  - tudo multiplicado por `logic.stamina_alpha`
- **Vida** (canto inferior esquerdo, x = 3,5% da largura, base a 6% da altura):
  - `VIDA` (label 12, `YELLOW`) e, embaixo, 10 gomos em paralelogramo (18×12, inclinação de -20°, espaço de 4)
  - o gomo cheio tem a cor `CREAM`, ou `RED` com vida < 35
  - o gomo parcial é preenchido proporcionalmente; o vazio é branco 13%
- **Arma** (canto inferior direito, alinhada à direita, mesma margem):
  - o nome (`Player.WEAPONS[weapon]["name"]`, estêncil 20, `YELLOW`) e a reserva ao lado (estêncil 15, `CREAM` 65%, `∞` quando `reserve < 0`)
  - com `weapon_flash_t > 0`, o nome cresce até 1,4× e clareia, voltando ao normal em `WEAPON_FLASH_TIME`
  - embaixo, `player.grenades` ícones de granada `YELLOW`: círculo de raio 6 mais uma alavanca (retângulo 3×6) em cima; 0 granadas não desenha nada

- [ ] **Passo 1: Implementar `HudAim` e `HudCorners`** e trocar no `hud.gd`.
- [ ] **Passo 2: Rodar todos os testes `test_hud_*`, `test_intro.gd` e `test_weapon_keys.gd`.** Esperado: todos `OK`.
- [ ] **Passo 3: Prints** em `hud_shots.gd`. Mira em `(1070, 420)`; para mudar o pente, mexa em `player.ammo[player.weapon]`.
  - `mira_cheia`
  - `mira_acabando` (4 balas)
  - `mira_zerada` (0)
  - `recarregando`: 10 balas, `player._start_reload()`, foto 0,5 s depois
  - `correndo`: `Input.action_press("sprint")` e `Input.action_press("move_right")` por 0,5 s
  - `vida_baixa`: `health = 25`, `stamina = 40`
  - `troca_arma`: `player._switch("pistol")`, foto 0,1 s depois
- [ ] **Passo 4: Olhar os prints.** Conferir que:
  - o anel é legível em cima do chão
  - o arco fica embaixo dos pés do soldado (não na cabeça nem longe)
  - os gomos estão inclinados
  - as granadas parecem granadas
  - na pistola aparece `∞`

  Ajustar os números se precisar.
- [ ] **Passo 5: Commit**
  `git add scripts/hud/hud_aim.gd scripts/hud/hud_corners.gd scripts/hud.gd tools/hud_shots.gd` e `git commit -m "HUD Quarentena: munição em anel na mira, fôlego embaixo do soldado, vida em gomos, arma e granadas"`

### Tarefa 6: Telas (lista de teclas, pausa e morte) e aprovação do Lucas

**Arquivos:**
- Criar: `scripts/hud/hud_screens.gd`
- Modificar: `scripts/hud.gd` (saem as telas antigas), `tools/hud_shots.gd`, `LEIA-ME.md`
- Teste: `tools/tests/test_hud_screens.gd`

**Interfaces:**
- Consome: `HudStyle`, `logic.controls_t`, `main.max_infected`, `main.kills`, `main.best`, `player.dead`, `get_tree().paused`.
- Produz `class_name HudScreens extends RefCounted` com:
  - `const SPORE_LINE := "CADA INFECTADO MORTO SOLTA ESPOROS: +2"`
  - `const CONTROLS := [["WASD", "MOVER"], ["MOUSE", "MIRAR"], ["BOTÃO ESQ", "ATIRAR"], ["SHIFT", "CORRER (ARMA PRA CIMA, NÃO ATIRA)"], ["C / CTRL / ESPAÇO", "DESLIZAR (CORRENDO)"], ["R", "RECARREGAR"], ["1 / 2", "PISTOLA / M4"], ["G / BOTÃO DIR", "GRANADA"], ["ESC", "PAUSA"]]`
  - `static func death_lines(max_infected: int, kills: int, best: int) -> Array[String]`: devolve `["MÁXIMO DE INFECTADOS  %d", "MORTES  %d", "RECORDE  %d"]` com os números
  - `static func draw(hud: Hud) -> void`

**Como desenhar:**
- **Lista de teclas** (com `controls_t > 0`, sem pausa e sem morte):
  - à esquerda, a partir de (24, 110)
  - primeira linha `SPORE_LINE` (estêncil 16, `YELLOW`)
  - depois cada tecla em estêncil 15 `YELLOW` e a descrição em label 13 `CREAM`, numa coluna alinhada
  - some no último 1 s
- **Pausa:** fundo preto 50%, `PAUSADO` (estêncil 44, `CREAM`) no centro, `ESC PARA VOLTAR` (label 14, `CREAM` 70%) embaixo e a lista de teclas centralizada embaixo disso, sempre.
- **Morte:**
  - fundo preto 55% e `VOCÊ MORREU` (estêncil 54, `RED`)
  - as 3 linhas de `death_lines`: nome em label 16 `CREAM`, número em estêncil 22 `YELLOW`
  - `ENTER PARA RECOMEÇAR` (label 14, `CREAM` 70%)
  - O recorde mostrado é o `main.best` já atualizado pelo `_on_player_died`.

- [ ] **Passo 1: Escrever `tools/tests/test_hud_screens.gd`.** Verificações:
  - `HudScreens.SPORE_LINE == "CADA INFECTADO MORTO SOLTA ESPOROS: +2"`
  - `HudScreens.CONTROLS.size() == 9`
  - nenhum texto de `CONTROLS`, `SPORE_LINE` ou `death_lines(1, 2, 3)` contém `"ZUMBI"`
  - `death_lines(87, 41, 112) == ["MÁXIMO DE INFECTADOS  87", "MORTES  41", "RECORDE  112"]`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `HudScreens` ainda não existe.
- [ ] **Passo 3: Implementar `HudScreens`** e trocar no `hud.gd`. Depois disso, o `hud.gd` só tem a vinheta de dano, o `_process` e a ordem dos `draw`: fita, mira, cantos, telas.
- [ ] **Passo 4: Rodar todos os testes** (`test_hud_*`, `test_intro.gd`, `test_weapon_keys.gd`, `test_base.gd`). Esperado: todos `OK`.
- [ ] **Passo 5: Prints**:
  - `teclas`: `hud.show_controls()`
  - `pausa`: `get_tree().paused = true`
  - `morte`: `player.take_damage(999)`, foto 1 s depois

  Depois rodar o `hud_shots.gd` inteiro de novo também com `--resolution 1280x720`, numa pasta separada.
- [ ] **Passo 6: Olhar todos os prints** (as duas resoluções). Conferir que nada corta, nada se sobrepõe e os acentos estão certos. Mandar ao Lucas os principais: `topo_normal`, `topo_mais6`, `mira_acabando`, `recarregando`, `vida_baixa`, `teclas`, `morte`.
- [ ] **Passo 7: Lucas joga.** Pedir para ele jogar pelo `Jogar.bat` e conferir:
  - se a abertura existir, a lista de teclas aparece uma vez no fim dela
  - se o HUD parece chamativo sem poluir
  - morrer, apertar Enter e ver que a lista não volta

  Ajustar o que ele pedir.
- [ ] **Passo 8: `LEIA-ME.md`.** Na lista de arquivos, trocar a linha do `hud.gd` para: `scripts/hud.gd` + `scripts/hud/` → HUD "quarentena": `hud_style.gd` (cores e letra), `hud_logic.gd` (tempos e estados), `hud_tape.gd` (fita do topo), `hud_aim.gd` (mira e fôlego), `hud_corners.gd` (vida e arma), `hud_screens.gd` (teclas, pausa, morte).
- [ ] **Passo 9: Commit**
  `git add scripts/hud/hud_screens.gd scripts/hud.gd tools/hud_shots.gd tools/tests/test_hud_screens.gd LEIA-ME.md` e `git commit -m "HUD Quarentena: lista de teclas, pausa e morte no estilo novo"`
