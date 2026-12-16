# Abertura em estilo rádio — Plano de implementação

> **Para quem executa (Sonnet):** use superpowers:executing-plans, tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** transformar o texto da abertura numa transmissão de rádio realista, com clique do botão, chiado, estalos e "kssh" de soltar o botão, mais um selo "TRANSMISSÃO — CANAL 7".

**Arquitetura:** os sons novos entram em `assets/sounds/` no padrão `<nome>_<n>.ogg` e tocam pelo `Sfx` que já existe. A exceção é o chiado de fundo, que precisa ficar repetindo e por isso tem um `AudioStreamPlayer` próprio dentro do `Intro`. Todo o resto fica em `scripts/intro.gd`.

**Tecnologia:** Godot 4.7 (GDScript), ffmpeg (já instalado pelo winget) para recortar os sons.

**Desenho:** `planos/2026-12-15-abertura-radio-design.md` (leia antes).

## Estado atual e como continuar
- Ramo `verde-zumbis-armas`, logo depois de `e26498b`. Commit só dos arquivos de cada tarefa (`git add` por caminho). Não troque de ramo, não faça stash nem reset.
- A abertura já funciona e o Lucas aprovou. Não mude texto, câmera nem tempos (`BLOCKS`, `DURATION`, `CAM_*`).
- Outras sessões podem estar mexendo na mesma pasta. Toque só nos arquivos deste plano.

## Regras gerais
- Selo exato: `● TRANSMISSÃO — CANAL 7`
- Sons novos e suas origens:
  - `radio_click_1.ogg` e `radio_click_2.ogg` ← Kenney Interface Sounds `switch_001.ogg` / `switch_002.ogg`
  - `radio_hiss_1.ogg`, `radio_crackle_1..4.ogg`, `radio_squelch_1..3.ogg` ← "Radio Noise 1" (`C:\Zombie\downloads\radio-noise-1\radio_noise_loop.wav`)
- Todo som novo é mono, `.ogg`, normalizado como os outros, e ganha linha no `assets/CREDITS.txt`. Créditos:
  - Radio Noise 1: autor Kresiek The Furry, https://opengameart.org/content/radio-noise-1, CC0
  - Kenney Interface Sounds: já está na lista de pacotes, só falta a linha de cada arquivo
- Volumes iniciais (o Lucas ajusta de ouvido): clique −6 dB, chiado −18 dB, estalo −10 dB, kssh −8 dB.

## O que olhar com cuidado
1. **O chiado não pode vazar para o jogo:** depois do fim natural ou do pulo, o player do chiado tem que estar parado e o `Intro` liberado.
2. **Pulo no meio da transmissão:** toca 1 kssh e o chiado para. Pulo no silêncio entre blocos não toca kssh.
3. **Emenda do chiado:** o loop não pode dar "tic" na volta. Corte o trecho com as pontas cruzadas (crossfade) ou corte em pontos de volume parecido.
4. **Corte seco do kssh sem estalo digital:** use só 5 ms de fade no fim. O corte tem que soar abrupto, mas sem "pop".
5. **Os testes que já existem continuam passando** (`test_intro`, `test_sound_files`, `test_weapon_keys`).

---

### Tarefa 1: Preparar os sons do rádio

**Arquivos:**
- Criar: `assets/sounds/radio_click_1.ogg`, `radio_click_2.ogg`, `radio_hiss_1.ogg`, `radio_crackle_1..4.ogg`, `radio_squelch_1..3.ogg`
- Modificar: `assets/CREDITS.txt`, `tools/tests/test_sound_files.gd`

**Interfaces:**
- Produz os nomes de som `radio_click`, `radio_hiss`, `radio_crackle` e `radio_squelch`, que o `Sfx` encontra sozinho.

- [ ] **Passo 1: Teste.** Em `test_sound_files.gd`, colocar no `MIN_VARIATIONS`: `"radio_click": 2, "radio_hiss": 1, "radio_crackle": 4, "radio_squelch": 3`. Acrescentar também:
  - todo `radio_crackle_*` dura de 0,04 a 0,2 s;
  - todo `radio_squelch_*` dura de 0,15 a 0,4 s;
  - `radio_hiss_1` dura de 6 a 12 s.
- [ ] **Passo 2: Rodar e ver falhar.** Comando: `godot --headless --path . -s res://tools/tests/test_sound_files.gd`. Esperado: FALHAS nos nomes `radio_*`.
- [ ] **Passo 3: Recortar com ffmpeg** (o `.wav` é dado baixado: só leia, não rode nada de dentro da pasta):
  - **Ache os trechos com análise de volume, não no chute:** `astats` por janelas ou `ebur128`. O chiado vem do trecho mais constante; os estalos, dos 4 picos mais fortes; o kssh, de trechos com pico forte no começo.
  - **Chiado:** 8 s, filtro passa-alta de 300 Hz, pontas emendáveis (ver o item 3 de "O que olhar com cuidado"). No jogo ele repete com `loop = true`, ligado no código.
  - **Estalos:** 4 recortes de 0,06 a 0,15 s em volta dos picos, com 3 ms de fade nas pontas.
  - **Kssh:** 3 recortes de ~0,25 s, com 10 ms de fade no começo, +4 dB e 5 ms de fade no fim.
  - **Cliques:** converter `switch_001` e `switch_002` para mono `.ogg`.
  - **Créditos:** linhas no `CREDITS.txt` no formato `- nome.ogg : origem (trecho em s)`.
- [ ] **Passo 4: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 5: Commit.** `git add assets/sounds/radio_* assets/CREDITS.txt tools/tests/test_sound_files.gd` e depois `git commit -m "Sons do rádio da abertura: clique, chiado, estalos e squelch (CC0)"`. Inclua os `.import` que o Godot gerar para esses arquivos.

### Tarefa 2: Transmissão na abertura (som e selo)

**Arquivos:**
- Modificar: `scripts/intro.gd`, `tools/tests/test_intro.gd`

**Interfaces:**
- Consome: `main.sfx.play(name, volume_db, pitch_var)` e o sinal `Sfx.played(name, positional)`.
- Produz, em `intro.gd`:
  - `func is_transmitting() -> bool`: verdadeiro entre o clique e o kssh de um bloco;
  - `var _hiss: AudioStreamPlayer`, que toca o `radio_hiss`. Pegue o som com `main.sfx.pick("radio_hiss")` e ligue `loop`;
  - `var _glitch := 0.0`: tempo que ainda falta do tremido, posto em 0,08 a cada estalo.
- **Horários de cada bloco**, usando os `start` e `end` do `BLOCKS`:
  - clique em `start`;
  - chiado começa em `start + 0,1`, subindo em 0,15 s;
  - estalos com intervalo sorteado entre 0,6 e 1,6 s enquanto transmite;
  - kssh em `end − TEXT_FADE`, com o chiado parando na hora.
- Em `skip()`: se `is_transmitting()`, toca o kssh. Sempre para o chiado.
- **Selo:**
  - posição: acima da primeira linha do bloco, alinhado à esquerda em `vs.x * 0.1`, tamanho 14, creme;
  - bolinha vermelha `#D33A2F` piscando a 2 vezes por segundo;
  - 5 barrinhas à direita em `vs.x * 0.9`, com alturas sorteadas a cada ~0,12 s;
  - aparece e some em 0,15 s junto com a transmissão.
- **Tremido do texto:** enquanto `_glitch > 0`, o texto se desloca ±2 px na horizontal e o alfa cai para 0,6.

- [ ] **Passo 1: Teste** em `test_intro.gd`, contando os sons pelo sinal `main.sfx.played`:
  - Fim natural, com `Engine.time_scale` alto como o teste já faz:
    - `radio_click` tocou 3 vezes e `radio_squelch` tocou 3 vezes;
    - `radio_crackle` tocou pelo menos 3 vezes;
    - no fim, `_hiss` não está tocando, ou já foi liberado junto com o `Intro`.
  - `t = 3.0` → `is_transmitting() == true`. `t = 6.8` → `false`, porque está no silêncio depois do kssh do bloco 1.
  - Pulo em `t = 3.0` → `radio_squelch` tocou 1 vez e o chiado parou.
  - Pulo em `t = 6.8` → `radio_squelch` não tocou.
  - Verifique como o `intro_shots.gd` e o teste mexem em `t` e use o mesmo jeito para posicionar o tempo.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar** conforme as Interfaces.
- [ ] **Passo 4: Rodar** `test_intro`, `test_sound_files` e `test_weapon_keys`. Esperado: todos `OK`.
- [ ] **Passo 5: Prints.** Rodar `tools/intro_shots.gd`, olhar se o selo aparece nos prints de 4 s e 10 s, e mandar ao Lucas.
- [ ] **Passo 6: Lucas ouve.** Pedir para ele abrir o `Jogar.bat` **com som** e dizer se parece rádio de verdade. Ajustar volumes e a frequência dos estalos pelo que ele disser.
- [ ] **Passo 7: Commit.** `git add scripts/intro.gd tools/tests/test_intro.gd` e depois `git commit -m "Abertura vira transmissão de rádio: clique, chiado, estalos, squelch e selo CANAL 7"`.
