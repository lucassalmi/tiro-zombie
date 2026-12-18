# Fases — Plano de implementação (plano 1 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** trocar a horda infinita por uma campanha de 7 fases. Cada fase tem um total fixo de infectados que saem no ritmo do +2, a fita mostra "FASE 2 // INFECTADOS 036/070", há uma pausa de 6 s entre as fases, o recorde passa a ser a fase mais longe e, ao matar o último da fase 7, aparece uma tela de vitória provisória.

**Arquitetura:**
- A tabela das fases (`Phases`) e a lógica da campanha (`Campaign`) ficam em arquivos novos. A `Campaign` guarda a fase, as kills, quantos já foram chamados, a pausa e o tempo; não tem cena e é testada sem janela, no mesmo jeito do `HudLogic`.
- O `main.gd` só liga os eventos da `Campaign` ao mundo: fila da horda, munição, recorde e tela.
- O zumbi ganha `setup_phase()`.
- O HUD lê `main.campaign`.

**Tecnologia:** Godot 4.7, GDScript.
- Testes sem janela no padrão `tools/tests/` (estendem `test_base.gd`). Rodar com `godot --headless --path . -s res://tools/tests/<teste>.gd`; o executável é o que `tools/achar-godot.bat` acha.
- Prints com janela pelo `tools/hud_shots.gd`.

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`. Leia antes, principalmente "A conta do +2".

## Estado atual e como continuar
- **17/12:** as Tarefas 0 a 6 estão prontas no ramo `campanha-fases` (até `e3bbbb4`), e o Opus já revisou. **Falta só a Tarefa 7** (as duas correções da revisão). Comece por ela, no mesmo ramo.
- O ramo `campanha-fases` já existe e tem tudo até a Tarefa 6: **não crie o ramo de novo e não troque para o `main`**. Faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge no `main` nem push sem o Lucas pedir.
- (Como foi o começo: o ramo saiu do `main` em `a102968`, e o primeiro commit, na Tarefa 0, guardou este plano e o desenho.)
- Nenhum download é necessário.
- Entre a Tarefa 4 e a Tarefa 5, o `tools/hud_shots.gd` fica quebrado, porque ainda usa `main.best` e `main.max_infected`. Ele só é consertado e rodado na Tarefa 5.
- Rode também os testes existentes que cada tarefa cita. Eles precisam continuar `OK`.
- **Ao terminar (pedido do Lucas):** o último passo (Tarefa 6, Passo 6, e agora também Tarefa 7, Passo 7) é lembrar o Lucas de chamar o Opus para revisar o ramo e procurar bugs. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Tabela das fases** (copiar exatamente para `Phases.TABLE`):

  | n | goal | start | runner | run_bonus | walk_bonus | hp | alive |
  |---|---|---|---|---|---|---|---|
  | 1 | 50 | 2 | 0.0 | 0.0 | 0.0 | 100.0 | 40 |
  | 2 | 70 | 4 | 0.3 | 0.1 | 0.1 | 110.0 | 50 |
  | 3 | 100 | 4 | 0.4 | 0.2 | 0.15 | 120.0 | 60 |
  | 4 | 120 | 6 | 0.5 | 0.3 | 0.25 | 130.0 | 70 |
  | 5 | 170 | 8 | 0.6 | 0.4 | 0.3 | 140.0 | 80 |
  | 6 | 200 | 10 | 0.7 | 0.5 | 0.4 | 150.0 | 90 |
  | 7 | 250 | 12 | 0.8 | 0.6 | 0.5 | 160.0 | 90 |

  O que cada coluna quer dizer:
  - `goal`: total de infectados da fase
  - `start`: quantos são chamados quando a fase começa (sempre **par**, porque todo `goal` é par; assim o +2 fecha certinho no total)
  - `runner`: chance de nascer corredor
  - `run_bonus` e `walk_bonus`: somam na velocidade sorteada de hoje (corredor de 3,3 a 4,3; andador de 1,5 a 2,2)
  - `hp`: vida
  - `alive`: máximo de vivos ao mesmo tempo (o resto espera na fila)
- **A conta do +2:**
  - `campaign.called` = quantos da fase já foram chamados (vivos + fila + mortos)
  - quando a fase começa, a fila recebe `campaign.take(start)`
  - a cada kill, a fila recebe `campaign.take(2)`
  - `take(n)` nunca passa do `goal`: quando o total já foi chamado, devolve 0
  - assim a fase acaba exatamente quando o jogador mata o último chamado; **nenhum infectado afunda, some ou morre sozinho**
- **Tempos:**
  - `Campaign.BREAK_TIME := 6.0`: pausa entre as fases
  - `Main.START_BANNER_TIME := 3.0`: "FASE N" no começo da partida
  - `Player.PHASE_HEAL := 30.0`: vida extra na pausa
- **Recorde:**
  - Fica em `user://recorde_fase.txt`, um número inteiro: 0 = nenhum, 1 a 7 = fase alcançada, 8 = zerou.
  - O antigo `user://recorde.txt` deixa de ser lido e de ser escrito.
  - Só é gravado quando `main.record_enabled` é verdadeiro: o jogo foi aberto normalmente (o `main` é a cena atual) **e sem `--fase`**. Quem abre pelo `Jogar fase.bat` e digita 1 também não grava.
- **Textos exatos** (copiar letra por letra; `%d` e `%s` são os números):
  - Fita: rótulos `FASE %d` e `INFECTADOS`; números `%03d` (kills da fase) e `/%03d` (total da fase); faixa grande `FASE %d`
  - Faixa de mensagens: `META %d · COMEÇA EM %d`, `RECORDE FASE %d · FALTAM %d`, `RECORDE FASE %d · FALTA 1`, `NOVO RECORDE`
  - Nome do recorde: `—` (nenhum), `FASE %d`, `RESGATADO` (zerou)
  - Morte: `VOCÊ MORREU`; embaixo `FASE %d · FALTAVAM %d INFECTADOS` (2 ou mais) ou `FASE %d · FALTAVA 1 INFECTADO`; linhas `MORTES  %d`, `TEMPO  %s`, `RECORDE  %s`; `ENTER PARA RECOMEÇAR`
  - Vitória: `VOCÊ SOBREVIVEU`; linhas `MORTES  %d`, `TEMPO  %s`; `ENTER PARA JOGAR DE NOVO`
  - Tempo: `%d:%02d` (minutos:segundos; os minutos podem passar de 59)
  - Entre o nome e o valor das linhas de morte e de vitória vão **dois espaços**. O desenho separa os dois com `rsplit("  ", true, 1)`.
  - Sai da tela: o número `+%d` embaixo da fita (a nuvenzinha de esporos fica) e `MÁXIMO DE INFECTADOS`.
- A palavra "zumbi" não aparece em nenhum texto do HUD.
- Fora deste plano: armas, dano, granada, drops, sons, luz e arte. Nada disso muda.

## Review Focus
1. **O +2 fecha certinho e a arena não esvazia antes da hora:** em todas as 7 fases, enquanto falta matar alguém, sempre existe alguém vivo ou na fila; cada chamada antes do total traz 2 (nunca 1); no último kill não sobra ninguém. Coberto pela Tarefa 1 (`test_campaign.gd`, simulação de cada fase) e pela Tarefa 4 (`test_phases_game.gd`, fim do total).
2. **Granada matando os últimos de uma vez:** a fase fecha uma vez só e mortes a mais, se houver, não contam para a fase seguinte. Coberto pela Tarefa 1 (`test_campaign.gd`, rajada) e pela Tarefa 4 (`test_phases_game.gd`, morte na pausa).
3. **Esc durante a pausa entre fases:** o tempo da pausa congela com o jogo pausado e a fase seguinte não começa antes. Coberto pela Tarefa 4 (`test_phases_game.gd`, pausa congela `break_t`).
4. **Recorde:** na primeira vez que o jogo abre não existe arquivo e o recorde é 0. Um `recorde_fase.txt` com lixo (ex.: "57") não vira "fase 57". `Jogar fase.bat` e os testes nunca gravam recorde. Coberto pela Tarefa 4 (`test_phases_game.gd`, recorde).
5. **A fita cabe:** "FASE 7 // INFECTADOS 250/250" cabe dentro da fita em 1600×900, 1280×720 e 2560×1080. Coberto pela Tarefa 3 (`HudTape.row_width` em `test_hud_layout.gd`).

---

### Tarefa 0: Ramo e planos

- [ ] **Passo 1:** `git checkout main`, depois `git checkout -b campanha-fases`.
- [ ] **Passo 2: Commit dos planos.**
  `git add planos/2026-12-16-campanha-fases-design.md planos/2026-12-16-fases-plano.md` e `git commit -m "Planos: campanha em fases (desenho) e plano 1 (fases)"`

---

### Tarefa 1: Tabela das fases e lógica da campanha

**Arquivos:**
- Criar: `scripts/phases.gd`, `scripts/campaign.gd`
- Teste: `tools/tests/test_campaign.gd`

**Interfaces:**
- Produz `class_name Phases extends RefCounted`:
  - `const TABLE: Array[Dictionary]`: as 7 linhas da tabela das Regras gerais, com as chaves `"goal"`, `"start"`, `"runner"`, `"run_bonus"`, `"walk_bonus"`, `"hp"` e `"alive"`
  - `static func count() -> int`: devolve 7
  - `static func get_phase(n: int) -> Dictionary`: `TABLE[clampi(n, 1, count()) - 1]`
  - `static func total_goal() -> int`: soma dos totais (960)
- Produz `class_name Campaign extends RefCounted`:
  - `const BREAK_TIME := 6.0`
  - `var phase := 1`, `var phase_kills := 0`, `var called := 0`, `var state := "fight"` (`"fight"` | `"break"` | `"won"`), `var break_t := 0.0`, `var time := 0.0`
  - `func start(n: int) -> void`: `phase = clampi(n, 1, Phases.count())`, zera `phase_kills`, `called` e `break_t`, `state = "fight"`
  - `func goal() -> int`, `func stats() -> Dictionary` (a linha de `Phases` da fase atual), `func remaining() -> int` (`maxi(0, goal() - phase_kills)`)
  - `func take(n: int) -> int`: `k = clampi(goal() - called, 0, n)`, `called += k` e devolve `k`
  - `func on_kill() -> String`:
    - fora de `"fight"`, devolve `""` e não muda nada
    - em `"fight"`, soma 1 em `phase_kills`; se não fechou o total, devolve `"kill"`
    - se fechou o total da fase 7: `state = "won"` e devolve `"won"`
    - se fechou o total de outra fase: `phase += 1`, `phase_kills = 0`, `called = 0`, `state = "break"`, `break_t = BREAK_TIME` e devolve `"phase_done"`
  - `func tick(delta: float) -> String`:
    - fora de `"won"`, soma `delta` em `time`
    - em `"break"`, desconta `delta` de `break_t`; quando chegar a ≤ 0: `break_t = 0`, `state = "fight"` e devolve `"fight"`
    - nos outros casos devolve `""`

- [ ] **Passo 1: Escrever `tools/tests/test_campaign.gd`.** Verificações:
  - **Tabela:**
    - `Phases.count() == 7` e `Phases.total_goal() == 960`
    - totais `== [50, 70, 100, 120, 170, 200, 250]`
    - início `== [2, 4, 4, 6, 8, 10, 12]`
    - em todas as fases, `(goal - start) % 2 == 0`
    - corredores `== [0.0, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]`
    - vida `== [100.0, 110.0, 120.0, 130.0, 140.0, 150.0, 160.0]`
    - vivos `== [40, 50, 60, 70, 80, 90, 90]`, e todos `<= 90`
    - `Phases.get_phase(0) == Phases.get_phase(1)` e `Phases.get_phase(99) == Phases.get_phase(7)`
  - **`take`:** numa `Campaign.new()`, `take(2) == 2` e `called == 2`; com `called = 49`, `take(2) == 1`; depois disso, `take(2) == 0`
  - **Simulação de cada fase** (n de 1 a 7):
    - `c.start(n)`, `g = c.goal()`, `line = c.take(c.stats()["start"])`
    - repetir enquanto `c.state == "fight"`:
      - conferir `line > 0` (a arena nunca fica vazia antes da hora); se falhar, sair do laço
      - `line -= 1` e `ev = c.on_kill()`
      - se `ev == "kill"`: `got = c.take(2)`, conferir `got == 2 or got == 0` e somar `got` em `line`
    - no fim: `line == 0`, o total chamado na fase foi `g`, e `ev == "won"` se `n == 7`, senão `"phase_done"`
  - **Pausa:**
    - `Campaign.new()` com 49 `on_kill()` que devolvem `"kill"`; a 50ª devolve `"phase_done"`
    - então `phase == 2`, `phase_kills == 0`, `called == 0`, `state == "break"`, `break_t == 6.0` e `goal() == 70`
  - **Rajada:** logo depois do `"phase_done"`, mais 2 `on_kill()` devolvem `""` e `phase_kills` continua 0
  - **Fim da pausa:** `tick(5.9)` devolve `""` e o estado continua `"break"`; `tick(0.2)` devolve `"fight"`, `state == "fight"` e `break_t == 0.0`
  - **Tempo:** `time` soma os ticks em `"fight"` e em `"break"`; depois dos ticks acima, fica perto de 6,1
  - **Vitória:** `start(7)` e 249 kills; a última delas devolve `"kill"`; a 250ª devolve `"won"` e `state == "won"`; outro `on_kill()` devolve `""`; `tick(5.0)` devolve `""` e `time` não muda
  - **Limites de `start`:** `start(0)` dá `phase == 1`; `start(9)` dá `phase == 7`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `Phases` e `Campaign` ainda não existem.
- [ ] **Passo 3: Implementar** `scripts/phases.gd` e `scripts/campaign.gd`.
- [ ] **Passo 4: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 5: Commit.** `git add scripts/phases.gd scripts/campaign.gd tools/tests/test_campaign.gd` (e os `.uid` que o Godot criar) e `git commit -m "Fases: tabela das 7 fases e lógica da campanha (total fixo, +2 como ritmo)"`

---

### Tarefa 2: Zumbi com a força da fase

**Arquivos:**
- Modificar: `scripts/zombie.gd`
- Teste: `tools/tests/test_zombie_phase.gd` (novo). Rodar também `test_zombie_new.gd`, `test_zombie_crawler.gd` e `test_arena_navigation.gd`.

**Interfaces:**
- Consome: as chaves de `Phases.TABLE` (Tarefa 1).
- Produz em `Zombie`:
  - `func setup_phase(p_main: Node, p_target: Player, stats: Dictionary) -> void`: sorteia na **mesma ordem de hoje**:
    - primeiro, `randf() < stats["runner"]`
    - depois, a velocidade: `randf_range(3.3, 4.3) + stats["run_bonus"]` para o corredor, `randf_range(1.5, 2.2) + stats["walk_bonus"]` para o andador
    - `hp = stats["hp"]` e, no fim, `_pick_look()`
  - `func setup(p_main, p_target, difficulty: float)` continua existindo, porque os testes e as ferramentas usam. Ela monta `{"runner": clampf(0.35 + d * 0.02, 0.35, 0.8), "run_bonus": minf(d * 0.02, 0.6), "walk_bonus": minf(d * 0.015, 0.5), "hp": 100.0 + minf(d * 1.5, 60.0)}` e chama `setup_phase`. O `test_zombie_new.gd` (d) continua passando sem mudar nada.

- [ ] **Passo 1: Escrever `tools/tests/test_zombie_phase.gd`.** Monta o `main.tscn` como os outros testes (`main.pending = 0`). Verificações:
  - **Fase 1** (`Phases.get_phase(1)`): 200 zumbis com `setup_phase`, nenhum corredor e todos com `hp == 100.0`
  - **Fase 7:** 400 zumbis, entre 70% e 90% de corredores; velocidade dos corredores entre 3,9 e 4,9; dos andadores entre 2,0 e 2,7; todos com `hp == 160.0`
  - Use `free()` em cada um.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `setup_phase` não existe.
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Rodar** `test_zombie_phase.gd`, `test_zombie_new.gd` (com `--fixed-fps 60`, como diz o topo dele), `test_zombie_crawler.gd` e `test_arena_navigation.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add scripts/zombie.gd tools/tests/test_zombie_phase.gd` e `git commit -m "Fases: zumbi nasce com a força da fase"`

---

### Tarefa 3: Funções do HUD para as fases (sem ligar ainda)

Esta tarefa só **acrescenta** funções. As antigas (`update_record`, `record_hint`, `strip_text`, `new_record_t` e `death_lines`) continuam lá até a Tarefa 5, para o jogo não quebrar no meio do caminho.

**Arquivos:**
- Modificar: `scripts/hud/hud_logic.gd`, `scripts/hud/hud_screens.gd`, `scripts/hud/hud_tape.gd`
- Teste: `tools/tests/test_hud_logic.gd`, `tools/tests/test_hud_screens.gd`, `tools/tests/test_hud_layout.gd` (acrescentar verificações)

**Interfaces:**
- Produz em `HudLogic`:
  - `var banner_t := 0.0` e `func show_banner(duration: float) -> void` (põe `banner_t = duration`); o `tick` desconta `banner_t` até 0, como os outros tempos
  - `static func record_label(best: int) -> String`: devolve `"—"` se `best <= 0`, `"FASE %d" % best` de 1 a 7, e `"RESGATADO"` se `best >= 8`
  - `func phase_hint(phase: int, remaining: int, best: int) -> String`:
    - devolve `""` se `best <= 0`, se `best > 7`, se `phase != best` ou se `remaining` estiver fora de 1 a `RECORD_NEAR`
    - com `remaining == 1`, devolve `"RECORDE FASE %d · FALTA 1"`
    - nos outros casos, `"RECORDE FASE %d · FALTAM %d"`
  - `func phase_strip(phase: int, remaining: int, goal: int, best: int, break_left: float) -> String`:
    - se houver mensagem (`message_t > 0`), devolve a mensagem
    - senão, com `break_left > 0`, devolve `"META %d · COMEÇA EM %d" % [goal, ceili(break_left)]`
    - senão, devolve `phase_hint(...)`
- Produz em `HudScreens`:
  - `static func time_text(sec: float) -> String`: `"%d:%02d"`
  - `static func death_subtitle(phase: int, remaining: int) -> String`: com `remaining == 1`, devolve `"FASE %d · FALTAVA 1 INFECTADO"`; senão, `"FASE %d · FALTAVAM %d INFECTADOS"`
  - `static func phase_death_lines(kills: int, time: float, best: int) -> Array[String]`: `["MORTES  %d", "TEMPO  %s", "RECORDE  %s"]`, com `time_text` e `HudLogic.record_label`
  - `static func victory_lines(kills: int, time: float) -> Array[String]`: `["MORTES  %d", "TEMPO  %s"]`
- Produz em `HudTape`:
  - `static func row_width(vs: Vector2, phase: int, phase_kills: int, goal: int) -> float`: a largura da linha nova da fita, que a Tarefa 5 desenha com estas medidas (os valores são para 1600×900, vezes `s`):
    - rótulo `FASE %d` (label 12)
    - espaço de 10
    - `//` (estêncil 14)
    - espaço de 10
    - rótulo `INFECTADOS` (label 12)
    - espaço de 10
    - `%03d` (estêncil 30)
    - espaço de 2
    - `/%03d` (estêncil 18)

- [ ] **Passo 1: Acrescentar as verificações** nos três testes:
  - `test_hud_logic.gd`:
    - `show_banner(3.0)` e `tick(1.0)` deixam `banner_t` perto de 2,0; um `tick(5.0)` depois disso deixa `banner_t == 0.0`
    - `record_label(0) == "—"`, `record_label(4) == "FASE 4"`, `record_label(8) == "RESGATADO"`
    - `phase_hint(3, 8, 3) == "RECORDE FASE 3 · FALTAM 8"` e `phase_hint(3, 1, 3) == "RECORDE FASE 3 · FALTA 1"`
    - `phase_hint(3, 11, 3) == ""`, `phase_hint(2, 5, 3) == ""`, `phase_hint(1, 5, 0) == ""` e `phase_hint(7, 5, 8) == ""`
    - num `HudLogic` novo, `phase_strip(2, 70, 70, 0, 2.4) == "META 70 · COMEÇA EM 3"`
    - depois de `show_message("NOVO RECORDE")`, o mesmo `phase_strip` devolve `"NOVO RECORDE"`
    - `phase_strip(3, 8, 100, 3, 0.0) == "RECORDE FASE 3 · FALTAM 8"`
  - `test_hud_screens.gd`:
    - `time_text(0.0) == "0:00"`, `time_text(61.9) == "1:01"` e `time_text(3725.0) == "62:05"`
    - `death_subtitle(3, 12) == "FASE 3 · FALTAVAM 12 INFECTADOS"`, `death_subtitle(3, 1) == "FASE 3 · FALTAVA 1 INFECTADO"` e `death_subtitle(2, 70) == "FASE 2 · FALTAVAM 70 INFECTADOS"`
    - `phase_death_lines(157, 754.0, 4) == ["MORTES  157", "TEMPO  12:34", "RECORDE  FASE 4"]`
    - `victory_lines(960, 1500.0) == ["MORTES  960", "TEMPO  25:00"]`
    - nenhum texto novo contém `"ZUMBI"`
  - `test_hud_layout.gd`: para cada uma das 3 resoluções, `HudTape.row_width(vs, 7, 250, 250) <= HudTape.tape_rect(vs).size.x - 28.0 * HudStyle.scale_for(vs)`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro nas funções que ainda não existem.
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Rodar** `test_hud_logic.gd`, `test_hud_screens.gd`, `test_hud_layout.gd` e `test_hud_style.gd`. Esperado: todos `OK`. Se o `row_width` não couber, diminua só o tamanho do `/%03d` até caber, e anote no commit.
- [ ] **Passo 5: Commit.** `git add scripts/hud/hud_logic.gd scripts/hud/hud_screens.gd scripts/hud/hud_tape.gd tools/tests/test_hud_logic.gd tools/tests/test_hud_screens.gd tools/tests/test_hud_layout.gd` e `git commit -m "Fases: funções do HUD (faixa FASE, meta, recorde por fase, telas)"`

---

### Tarefa 4: Fases no jogo

**Arquivos:**
- Modificar: `scripts/main.gd`, `scripts/player.gd`, `scripts/hud.gd` (o `_process` e a função nova), `scripts/hud/hud_tape.gd` (só a faixa de mensagens), `scripts/hud/hud_screens.gd` (só a tela de morte), `tools/stress_test.gd`, `tools/tests/test_hud_hooks.gd`, `tools/tests/test_intro.gd`
- Teste: `tools/tests/test_phases_game.gd` (novo)

**Interfaces:**
- Consome: `Campaign` e `Phases` (Tarefa 1), `Zombie.setup_phase` (Tarefa 2), `HudLogic.show_banner`, `HudLogic.phase_strip`, `HudScreens.death_subtitle` e `HudScreens.phase_death_lines` (Tarefa 3).
- Produz em `Player`:
  - `const PHASE_HEAL := 30.0`
  - `func refill_for_phase() -> void`:
    - enche o pente de cada arma de `WEAPONS` (`ammo[w] = WEAPONS[w]["mag"]`)
    - enche a reserva de cada arma que não é infinita (`max_reserve[w] >= 0`)
    - cancela uma recarga em andamento (`_reload_t = 0.0`)
    - `health = minf(max_health, health + PHASE_HEAL)`
    - granadas não mudam
- Produz em `Hud`: `func show_phase_banner(duration: float) -> void`, que chama `logic.show_banner(duration)`.
- Produz em `main.gd`:
  - `var campaign := Campaign.new()`
  - `var best_phase := 0`: o recorde lido do arquivo no `_ready`; **não muda durante a partida**
  - `var record_enabled := false`
  - `var dev_run := false`: verdadeiro quando o jogo foi aberto pelo `Jogar fase.bat` (o plano das armas usa isto para a tecla de teste)
  - `var best_path := BEST_PATH`, com `const BEST_PATH := "user://recorde_fase.txt"`; os testes trocam o caminho
  - `const START_BANNER_TIME := 3.0`
  - `static func parse_phase_arg(args: PackedStringArray) -> int`: procura `--fase=N`; se achar um número válido, devolve `clampi(N, 1, Phases.count())`, senão 1
  - `static func has_phase_arg(args: PackedStringArray) -> bool`: verdadeiro se algum argumento começa com `--fase=` (mesmo com número inválido)
  - `func start_phase(n: int) -> void`:
    - tira os zumbis vivos (`remove_from_group("zombies")` e `queue_free()`; isso só acontece quando ferramentas e testes trocam de fase)
    - `campaign.start(n)`, `pending = campaign.take(campaign.stats()["start"])` e `_spawn_cd = 1.5`
    - `hud.show_phase_banner(START_BANNER_TIME)` e grava o recorde
  - `func record_now() -> int`: `best_phase` se `record_enabled` for falso; `Phases.count() + 1` se ganhou; senão `maxi(best_phase, campaign.phase)`
  - `func _load_best() -> void`: lê `best_path` para `best_phase` (arquivo ausente, texto que não é número ou valor acima de 8 = 0)
  - `func _save_record(v: int) -> void`: só se `record_enabled` e se `v` for maior que o número que já está em `best_path`; escreve `str(v)`
  - **Sai:** `var best`, o `_load_best` antigo, a gravação do recorde no `_on_player_died` (que agora só deixa o mouse visível) e `var max_infected` (com a linha do `_process` que atualizava ele)

**Como o `main.gd` funciona agora:**
- **`_ready`:**
  - chama `_load_best()`
  - depois de criar o HUD, **só se** o `main` for a cena atual: `args = OS.get_cmdline_user_args()`, `n = parse_phase_arg(args)` e `dev_run = has_phase_arg(args)`; se não for a cena atual, `n = 1` e `dev_run = false`
  - `record_enabled = (é a cena atual) and not dev_run`
  - se `dev_run`, `intro_done = true` (pula a abertura, mesmo na fase 1) e `HudLogic.controls_seen = true`
  - no `Jogar fase.bat`, morrer e apertar Enter recomeça na mesma fase escolhida (o argumento continua lá); isso é de propósito, para testar
  - chama `start_phase(n)` **antes** do `should_play_intro()`
- **`end_intro`:** também chama `hud.show_phase_banner(START_BANNER_TIME)`.
- **`_on_zombie_killed`:** `kills += 1`, depois `match campaign.on_kill()`:
  - `"kill"`: `pending += campaign.take(2)`, `hud.on_kill()` e os drops de hoje
  - `"phase_done"`: `_begin_break()`
  - `"won"`: `_win()`
  - `""`: nada (o total de MORTES já subiu)
- **`_begin_break()`:**
  - `pending = 0` e `player.refill_for_phase()`
  - `hud.show_phase_banner(Campaign.BREAK_TIME)`
  - se `record_enabled and best_phase > 0 and campaign.phase == best_phase + 1`, chama `hud.notify("NOVO RECORDE")`
  - `_save_record(campaign.phase)`
- **`_win()`:** `pending = 0`, `_save_record(Phases.count() + 1)`, `player.controls_locked = true` e mouse visível.
- **`_process`:**
  - Enter recomeça também quando `campaign.state == "won"`
  - o Esc não pausa depois de ganhar
  - logo depois do `if in_intro: return`, **se o soldado não estiver morto**: se `campaign.tick(delta) == "fight"`, então `pending = campaign.take(campaign.stats()["start"])` e `_spawn_cd = 0.5`
  - só nasce zumbi com `campaign.state == "fight"` e `alive_count() < mini(MAX_ALIVE, campaign.stats()["alive"])`
  - `_spawn_zombie` chama `z.setup_phase(self, player, campaign.stats())`
  - `infected_count()` continua existindo
- **Ligar o HUD:**
  - o `hud.gd` para de chamar `logic.update_record`
  - a faixa de mensagens do `hud_tape.gd` passa a usar `logic.phase_strip(c.phase, c.remaining(), c.goal(), main.best_phase, c.break_t if c.state == "break" else 0.0)`, com `c = main.campaign`
- **Tela de morte** (`hud_screens.gd`):
  - `VOCÊ MORREU` continua igual
  - logo abaixo, `death_subtitle(c.phase, c.remaining())` em estêncil 22 `YELLOW`, centralizado, a 40 px do título
  - depois as linhas de `phase_death_lines(main.kills, c.time, main.record_now())`, no desenho de linhas de hoje, começando 40 px mais para baixo do que hoje
  - `ENTER PARA RECOMEÇAR` continua igual
- **`tools/stress_test.gd`:** antes de `main.pending = 90`, chamar `main.start_phase(7)`. A fase 7 deixa 90 vivos.
- **Testes que mudam:**
  - `test_hud_hooks.gd`: sai a verificação do `max_infected`. "Morte põe +2 na fila" continua valendo, porque a fase 1 ainda tem gente para chamar.
  - `test_intro.gd`: "a fila não anda durante a abertura" passa a esperar `main.pending == 2`.

- [ ] **Passo 1: Escrever `tools/tests/test_phases_game.gd`.**
  - Monta o `main.tscn` como o `test_hud_hooks.gd`. Antes do `add_child`, apaga `user://teste_recorde_fase.txt` se existir.
  - Nas esperas, mantém o soldado vivo (vida cheia a cada quadro, como faz o `test_zombie_new.gd`).
  - Verificações:
    - **Argumento** (o script do main é `load("res://scripts/main.gd")`; passe sempre um `PackedStringArray`): `["--fase=4"]` dá 4, `[]` dá 1, `["--fase=x"]` dá 1, `["--fase=99"]` dá 7 e `["saida.txt"]` dá 1
    - **Argumento presente:** `has_phase_arg(["--fase=1"])` e `has_phase_arg(["--fase=x"])` são verdadeiros; `has_phase_arg([])` e `has_phase_arg(["saida.txt"])` são falsos
    - **Começo:** `campaign.phase == 1`, `campaign.state == "fight"`, `campaign.called == 2`, `main.infected_count() == 2`, `record_enabled == false` e `dev_run == false` (o `main` não é a cena atual)
    - **`start_phase(2)`:** `pending == 4`, `campaign.called == 4`, `alive_count() == 0` no mesmo quadro e `hud.logic.banner_t == 3.0`
    - **Kill chama +2:**
      - espere nascer um zumbi `z`
      - `_on_zombie_killed(z)`: `kills` sobe 1, `pending` sobe 2, `campaign.phase_kills == 1` e `campaign.called == 6`
    - **Fim do total:** `campaign.called = 70` e `_on_zombie_killed(z)`; `pending` não muda (o `take` devolve 0)
    - **Fechar a fase:**
      - prepare: `player.ammo["rifle"] = 3`, `player.health = 50.0` e `campaign.phase_kills = 69`
      - `_on_zombie_killed(z)`
      - confira:
        - `campaign.phase == 3`, `campaign.state == "break"` e `pending == 0`
        - `player.ammo["rifle"] == 30`, `player.reserve["rifle"] == player.max_reserve["rifle"]` e `player.health` perto de 80
        - `hud.logic.banner_t == 6.0`
      - depois tire os zumbis vivos do caminho (`remove_from_group` e `queue_free`)
    - **Morte durante a pausa:** outra chamada de `_on_zombie_killed(z)` soma 1 em `main.kills`, mas `pending` continua 0 e `campaign.phase_kills` continua 0
    - **A pausa congela:** `get_tree().paused = true` por 30 quadros; `campaign.break_t` não muda; depois `paused = false`
    - **Fim da pausa:** depois de 6,2 s de quadros, `campaign.state == "fight"` e `campaign.called == 4` (o início da fase 3)
    - **Teto de vivos:** `start_phase(1)`, `pending = 100`, esperar 8 s, e então `alive_count() <= 40`
    - **Vitória:** `start_phase(7)`, esperar nascer um zumbi `z`, `campaign.phase_kills = 249` e `_on_zombie_killed(z)`; então `campaign.state == "won"`, `player.controls_locked == true` e `pending == 0`
    - **Recorde:**
      - `main.best_path = "user://teste_recorde_fase.txt"`, `main.record_enabled = true`, `main.best_phase = 0` e `start_phase(1)`
      - feche a fase 1 (`campaign.phase_kills = 49` e um `_on_zombie_killed`): o arquivo tem `"2"`
      - escreva `"57"` no arquivo e chame `main._load_best()`: `best_phase == 0`
      - `record_now()` depois de ganhar `== 8`
      - no fim, apague o arquivo de teste
    - **Recorde desligado:** apague o arquivo de teste; com `record_enabled = false`, fechar uma fase não cria o arquivo
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `campaign` e `start_phase` ainda não existem no `main`.
- [ ] **Passo 3: Implementar** tudo o que está listado nos Arquivos desta tarefa.
- [ ] **Passo 4: Rodar** `test_phases_game.gd`, `test_hud_hooks.gd`, `test_intro.gd` (o texto da abertura ainda é o antigo; ele muda na Tarefa 6), `test_weapon_keys.gd`, `test_zombie_new.gd`, `test_campaign.gd`, `test_zombie_phase.gd` e `test_hud_screens.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Jogo de verdade, rápido.** Rode o `tools/playtest.gd` do jeito que o topo dele explica e confira na saída que os zumbis nascem e morrem sem erro no console.
- [ ] **Passo 6: Commit.** `git add scripts/main.gd scripts/player.gd scripts/hud.gd scripts/hud/hud_tape.gd scripts/hud/hud_screens.gd tools/stress_test.gd tools/tests/test_phases_game.gd tools/tests/test_hud_hooks.gd tools/tests/test_intro.gd` e `git commit -m "Fases: campanha de 7 fases no jogo (total fixo, pausa, força por fase, recorde por fase)"`

---

### Tarefa 5: Fita nova, tela de vitória e limpeza do HUD

**Arquivos:**
- Modificar: `scripts/hud/hud_tape.gd`, `scripts/hud/hud_screens.gd`, `scripts/hud/hud_logic.gd`, `tools/hud_shots.gd`
- Teste: `tools/tests/test_hud_logic.gd`, `tools/tests/test_hud_screens.gd`

**O que muda na tela:**
- **Fita, linha normal:** `FASE 2 // INFECTADOS 036/070`, desenhada com as medidas do `row_width` e centralizada por ele.
  - Rótulos em label 12, `INK` 75%; `//` em `INK` 50%.
  - `%03d` são as kills da fase (`c.phase_kills`), em estêncil 30 `DARK_RED`, com o pulo na kill de hoje.
  - `/%03d` é o total da fase (`c.goal()`), em estêncil 18 `INK`.
- **Pulsar:** o número pulsa por `logic.pulse(main.alive_count())`, com os mesmos limites de 30 a 90.
- **Faixa grande:** onde hoje aparece "NOVO RECORDE", passa a aparecer `FASE %d` (`c.phase`) enquanto `logic.banner_t > 0`. Usa estêncil `roundi(30.0 * s)` em `INK`, centralizado, na mesma linha de base.
- **Embaixo da fita:** sai o texto `+%d`; a nuvenzinha de esporos continua do mesmo jeito.
- **Tela de vitória** (`c.state == "won"`; no `HudScreens.draw`, vem depois da morte e antes da pausa):
  - mesmo desenho da tela de morte, sem a linha do meio
  - título `VOCÊ SOBREVIVEU` em estêncil 54, `YELLOW`
  - linhas de `victory_lines(main.kills, c.time)`
  - rodapé `ENTER PARA JOGAR DE NOVO`
- **Limpeza:**
  - apagar de `HudLogic`: `new_record_t`, `NEW_RECORD_TIME`, `_record_done`, `update_record`, `record_hint` e `strip_text`
  - apagar de `HudScreens`: `death_lines`
  - apagar dos testes as verificações dessas funções

- [ ] **Passo 1: Ajustar os testes.**
  - Tirar as verificações das funções apagadas.
  - No `test_hud_screens.gd`, a checagem de "sem ZUMBI" usa `death_subtitle`, `phase_death_lines` e `victory_lines`.
  - Acrescentar: `not ("new_record_t" in HudLogic.new())`.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: falha na checagem do `new_record_t`.
- [ ] **Passo 3: Implementar o desenho e a limpeza.**
- [ ] **Passo 4: Rodar todos os testes** `test_hud_*`, `test_phases_game.gd` e `test_intro.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Prints.** No `tools/hud_shots.gd`:
  - Trocar todo `main.best` por `main.best_phase` (no topo do arquivo, `main.best_phase = 0`) e tirar as linhas do `max_infected`.
  - Prints do topo:
    - `topo_normal`: `main.start_phase(2)`, `campaign.phase_kills = 36` e `main.pending = 30`
    - `topo_fase`: `main.hud.show_phase_banner(3.0)`
    - `faixa_contagem`: `campaign.state = "break"` e `campaign.break_t = 2.4`
    - `faixa_novo_recorde`: o mesmo de `faixa_contagem`, mais `hud.notify("NOVO RECORDE")`
    - `topo_perto_recorde`: `best_phase = 3`, fase 3 com 92 kills
    - `numeros_grandes`: fase 7 com `250/250` e `pending = 90`
  - Saem `topo_recorde` e `topo_mais6`. No lugar do `topo_mais6` entra `topo_esporos`: 3 `hud.on_kill()`, foto depois de 9 quadros.
  - Morte: fase 3 com 88 kills (faltavam 12) e `kills = 157`.
  - Novo print `vitoria`: `main.start_phase(7)`, depois `campaign.state = "won"`, `main.kills = 960` e `campaign.time = 1500.0`.
  - Rodar em 1600×900 e de novo com `--resolution 1280x720`, em pastas separadas.
- [ ] **Passo 6: Olhar todos os prints.** Nada pode cortar ou se sobrepor, e os acentos precisam estar certos. Mandar ao Lucas `topo_normal`, `topo_fase`, `faixa_contagem`, `morte` e `vitoria`.
- [ ] **Passo 7: Commit.** `git add scripts/hud/hud_tape.gd scripts/hud/hud_screens.gd scripts/hud/hud_logic.gd tools/hud_shots.gd tools/tests/test_hud_logic.gd tools/tests/test_hud_screens.gd` e `git commit -m "Fases: fita FASE // INFECTADOS 036/070, tela de vitória, sai o recorde de mortes"`

---

### Tarefa 6: Jogar a partir de uma fase, texto da abertura e o Lucas joga

**Arquivos:**
- Criar: `Jogar fase.bat`
- Modificar: `scripts/intro.gd` (uma linha do bloco 1), `tools/tests/test_intro.gd` (o texto esperado), `LEIA-ME.md`

- [ ] **Passo 1: `Jogar fase.bat`**, no mesmo jeito do `Jogar.bat`:
  ```
  @echo off
  setlocal
  call "%~dp0tools\achar-godot.bat"
  if errorlevel 1 exit /b 1
  set /p FASE=Comecar em qual fase (1 a 7)? 
  start "" "%GODOT_EXE%" --path "%~dp0." -- --fase=%FASE%
  ```
- [ ] **Passo 2: Texto da abertura.** No bloco 1, a segunda linha passa a ser exatamente `Seu posto avançado da quarentena caiu, e você está sozinho.`. Atualize a mesma linha no `test_intro.gd` e rode o teste. Esperado: `OK`.
- [ ] **Passo 3: `LEIA-ME.md`.**
  - A frase do topo vira: `Campanha de 7 fases: cada fase tem um total de infectados, e **cada um que você mata chama mais 2** até o total da fase sair. Morreu, volta para a fase 1.`
  - Embaixo do "Como jogar", acrescente: `Para testar uma fase direto: clique duas vezes em \`Jogar fase.bat\` e digite o número (não conta para o recorde).`
  - Na Estrutura, acrescente: `scripts/phases.gd` → tabela das 7 fases (total, força e quantos vivos); `scripts/campaign.gd` → andamento da campanha (fase atual, +2 até o total, pausa entre fases, vitória).
  - Na linha do `scripts/main.gd`, troque "horda (+2 por morte)" por "horda (fases e +2 por morte)".
- [ ] **Passo 4: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add "Jogar fase.bat" scripts/intro.gd tools/tests/test_intro.gd LEIA-ME.md` e `git commit -m "Fases: Jogar fase.bat, abertura fala em posto avançado, LEIA-ME"`
- [ ] **Passo 6: Lembrar o Lucas da revisão** (obrigatório, pedido dele). Ainda **não** peça para ele jogar. Diga a ele exatamente isto:
  > Terminei a parte 1 (fases), no ramo `campanha-fases`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo campanha-fases procurando bugs, seguindo o plano planos/2026-12-16-fases-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge no `main` nem push.

---

### Tarefa 7: Correções da revisão do Opus (a fita mostra 050/050; sem aviso de recorde no `Jogar fase.bat`)

O Opus revisou as Tarefas 0 a 6 em 17/12 e achou dois problemas:
1. No último kill, a fase já vira na hora. A fita vai de "049/050" direto para "FASE 2" e "000/070", e o "050/050" nunca aparece. Esse último kill também não faz o número pular nem solta esporos.
2. Pelo `Jogar fase.bat`, a faixa mostra "RECORDE FASE N · FALTAM X", mas essa partida não grava recorde.

O Lucas escolheu a **opção 1**. A pausa continua com 6 s:
- no último kill, o número pula para 050/050, com os esporos, e fica 2 s na fita
- nos 4 s seguintes, a fita mostra "FASE 2"

**Desenho:** a seção **"Fim de fase na fita"** do `planos/2026-12-16-campanha-fases-design.md`. Nenhum texto da tela muda; as Regras gerais continuam valendo.

**Arquivos:**
- Modificar: `scripts/campaign.gd`, `scripts/hud/hud_logic.gd`, `scripts/hud.gd`, `scripts/hud/hud_tape.gd`, `scripts/main.gd` e `tools/hud_shots.gd`
- Teste: `tools/tests/test_campaign.gd`, `tools/tests/test_hud_logic.gd` e `tools/tests/test_phases_game.gd` (acrescentar e acertar verificações)

**Interfaces:**
- Produz em `Campaign`:
  - `var done_phase := 0`: a fase que acabou de fechar (0 = nenhuma). A fita mostra essa fase completa até a fase seguinte começar.
  - `on_kill`, ao fechar as fases 1 a 6: `done_phase = phase` **antes** do `phase += 1`. No `"won"`, não muda.
  - `start(n)` zera o `done_phase`
  - `tick` zera o `done_phase` no mesmo instante em que devolve `"fight"`
- Produz em `HudLogic`:
  - `var banner_wait := 0.0`: quanto falta para a faixa "FASE N" aparecer
  - `func show_banner(duration: float, wait: float = 0.0) -> void`: põe `banner_t = duration` e `banner_wait = wait`. Sem o segundo número, a faixa aparece na hora, como hoje; e uma faixa sem espera cancela uma espera que estava contando.
  - `tick`:
    - enquanto `banner_wait > 0`, desconta só dele (até 0), e o `banner_t` fica parado
    - com `banner_wait == 0`, desconta o `banner_t` como hoje
  - `func banner_on() -> bool`: `banner_wait <= 0.0 and banner_t > 0.0`
- Produz em `Hud`: `func show_phase_banner(duration: float, wait: float = 0.0) -> void`, que chama `logic.show_banner(duration, wait)`
- Produz em `HudTape`:
  - `static func row_numbers(camp: Campaign) -> Array[int]`: os três números da linha da fita, `[fase, kills, total]`
    - com `camp.done_phase > 0` e `camp.state != "fight"`: `[camp.done_phase, g, g]`, em que `g` é o `"goal"` de `Phases.get_phase(camp.done_phase)`
    - nos outros casos: `[camp.phase, camp.phase_kills, camp.goal()]`
  - no `draw`:
    - a faixa grande usa `logic.banner_on()` no lugar de `logic.banner_t > 0.0`; o texto continua `"FASE %d" % camp.phase`
    - a linha normal desenha os números de `row_numbers(camp)`, e o `row_width` e a centralização usam esses mesmos números
    - a faixa de mensagens passa `main.hint_best()` no lugar de `main.best_phase`
- Produz em `main.gd`:
  - `const DONE_SHOW_TIME := 2.0`: quanto tempo a fita mostra a fase completa antes da faixa "FASE N"
  - `func hint_best() -> int`: devolve 0 com `dev_run` e `best_phase` nos outros casos. É o recorde que o aviso "RECORDE FASE N · FALTAM X" usa.
  - `_on_zombie_killed`:
    - guarda `var ev := campaign.on_kill()`
    - se `ev != ""`, chama `hud.on_kill()`: o pulo do número e os esporos valem em todo kill que conta, inclusive o último da fase e o da vitória
    - depois vem o mesmo `match` de hoje, sem o `hud.on_kill()` dentro do `"kill"`
    - o `kills += 1` e o `if player.dead: return` continuam como hoje, nessa ordem, antes do `var ev := campaign.on_kill()`
  - `_begin_break`: a faixa passa a ser `hud.show_phase_banner(Campaign.BREAK_TIME - DONE_SHOW_TIME, DONE_SHOW_TIME)`. O resto não muda.

**Foco da revisão da Tarefa 7:**
1. **Esc nos 2 s do 050/050:** a espera da faixa congela junto com a pausa entre fases. Coberto pelo bloco "A pausa congela" do `test_phases_game.gd`.
2. **Uma faixa nova no meio da espera:** o `start_phase` mostra "FASE N" na hora, mesmo com uma espera contando. Coberto pelo `test_hud_logic.gd`.
3. **A fase seguinte começa:** a fita volta para a fase nova zerada ("000/100"), e o `done_phase` vai a 0. Coberto pelo bloco "Fim da pausa" do `test_phases_game.gd`.
4. **A vitória:** o último kill da fase 7 faz o número pular, e a fita fica em 250/250. Coberto pelo bloco "Vitória" do `test_phases_game.gd`.
5. **O plano 3 (loja):** durante a espera antes da loja, o estado é `"shop"`. O `done_phase` continua valendo e a fita mostra a fase completa. O plano 3 já confere isso.

- [ ] **Passo 1: Acrescentar e acertar as verificações.**
  - `test_campaign.gd`:
    - `Campaign.new()` começa com `done_phase == 0`
    - bloco **Pausa**: depois do `"phase_done"` da fase 1, `done_phase == 1`; depois do `tick(5.9)`, continua 1; quando o `tick(0.2)` devolve `"fight"`, `done_phase == 0`
    - bloco **Vitória**: depois do `"won"`, `done_phase == 0`
    - bloco **Limites**: com `c.done_phase = 2`, um `c.start(3)` deixa `done_phase == 0`
  - `test_hud_logic.gd`, junto do `show_banner` de hoje:
    - depois de `show_banner(3.0)`: `banner_on() == true`
    - num `HudLogic` novo, `show_banner(4.0, 2.0)`: `banner_on() == false`
    - `tick(1.0)`: `banner_wait` perto de 1,0, `banner_t == 4.0` e `banner_on() == false`
    - `tick(1.5)`: `banner_wait == 0.0`, `banner_t == 4.0` e `banner_on() == true`
    - `tick(4.0)`: `banner_t == 0.0` e `banner_on() == false`
    - num `HudLogic` novo, `show_banner(4.0, 2.0)` e logo depois `show_banner(3.0)`: `banner_on() == true` e `banner_wait == 0.0`
  - `test_phases_game.gd`:
    - `_test_break`:
      - logo antes do `_close_phase(2, z)`, ponha `main.hud.logic.pop_t = 0.0`
      - troque o `check(main.hud.logic.banner_t == 6.0, ...)` por: `banner_t == 4.0`, `banner_wait == 2.0` e `banner_on() == false`
      - acrescente: `c.done_phase == 2`, `HudTape.row_numbers(c) == [2, g2, g2]` (a fita mostra a fase 2 completa) e `main.hud.logic.pop_t > 0.0` (o último kill faz o número pular)
      - no bloco **A pausa congela**: guarde `main.hud.logic.banner_wait` e `main.hud.logic.banner_t` antes de pausar; depois dos 30 quadros pausados, os dois continuam iguais (além do `break_t`, que já é conferido)
      - depois do `_frames(300)`: `main.hud.logic.banner_on() == true`
      - depois do `_frames(72)`: `c.done_phase == 0` e `HudTape.row_numbers(c) == [3, 0, g3]`
    - `_test_cap_and_victory`: logo antes do `_close_phase(7, z)`, ponha `main.hud.logic.pop_t = 0.0`; depois dele, `main.hud.logic.pop_t > 0.0` e `HudTape.row_numbers(c) == [7, g7, g7]`
    - os totais vêm da tabela, para o teste continuar valendo se o Lucas mudar a tabela depois de jogar: `g2`, `g3` e `g7` são o `"goal"` de `Phases.get_phase(2)`, `get_phase(3)` e `get_phase(7)` (hoje 70, 100 e 250)
    - função nova `_test_hint_best()`, chamada logo depois do `_test_record()`:
      - `main.best_phase = 3` e `main.dev_run = true`: `main.hint_best() == 0`
      - `main.dev_run = false`: `main.hint_best() == 3`
      - no fim, `main.best_phase = 0`
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `done_phase`, `banner_on`, `row_numbers` e `hint_best` ainda não existem.
- [ ] **Passo 3: Implementar** o que está nas Interfaces.
- [ ] **Passo 4: Rodar todos os testes de `tools/tests/`** (o `test_phases_game.gd` e o `test_zombie_new.gd` com `--fixed-fps 60`). Esperado: todos `OK`.
- [ ] **Passo 5: Prints.**
  - No `tools/hud_shots.gd`, logo depois do `await _shot("faixa_novo_recorde")`, faça um print novo, `fita_fase_fechada`:
    - `camp.done_phase = 1`, `camp.break_t = 5.5`, `hud.logic.banner_t = 0.0` e `hud.logic.message_t = 0.0`. O `break_t = 5.5` é o começo da pausa, a única hora em que o jogo mostra o 050/050.
    - a fase 2 e o estado `"break"` já estão valendo ali; o `main.start_phase(3)` que vem logo depois zera tudo de novo
    - esperado: "FASE 1 // INFECTADOS 050/050" na fita e "META 70 · COMEÇA EM 6" embaixo
  - Rode em 1600×900 e com `--resolution 1280x720`, como na Tarefa 5, e olhe os prints. Nada pode cortar ou se sobrepor.
  - Mande ao Lucas o `fita_fase_fechada`.
- [ ] **Passo 6: Commit.** `git add scripts/campaign.gd scripts/hud/hud_logic.gd scripts/hud.gd scripts/hud/hud_tape.gd scripts/main.gd tools/hud_shots.gd tools/tests/test_campaign.gd tools/tests/test_hud_logic.gd tools/tests/test_phases_game.gd planos/2026-12-16-fases-plano.md` e `git commit -m "Fases: a fita mostra a fase completa (050/050) antes da faixa FASE; sem aviso de recorde no Jogar fase.bat"`
  - O desenho (`planos/2026-12-16-campanha-fases-design.md`) **não** entra neste commit. Ele tem mudanças de outras conversas que ainda não foram guardadas (loja, posto e bosses). Ele é guardado na Tarefa 0 do plano 2, que já faz `git add` dele. Os planos 2, 3 e 4 também ficam de fora.
- [ ] **Passo 7: Lembrar o Lucas da revisão** (pedido dele: ele só joga depois da revisão). Diga a ele exatamente isto:
  > Terminei as duas correções da revisão (Tarefa 7), no ramo `campanha-fases`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise a Tarefa 7 do ramo campanha-fases, seguindo o plano planos/2026-12-16-fases-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge no `main` nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.
- **Testes do Lucas:**
  - jogar pelo `Jogar.bat`: ver "FASE 1" na fita, os infectados chegando de 2 em 2, a contagem subindo até 050/050 (o último pula e fica 2 s na fita), depois "FASE 2" na fita com "META 70 · COMEÇA EM ..." embaixo, e a fase 2 começar já com corredores
  - morrer e apertar Enter: volta para a fase 1, e a tela de morte mostra "FASE 1 · FALTAVAM ... INFECTADOS", o tempo e o recorde
  - pelo `Jogar fase.bat`, entrar na fase 6 ou 7 e ver se a força e a quantidade de infectados estão boas; nessa partida não aparece o aviso "RECORDE FASE ... · FALTAM ..."
- **Pergunta:** está longo ou cansativo demais?
- **Se estiver:**
  - ajustar **só a `Phases.TABLE`**, sempre com `goal` e `start` pares
  - atualizar os valores esperados no `test_campaign.gd` e, se algum número de lá mudar, no `test_phases_game.gd` (ele confere o começo de cada fase)
  - rodar todos os testes de `tools/tests/`, esperando `OK`
  - `git add scripts/phases.gd tools/tests/test_campaign.gd tools/tests/test_phases_game.gd` e `git commit -m "Fases: tabela ajustada depois de jogar"`
- **Quando ele aprovar:** a próxima parte é Armas na mão (plano 2): `planos/2026-12-17-armas-na-mao-plano.md`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-armas-na-mao-plano.md". A ordem completa está em "Ordem dos planos", no desenho.
