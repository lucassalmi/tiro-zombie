# Abertura "Fungo" — Plano de implementação

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** antes da primeira partida, mostrar uma cena de uns 20 s dentro do jogo. A câmera voa sobre a arena com 3 blocos de texto da história do fungo e depois desce até o soldado. Qualquer tecla pula a cena.

**Arquitetura:** um script novo, `scripts/intro.gd` (`class_name Intro`), cuida de tudo que se vê na abertura: o caminho da câmera, o texto, as faixas de cinema e o pulo. O `main.gd` só decide se a abertura roda, trava o jogo enquanto ela roda e destrava no fim. O `player.gd` ganha uma trava de controles.

**Tecnologia:** Godot 4.7, GDScript. Testes sem janela no padrão `tools/tests/` (estendem `test_base.gd`).

**Desenho:** `planos/2026-12-15-abertura-fungo-design.md` (leia antes).

## Estado atual e como continuar
- Ramo: `verde-zumbis-armas`. Faça os commits nele, com `git add` só dos arquivos de cada tarefa. A pasta `planos/` está fora do git; não precisa commitar.
- Não depende da arena verde. A câmera mostra a arena que existir, e se a arena verde entrar depois é só rodar os prints de novo (Tarefa 2, Passo 5).
- Se o plano do HUD "Quarentena" for feito antes, o `hud.gd` muda bastante. A única coisa que este plano pede do HUD é `show_controls()` (Tarefa 1). Encaixe nele no que existir.

## Regras gerais
- Texto **exato** (copiar letra por letra, com acentos):
  - Bloco 1: `Dia 41. O fungo tomou a cidade, as pessoas já não são mais as mesmas.` / `Seu posto base da quarentena caiu, e você está sozinho.`
  - Bloco 2: `Cada infectado que morre solta esporos.` / `E cada esporo solto no ar chama mais atenção ainda dos infectados por perto.`
  - Bloco 3: `O resgate está vindo.` / `Se prepare, recarregue suas armas, esteja atento e sobreviva.`
  - Aviso de pular: `qualquer tecla para pular`
- Duração total `Intro.DURATION := 20.0` s. Blocos: 1 de 0,8 a 7,0 s; 2 de 7,0 a 13,5 s; 3 de 13,5 a 20,0 s.
- Só na primeira partida depois de abrir o jogo. Nunca nos testes nem nas ferramentas de `tools/`.
- Nada de som ou asset novo.

## O que olhar com cuidado
1. **Clique para pular não pode virar tiro.** Se o jogador pular com o botão esquerdo e continuar segurando (M4 automática), não atira até soltar. O soldado fica travado até nenhuma tecla de ação estar apertada.
2. **Esc durante a abertura** pula a cena e **não** pausa o jogo.
3. **Enter depois de morrer** (`reload_current_scene`) não repete a abertura.
4. **Ferramentas e testes** que carregam `main.tscn` (playtest, prints) nunca veem a abertura, nem as que fazem `current_scene = main` depois do `add_child`.
5. **Fim natural ou pulo** deixam o jogo no mesmo estado: câmera na posição normal, HUD visível com a lista de controles, primeiro zumbi nascendo normalmente.

---

### Tarefa 1: Estado da abertura (trava, pulo, uma vez só)

**Arquivos:**
- Criar: `scripts/intro.gd`
- Modificar: `scripts/main.gd`, `scripts/player.gd`, `scripts/hud.gd`
- Teste: `tools/tests/test_intro.gd`

**Interfaces:**
- Produz, em `main.gd`:
  - `static var intro_done := false`, que sobrevive ao `reload_current_scene`
  - `var in_intro := false`
  - `func should_play_intro() -> bool`: `get_tree().current_scene == self and not intro_done`, avaliado no `_ready`
  - `func start_intro() -> void`: cria o `Intro`, põe `in_intro = true`, esconde o HUD e trava o soldado
  - `func end_intro() -> void`: chamada pelo `Intro` no fim ou no pulo. Pode ser chamada mais de uma vez sem efeito. Faz `in_intro = false`, `intro_done = true`, câmera e `_cam_pos` na posição normal (`player.global_position + CAM_OFFSET`, olhando o soldado), HUD visível, `hud.show_controls()`, e solta o soldado quando as ações estiverem soltas (ver o item 1 de "O que olhar com cuidado").
- Produz, em `player.gd`: `var controls_locked := false`. Com a trava, nada de andar, atirar, recarregar, trocar arma, granada ou deslizar. A física e as animações de parado continuam.
- Produz, em `hud.gd`: `func show_controls() -> void`, que reinicia o tempo da lista de controles (`_intro_t = 7.0`).
- Produz, em `intro.gd`: `class_name Intro extends Node`, `const DURATION := 20.0`, `var main: Node`, `func skip() -> void` e `signal finished`, ligado a `main.end_intro`.
- Enquanto `in_intro`, o `_process` do `main` não segue a câmera, não faz nascer zumbi e não pausa. Qualquer tecla ou clique (no `_input` do Intro) chama `skip()`, inclusive Esc.

- [ ] **Passo 1: Escrever o teste `tools/tests/test_intro.gd`** (mesmo padrão do `test_weapon_keys.gd`). Verificações:
  - Carregar `main.tscn` como os testes fazem dá `main.in_intro == false` e `main.hud.visible == true`.
  - Depois de `main.start_intro()`:
    - `in_intro == true` e `hud.visible == false`
    - após ~1 s, `main.alive_count() == 0` e `main.pending == 1`
    - segurar `move_right` por 20 frames não move o soldado (distância < 0,05)
    - apertar `shoot` não muda `player.ammo[player.weapon]`
    - apertar `pause` não pausa (`get_tree().paused == false`)
  - Mandar um `InputEventKey` qualquer (ex.: `KEY_K`) e esperar 4 frames:
    - `in_intro == false`, `intro_done == true` e `hud.visible == true`
    - `cam.global_position.distance_to(player.global_position + main.CAM_OFFSET) < 1.0`
  - Com `intro_done == true`, `should_play_intro() == false`.
  - Fim natural: zerar `intro_done`, `start_intro()`, `Engine.time_scale = 10.0`, esperar até `in_intro == false` (limite de 5 s reais) e voltar o `time_scale` para 1. Verificar `intro_done == true` e que, ~1 s depois, nasce zumbi (`alive_count() >= 1`).
  - Pulo com clique segurado: `start_intro()`, apertar `shoot` (sem soltar), esperar 4 frames, verificar que a abertura acabou, segurar mais 20 frames e conferir que o pente não mudou. Depois soltar e conferir que `controls_locked == false`.
  - No fim, `intro_done = false` (para não sujar outros testes) e `main.queue_free()`.
- [ ] **Passo 2: Rodar e ver falhar**
  `godot --headless --path . -s res://tools/tests/test_intro.gd`. Esperado: erro ou FALHAS, porque `start_intro` ainda não existe.
- [ ] **Passo 3: Implementar** as interfaces acima. Nesta tarefa o `Intro` pode ser só o relógio (`_process` soma o tempo e chama `finished` em `DURATION`) e o pulo. O visual entra na Tarefa 2.
- [ ] **Passo 4: Rodar e ver passar.** Esperado: `OK: N verificações`. Rodar também `test_weapon_keys.gd` e `test_base.gd`, que devem continuar passando.
- [ ] **Passo 5: Commit**
  `git add scripts/intro.gd scripts/main.gd scripts/player.gd scripts/hud.gd tools/tests/test_intro.gd` e `git commit -m "Abertura: trava o jogo, pula com qualquer tecla, só na primeira partida"`

### Tarefa 2: O visual da abertura (câmera, texto e faixas de cinema)

**Arquivos:**
- Modificar: `scripts/intro.gd`
- Criar: `tools/intro_shots.gd`
- Modificar: `LEIA-ME.md` (linha na lista de arquivos: `scripts/intro.gd` → abertura da história)

**Interfaces:**
- Consome: tudo da Tarefa 1. O `Intro` mexe em `main.cam` direto enquanto `main.in_intro`.
- Produz: `const BLOCKS: Array` com os 3 blocos (início, fim e as 2 linhas), copiados das Regras gerais. Produz também `func _cam_at(t: float) -> Transform3D`, a posição da câmera no tempo t, para os prints e o ajuste.

- [ ] **Passo 1: Caminho da câmera em `_cam_at(t)`.** Valores de partida (ajuste olhando os prints). A arena tem 56 × 56 m (`ArenaLayout.HALF_SIZE = 28`).
  - 0 a 7 s: de `(-22, 26, 24)` para `(4, 24, 24)`, olhando para `(0, 0, 0)`. Passeio lento por cima da arena.
  - 7 a 13,5 s: de `(4, 24, 24)` para `(20, 20, 14)`, olhando de `(0,0,0)` até o soldado.
  - 13,5 a 20 s: de `(20, 20, 14)` até a posição normal do jogo (`player.global_position + main.CAM_OFFSET`, olhando o soldado), com suavização na entrada e na saída (`ease`/smoothstep). No fim, tem que casar exatamente com a câmera do jogo, sem pulo.
  - Se a névoa esconder tudo lá de cima, baixe a altura em vez de mexer na névoa.
- [ ] **Passo 2: Camada de tela** (um `CanvasLayer` próprio, `layer = 10`, com um `Control` desenhando em `_draw`, como o `hud.gd` faz):
  - **Preto inicial:** tela toda preta de 0 a 0,8 s, clareando até 1,6 s.
  - **Faixas de cinema:** pretas, 11% da altura em cima e embaixo. Entram junto com o clarear e saem nos últimos 0,8 s. No pulo, saem em 0,3 s antes de chamar `finished`.
  - **Texto:** centralizado, logo acima da faixa de baixo, tamanho 26, cor creme `#EFE9DC` com sombra preta (1–2 px) e largura máxima de 80% da tela (quebra linha se precisar). As letras aparecem uma a uma a ~40 letras/s; a 2ª linha começa quando a 1ª termina. O bloco some em 0,6 s antes do próximo.
  - **Aviso de pular:** `qualquer tecla para pular`, tamanho 14, creme a 50%, canto inferior direito dentro da faixa, aparecendo depois de 1,5 s.
  - **Letra:** se existir `res://assets/fonts/BlackOpsOne-Regular.ttf` (plano do HUD), use para o texto; senão, a letra padrão.
- [ ] **Passo 3: Rodar `test_intro.gd` de novo.** Esperado: `OK`.
- [ ] **Passo 4: Prints em `tools/intro_shots.gd`** (no padrão do `arena_shots.gd`, precisa de janela). Ele chama `main.start_intro()` e salva `abertura_1s.png`, `_4s`, `_10s`, `_16s` e `_19_5s` (use `Engine.time_scale` para acelerar). Rodar: `godot --path . -s res://tools/intro_shots.gd -- <pasta>`.
- [ ] **Passo 5: Olhar os prints.** Conferir que:
  - a arena aparece (não é só névoa ou preto)
  - o texto está legível e não sai da tela
  - as faixas estão no lugar
  - o print de 19,5 s está quase igual à câmera normal do jogo

  Ajustar os pontos da câmera até ficar bom e mandar os prints ao Lucas.
- [ ] **Passo 6: Lucas joga.** Pedir para ele abrir pelo `Jogar.bat`, ver a abertura inteira, morrer, apertar Enter (não pode repetir), fechar e abrir de novo e pular com um clique. Ajustar o que ele pedir.
- [ ] **Passo 7: Commit**
  `git add scripts/intro.gd tools/intro_shots.gd LEIA-ME.md` e `git commit -m "Abertura: câmera sobre a arena, texto da história do fungo e faixas de cinema"`
