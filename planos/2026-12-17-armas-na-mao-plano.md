# Armas na mão — Plano de implementação (plano 2 da campanha)

> **Para quem executa (Sonnet):** use superpowers:executing-plans e vá tarefa por tarefa. Os passos usam caixas (`- [ ]`). O Lucas não programa: fale com ele em português simples, sem jargão.

**Objetivo:** o jogo passa a ter 7 armas: a pistola, que fica sempre, e 6 armas principais, sendo uma na mão por vez. Cada arma tem o seu modelo, a pegada certa, o tiro do seu tipo (a escopeta solta 8 bagos), uma recarga com o movimento real das mãos e sons próprios. Ainda não há loja (é o plano 3): por enquanto, quem abre pelo `Jogar fase.bat` troca a arma principal com a tecla **T**.

**Arquitetura:**
- Os números e os modelos de todas as armas ficam numa tabela só, `Weapons.TABLE`, em `scripts/weapons.gd`.
- A sequência da recarga (que passo vem depois de qual e quanto tempo leva) fica em `Reloader`, em `scripts/reloader.gd`. É lógica pura, testada sem janela.
- O `Player` liga a lógica ao jogo: munição, sons e tiro.
- O `SoldierRig` move a mão esquerda pelo caminho de cada passo, com o mesmo IK de hoje. A granada já faz isso.

**Tecnologia:** Godot 4.7 e GDScript.
- Testes sem janela no padrão `tools/tests/`, estendendo `test_base.gd`. Rodar com `"<godot console>" --headless --path . -s res://tools/tests/<teste>.gd`.
- O executável é o que `tools/achar-godot.bat` acha. Para ver a saída, use a versão `_console.exe` na mesma pasta.
- Prints com janela. Sons com `ffmpeg`, que já está instalado (winget).

**Desenho (spec):** `planos/2026-12-16-campanha-fases-design.md`, seção "Loja de armas". Leia antes, principalmente "Força das armas", "Escopetas equilibradas", "Pegada e recarga de verdade" e "Munição que cai dos infectados".

## Estado atual e como continuar
- **Este plano só começa depois do plano 1 (fases)** estar pronto, revisado pelo Opus e aprovado pelo Lucas.
- Crie o ramo `armas-na-mao` a partir do ramo `campanha-fases`. Se o Lucas já tiver juntado o `campanha-fases` no `main`, crie a partir do `main`.
- Faça os commits nele, com `git add` só dos arquivos de cada tarefa. Não faça merge nem push sem o Lucas pedir.
- **Do plano 1, este plano usa:**
  - `main.dev_run`: verdadeiro quando o jogo foi aberto pelo `Jogar fase.bat`
  - `Player.refill_for_phase()`
  - a nova regra de drops em `_on_zombie_killed`
- **Modelos** (fotos com o nome de cada arquivo em `C:\Zombie\saidas\armas\galeria_ak_bullpup.png` e `galeria_escopetas.png`):
  - AK: `AssaultRifle_2`, a clássica de madeira (sugestão do Opus em 17/12; se o Lucas escolher outra, muda só o arquivo copiado e o `length`, que é o comprimento do modelo ÷ 5,17, como a M4)
  - bullpup "de cima" da imagem do Lucas (pente curvo): `Bullpup_3`
  - bullpup "grande, de baixo" (o maior, com empunhadura na frente): `Bullpup_1`
  - escopetas: `Shotgun_1` e `Shotgun_ShortStock` (a de combate tem só cabo de pistola, sem coronha)
- **Os sons já estão prontos** (o Opus preparou em 17/12): `C:\Zombie\saidas\sons\armas\`, um `.wav` por som, com o nome que vai ter no jogo. Já estão cortados, em mono, sem o grave inútil, com o volume igualado ao tiro da M4 e sem nenhum pico estourado (bom no fone de ouvido). A escopeta ganhou grave, um compressor rápido e um "bum" grave sintetizado por baixo, para soar como calibre 12. **Regra de volume (pedido do Lucas, 17/12): a recarga nunca cobre o tiro.** Os sons de mecânica ficam uns 10 dB abaixo dos tiros (força de 50 ms em -21 dBFS, contra -12 a -15 dos tiros); quem garante isso é o `prep_sons.py`. A Tarefa 2 só converte para `.ogg`. Os scripts que fizeram isso estão em `_como_foi_feito\` na mesma pasta.
- **Escolhas do Lucas (17/12):** o bullpup grande usa o tiro do EvanBoyerman e o cartucho vem do CombatSFX4You. Os dois têm licença "não comercial"; **o Lucas vai negociar a licença com os autores**. O código só precisa funcionar e dar o crédito certo no `CREDITS.txt`.
- **Paradas para o Lucas aprovar** (só olhar ou ouvir, sem jogar):
  - os sons, na Tarefa 2
  - as prints da pegada, na Tarefa 3
  - as prints da recarga, na Tarefa 7
  - pare, mostre e espere o "ok" antes de seguir
- **Ao terminar (pedido do Lucas):** o último passo é lembrar o Lucas de chamar o Opus para revisar o ramo. Ele só joga e aprova **depois** dessa revisão.

## Regras gerais
- **Código limpo** (pedido do Lucas):
  - os dados de cada arma vivem **só** na `Weapons.TABLE`; nenhum outro arquivo repete número de arma nem pergunta `if weapon == "rifle"`, e sim lê a chave da tabela
  - número fixo sempre numa `const` com nome; nada de número solto no meio da função
  - funções curtas, de uma tarefa só; quando uma passa de umas 40 linhas, divida
  - o `Reloader` é lógica pura: não toca som, não mexe em nó, não lê tecla; quem faz isso é o `Player`
  - nomes, comentários e jeito de escrever iguais aos dos arquivos que já existem (comentários em português, `##` no topo do arquivo)
  - nada de código morto, `print` esquecido ou função que ninguém chama
- **Nomes das armas no código** (os ids). `"rifle"` continua sendo a M4, para não quebrar o que existe:
  - `"pistol"`: a pistola de hoje (sempre com o jogador, tecla 1)
  - as principais (tecla 2), na ordem da loja: `const PRIMARIES := ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"]`
- **Tabela das armas.** Copiar exatamente para `Weapons.TABLE`. Pistola e M4 são os números de hoje.

  | id | name | kind | modelo (pack) | arquivo no jogo | length (m) | mag | dmg | pellets | rate (s) | auto | spread (°) | recoil | shake | knock |
  |---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
  | pistol | PISTOLA | pistol | Pistol_1 | guns/pistol.fbx (já existe) | 0.30 | 12 | 34.0 | 1 | 0.15 | false | 1.2 | 0.55 | 0.16 | 1.6 |
  | rifle | M4 | rifle | AssaultRifle2_1 | guns/rifle.fbx (já existe) | 1.0 | 30 | 26.0 | 1 | 0.09 | true | 2.6 | 0.32 | 0.12 | 1.6 |
  | ak | AK-47 | rifle | AssaultRifle_2 | guns/ak.fbx | 1.05 | 30 | 34.0 | 1 | 0.105 | true | 3.0 | 0.42 | 0.14 | 1.8 |
  | bullpup | BULLPUP | rifle | Bullpup_3 | guns/bullpup.fbx | 0.83 | 40 | 30.0 | 1 | 0.083 | true | 2.0 | 0.30 | 0.12 | 1.6 |
  | bullpup_big | BULLPUP GRANDE | rifle | Bullpup_1 | guns/bullpup_big.fbx | 1.01 | 60 | 35.0 | 1 | 0.083 | true | 2.2 | 0.36 | 0.13 | 1.8 |
  | shotgun | ESCOPETA | shotgun | Shotgun_1 | guns/shotgun.fbx | 1.01 | 6 | 22.0 | 8 | 0.55 | false | 1.5 | 0.80 | 0.22 | 3.0 |
  | shotgun_combat | ESCOPETA DE COMBATE | shotgun | Shotgun_ShortStock | guns/shotgun_combat.fbx | 0.86 | 8 | 22.0 | 8 | 0.42 | false | 1.5 | 0.70 | 0.20 | 2.4 |

  Continuação de cada linha (mesma ordem):

  | id | hold | tracer | sound | volume (dB) | max_reserve | start_reserve | drop | reload (s) | bolt_time (s) | shell_time (s) | pump_time (s) | pellet_spread (°) | pump_after_shot |
  |---|---|---|---|---|---|---|---|---|---|---|---|---|---|
  | pistol | pistol | pistol | pistol | 0.0 | -1 | -1 | 0 | 1.1 | 0.3 | — | — | 0.0 | false |
  | rifle | rifle | rifle | rifle | -3.0 | 300 | 180 | 30 | 1.9 | 0.4 | — | — | 0.0 | false |
  | ak | rifle | rifle | ak | -3.0 | 300 | 300 | 30 | 2.1 | 0.45 | — | — | 0.0 | false |
  | bullpup | rifle | rifle | bullpup | -3.0 | 320 | 320 | 30 | 2.2 | 0.4 | — | — | 0.0 | false |
  | bullpup_big | rifle | rifle | bullpup_big | -3.0 | 360 | 360 | 30 | 2.5 | 0.45 | — | — | 0.0 | false |
  | shotgun | rifle | pellet | shotgun | 0.0 | 48 | 48 | 8 | — | — | 0.45 | 0.4 | 4.0 | true |
  | shotgun_combat | rifle | pellet | shotgun_combat | 0.0 | 64 | 64 | 10 | — | — | 0.38 | 0.35 | 4.5 | false |

  - "—" significa que a chave não existe naquela arma.
  - Toda arma tem também:
    - `"model"`: o caminho `res://assets/models/guns/...`
    - `"muzzle_y"`, `"fix_rot"` e `"fix_pos"`: como no `SoldierRig.GUNS` de hoje; pistola e M4 copiam os valores atuais
    - `"offset"`: `Vector3`, desloca todas as poses daquela arma; `Vector3.ZERO` na pistola e na M4
    - `"snd_prefix"`: `"pistol_"` na pistola e `""` nas outras (veja "Sons da recarga")
    - `"hands"`: os pontos da mão (veja a Tarefa 3)
  - **Escopetas:** perdem força com a distância. Dano cheio até `"falloff_start": 10.0` m, caindo em linha reta até `"falloff_min": 0.6` aos `"falloff_end": 20.0` m, e fica em 0,6 dali em diante. As outras armas não têm essas chaves e nunca perdem força.
- **Leque da escopeta:**
  - os 8 bagos saem em leque horizontal fixo: o bago `i` sai no ângulo `-pellet_spread + 2 × pellet_spread × i / 7`, mais um tremor de `randf_range(-0.3, 0.3)` grau
  - o centro do leque sofre a mesma dispersão de hoje (`spread`, andando e `spread_bonus`)
  - cada bago para no primeiro infectado que encontra
  - **os bagos que acertam o mesmo infectado no mesmo tiro somam e viram um golpe só**: uma chamada de `take_damage`, um som, um jato de sangue e um empurrão
- **Recarga, por tipo:**
  - **Pente (pistola e fuzis):**
    - passos `mag_out` (25% do `reload`), `pouch` (35%), `mag_in` (25%) e `back` (15%)
    - se a arma estava **vazia**, entra o passo `bolt` (`bolt_time`) entre `mag_in` e `back`
    - a munição entra no fim do `mag_in`
  - **Escopetas:**
    - um passo `shell` (`shell_time`) para cada cartucho que falta, limitado à reserva
    - depois, se estava **vazia**, o passo `pump` (`pump_time`)
    - por fim `back` (0,1 s)
    - cada `shell` soma 1 no pente no fim do passo
  - **Interromper (só escopetas):**
    - clicar para atirar durante a recarga, com pelo menos 1 cartucho no pente, termina o cartucho em andamento, descarta os que faltam, mantém `pump` e `back`, e **atira sozinho** quando a recarga acaba
    - fuzis e pistola não interrompem, como hoje
  - **Sons da recarga:**
    - cada som toca no momento em que a mão faz o barulho, não no fim do passo: `const SOUND_AT := {"mag_out": 0.4, "mag_in": 0.8, "bolt": 0.4, "shell": 0.5, "pump": 0.3}` (fração do passo; no cartucho, o clique final do som cai no fim do passo)
    - o nome do som é o `snd_prefix` da arma + o nome do passo, a -4 dB
    - fuzis e escopetas: `snd_prefix` `""` (`mag_out`, `mag_in`, `bolt`, `shell` e `pump`)
    - pistola: `snd_prefix` `"pistol_"` (`pistol_mag_out`, `pistol_mag_in` e `pistol_bolt`)
    - `pouch` e `back` não têm som
    - o som `"reload"` de hoje deixa de tocar, mas os arquivos ficam
    - o ritmo das recargas, com esses momentos, está em `C:\Zombie\saidas\sons\armas\ritmo\` (arquivos 1, 2, 3 e 8, montados pelo `ritmo.py`; o 3 e o 8 são o pente inteiro de cada escopeta)
  - **Bomba depois do tiro** (`pump_after_shot`, só a escopeta comum): a mão esquerda puxa e volta a bomba em 0,42 s depois de cada tiro, e o som `"pump"` toca uma vez, 0,08 s depois do tiro (ajustar ouvindo, quando o som da bomba chegar). **Exceção:** se o tiro esvaziou o pente, não há bomba depois dele, porque a recarga vazia já termina com a bomba.
- **Nada cai da arma** (pedido do Lucas): nem pente nem cartucho soltos. O modelo é uma peça só; a recarga é só o movimento das mãos.
- **Textos exatos:**
  - Caixa de munição: `"+%d MUNIÇÃO %s"` nos fuzis e `"+%d CARTUCHOS %s"` nas escopetas (o `%s` é o `name`). Se não couber nada na reserva: `"MUNIÇÃO CHEIA"`.
  - Lista de teclas: a linha `["1 / 2", "PISTOLA / M4"]` vira `["1 / 2", "PISTOLA / ARMA PRINCIPAL"]`.
  - Nomes no canto da arma: o `name` da tabela.
- **Teclas:**
  - `1` = pistola, `2` = arma principal, `Q` e a roda do mouse alternam as duas, como hoje
  - **`T` = trocar a arma principal, só para teste**: funciona **apenas** com `main.dev_run` verdadeiro (aberto pelo `Jogar fase.bat`). Passa para a próxima de `PRIMARIES`, com pente e reserva cheios. No jogo normal, não faz nada.
- **Munição que cai:** a mesma chance de hoje, mas a condição e a quantidade passam a ser da arma principal (`drop` da tabela), não mais da M4.
- **Sons** (`assets/sounds/`, ogg vorbis, mono, 44,1 kHz; já tratados, prontos em `C:\Zombie\saidas\sons\armas\`):
  - tiros: `ak`, `shotgun`, `shotgun_combat`, `bullpup` e `bullpup_big`
  - mecânica: `mag_out`, `mag_in`, `bolt`, `pistol_mag_out`, `pistol_mag_in`, `pistol_bolt`, `pump` e `shell`
  - origem exata de cada um na Tarefa 2
- A palavra "zumbi" não aparece em nenhum texto do HUD.
- **Fora deste plano:** loja, dinheiro, pistola reforçada (plano 3), caixa de munição nova (o Lucas vai trazer o modelo), granada, zumbis e fases.

## Review Focus
1. **A recarga nunca trava nem duplica munição:** trocar de arma, jogar granada, correr, morrer, a pausa entre fases (`refill_for_phase`) e o Esc no meio da recarga, tanto de pente quanto de cartucho. Ao fim, a soma pente + reserva está certa e `is_reloading()` volta a ser falso. Coberto pela Tarefa 6 (`test_weapon_reload.gd`).
2. **Escopeta interrompida:** o tiro da fila só sai com munição, sai uma vez só e nunca durante a recarga. Clicar com o pente vazio não interrompe. Coberto pela Tarefa 6 (`test_reloader.gd` e `test_weapon_reload.gd`).
3. **8 bagos no mesmo infectado viram um golpe só**, e o leque pega mais de um infectado numa fila colada. Coberto pela Tarefa 5 (`test_weapon_shooting.gd`).
4. **A mão esquerda nunca fica solta:** depois da recarga, da granada e da bomba, ela volta para a arma, e o alvo do IK é o certo em cada estado. Coberto pela Tarefa 7 (`test_weapon_rig.gd`).
5. **A tecla T não existe no jogo normal**, e a caixa de munição dá a munição da arma principal certa, sem perder nada com a reserva cheia. Coberto pela Tarefa 4 (`test_weapon_slots.gd`).

---

### Tarefa 0: Ramo e plano

- [ ] **Passo 1:** a partir de `campanha-fases` (ou do `main`, se já juntado), `git checkout -b armas-na-mao`.
- [ ] **Passo 2: Commit do plano.** `git add planos/2026-12-17-armas-na-mao-plano.md planos/2026-12-16-campanha-fases-design.md` e `git commit -m "Plano 2: armas na mão"`

---

### Tarefa 1: Tabela das armas e modelos novos

**Arquivos:**
- Criar: `scripts/weapons.gd`, `assets/models/guns/{ak,bullpup,bullpup_big,shotgun,shotgun_combat}.fbx` (cópias do `C:\Zombie\downloads\ultimate-gun-pack\FBX\`, com os nomes da tabela)
- Modificar: `assets/CREDITS.txt`, com uma linha por arquivo no formato das linhas `guns/...` que já existem
- Teste: `tools/tests/test_weapons_table.gd` (novo)

**Interfaces:**
- Produz `class_name Weapons extends RefCounted`:
  - `const PRIMARIES: Array[String]`, `const TABLE: Dictionary` (as Regras gerais), `const SHOTGUN_BACK_TIME := 0.1`
  - `static func is_primary(id: String) -> bool`
  - `static func falloff(w: Dictionary, dist: float) -> float`: 1,0 sem as chaves de falloff; nas escopetas, a rampa das Regras gerais
  - `static func drop_text(id: String, amount: int) -> String`: os textos exatos
  - `static func next_primary(id: String) -> String`: a próxima de `PRIMARIES`, voltando ao começo
- `"hands"` ainda fica `{}` nesta tarefa; a Tarefa 3 preenche.

- [ ] **Passo 1: Escrever `test_weapons_table.gd`.**
  - **Tabela:** `TABLE.size() == 7`; `PRIMARIES` é exatamente a lista das Regras gerais; nenhuma principal é `"pistol"`.
  - **Toda linha tem as chaves certas:**
    - todas: `name`, `kind`, `hold`, `model`, `length`, `mag`, `dmg`, `pellets`, `rate`, `auto`, `spread`, `recoil`, `shake`, `knock`, `tracer`, `sound`, `volume`, `max_reserve`, `start_reserve`, `drop`, `muzzle_y`, `fix_rot`, `fix_pos`, `offset` e `hands`
    - `kind == "shotgun"`: também `shell_time`, `pump_time`, `pellet_spread`, `falloff_start`, `falloff_end` e `falloff_min`
    - os outros tipos: também `reload` e `bolt_time`
  - **Números:**
    - os valores da tabela batem com as Regras gerais (confira `mag`, `dmg`, `rate`, `drop`, `max_reserve` e `length` de cada id)
    - `FileAccess.file_exists(model)` para todas
  - **Regra do Lucas — a principal sempre mais forte que a pistola:** para cada principal, `dmg × pellets / rate > 42.0 / 0.15` (o máximo da pistola reforçada do plano 3).
  - **`falloff`:** escopeta a 5 m `== 1.0`; a 15 m perto de 0,8; a 20 m perto de 0,6; a 30 m perto de 0,6; M4 a 60 m `== 1.0`.
  - **`drop_text`:**
    - `("ak", 30) == "+30 MUNIÇÃO AK-47"`
    - `("shotgun_combat", 10) == "+10 CARTUCHOS ESCOPETA DE COMBATE"`
    - `("rifle", 0) == "MUNIÇÃO CHEIA"`
  - **`next_primary`:** `("rifle") == "shotgun"` e `("bullpup_big") == "rifle"`.
  - Nenhum `name` contém "ZUMBI".
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: erro, porque `Weapons` não existe.
- [ ] **Passo 3: Copiar os 5 FBX** e rodar `"<godot console>" --headless --path . --import`, para o Godot criar os `.import`.
- [ ] **Passo 4: Implementar `scripts/weapons.gd`.** Copie da tabela de hoje (`SoldierRig.GUNS`) o `muzzle_y` da pistola e da M4. Nas armas novas, comece com `muzzle_y` 0.6 e `fix_rot`/`fix_pos` zero: a Tarefa 3 ajusta.
- [ ] **Passo 5: Rodar e ver passar.** Esperado: `OK`.
- [ ] **Passo 6: Commit.** `git add scripts/weapons.gd assets/models/guns/ assets/CREDITS.txt tools/tests/test_weapons_table.gd` (com os `.import` e os `.uid`) e `git commit -m "Armas: tabela das 7 armas e modelos novos do pack"`

---

### Tarefa 2: Sons das armas

**Arquivos:**
- Criar: os `.ogg` da lista abaixo, em `assets/sounds/`; `tools/sons/declip.py`, `tools/sons/prep_sons.py` e `tools/sons/ritmo.py` (cópias)
- Modificar: `assets/CREDITS.txt`, `scripts/sfx.gd` (limitador), `tools/tests/test_sound_files.gd`, `tools/tests/test_sfx.gd`

**Os sons já estão prontos** em `C:\Zombie\saidas\sons\armas\` (um `.wav` por som, com o nome do jogo). **Não recorte nem trate de novo**: só converta com `ffmpeg -i <nome>.wav -c:a libvorbis -q:a 5 assets/sounds/<nome>.ogg`. A pasta `ritmo\` tem exemplos para o Lucas ouvir; ela não vai para o jogo.

**De onde veio cada som** (para o `CREDITS.txt`; `FSL` = Free Firearm Sound Library, que já tem linha de pacote):

| arquivo | origem | licença |
|---|---|---|
| `ak_1`, `ak_2` | FSL `AK-47/C_28P.wav`, tiros em 0,61 s e 3,26 s | CC0 |
| `ak_3` | FSL `AK-47/C_31P.wav`, tiro em 0,34 s | CC0 |
| `shotgun_1` | FSL `Model 12/K_22P.wav`, tiro em 0,84 s (nas 6 escopetas: grave, compressor e "bum" sintetizado) | CC0 |
| `shotgun_2`, `shotgun_3` | FSL `CD/H_21P.wav`, tiros em 0,46 s e 3,08 s | CC0 |
| `shotgun_combat_1`, `shotgun_combat_2` | FSL `Nova/O_21P.wav`, tiros em 0,43 s e 3,47 s | CC0 |
| `shotgun_combat_3` | FSL `Nova/O_17P.wav`, tiro em 0,69 s | CC0 |
| `bullpup_1` | FSL `Savage 10 .300 Blackout/T_27P.wav`, tiro em 0,95 s | CC0 |
| `bullpup_2` | FSL `Savage 10 .300 Blackout/T_17P.wav`, tiro em 0,86 s | CC0 |
| `bullpup_big_1`, `bullpup_big_2` | "Auto Assault Rifle/Gun Burst (Outdoor/Close) [Mixed]" de EvanBoyerman, https://freesound.org/s/393671/, o último tiro da rajada (0,70 s); a variação 2 é o mesmo tiro 4% mais grave | CC BY-NC 3.0 |
| `mag_out_1`, `mag_in_1`, `bolt_1` | Gun reload sounds (SpringySpringo): `assaultriflereload1.wav`, de 0,10 a 0,42 s, de 1,02 a 1,195 s e de 1,195 s ao fim | CC0 |
| `pistol_mag_out_1`, `pistol_mag_in_1`, `pistol_bolt_1` | Handgun Reload Sound Effect (zer0_sol): `reload.wav`, com os picos estourados consertados, de 0,09 a 0,22 s, de 0,555 a 0,86 s e de 1,02 a 1,42 s | CC0 |
| `pump_1`, `pump_2`, `pump_3` | "Various Shotgun Pumps" de jeseid77, https://freesound.org/s/86246/, trechos em 2,16 s, 4,17 s e 5,14 s | Sampling+ 1.0 (exige crédito) |
| `shell_1` | "Shotgun Shell Insert.wav" de CombatSFX4You, https://freesound.org/s/563650/, de 0,32 a 0,72 s | CC BY-NC 3.0 |

- **No `CREDITS.txt`:**
  - uma linha por arquivo, no formato de hoje
  - uma linha de pacote nova para jeseid77, EvanBoyerman e CombatSFX4You, no formato das linhas de "Packs de origem", com a licença escrita como está no site
  - a mudança de título: "Sons - todos CC0" vira "Sons (a licença de cada pacote está na linha dele)"
- **Limitador no volume geral** (bom para fone: quando muitos sons tocam juntos, a soma nunca estoura):
  - `static func ensure_limiter() -> void` em `Sfx`: se o bus `"Master"` ainda não tem um `AudioEffectHardLimiter`, acrescenta um com `ceiling_db = -1.0`
  - chamado no `_ready` do `Sfx`; como a cena recarrega ao morrer, a função não pode acrescentar um segundo

- [ ] **Passo 1: Atualizar `test_sound_files.gd`.**
  - Acrescentar em `MIN_VARIATIONS`: `"ak": 3, "shotgun": 3, "shotgun_combat": 3, "bullpup": 2, "bullpup_big": 2, "mag_out": 1, "mag_in": 1, "bolt": 1, "pistol_mag_out": 1, "pistol_mag_in": 1, "pistol_bolt": 1, "pump": 3, "shell": 1`.
  - Duração:
    - `ak_*`, `bullpup_*` e `bullpup_big_*`: no máximo 1,0 s (automáticas, como o `rifle_*`)
    - `shotgun_*`: no máximo 1,6 s
    - `mag_out_*`, `mag_in_*`, `bolt_*`, `pistol_mag_out_*`, `pistol_mag_in_*`, `pistol_bolt_*`, `pump_*` e `shell_*`: no máximo 0,6 s
  - Todo `sound` de `Weapons.TABLE` tem pelo menos um arquivo.
  - Em `test_sfx.gd`, acrescentar os 13 nomes novos à lista `NAMES`.
  - Em `test_sfx.gd`, o limitador: depois de criar dois `Sfx` seguidos (como a cena recarregando), o bus `"Master"` tem **exatamente um** `AudioEffectHardLimiter`, com `ceiling_db` -1.
- [ ] **Passo 2: Rodar e ver falhar.** Esperado: faltam os sons novos.
- [ ] **Passo 3: Converter os `.wav` prontos para `.ogg`**, implementar o `ensure_limiter`, rodar `--import` e copiar os 3 scripts de `_como_foi_feito\` (`declip.py`, `prep_sons.py` e `ritmo.py`) para `tools/sons/`, para o tratamento ficar guardado no projeto.
- [ ] **Passo 4: Rodar** `test_sound_files.gd` e `test_sfx.gd`. Esperado: `OK`.
- [ ] **Passo 5: Se o Lucas ainda não aprovou os sons de ouvido**, mande ele ouvir `C:\Zombie\saidas\sons\armas\` (principalmente a pasta `ritmo\`) e ajuste só o que ele apontar, mexendo no `tools/sons/prep_sons.py`.
- [ ] **Passo 6: Commit.** `git add assets/sounds/ assets/CREDITS.txt scripts/sfx.gd tools/sons/ tools/tests/test_sound_files.gd tools/tests/test_sfx.gd` e `git commit -m "Armas: sons de tiro e de recarga, limitador no volume geral"`

---

### Tarefa 3: Soldado segura cada arma do jeito certo

**Arquivos:**
- Modificar: `scripts/soldier_rig.gd`, `scripts/weapons.gd` (preencher `muzzle_y`, `fix_rot`, `fix_pos`, `offset` e `hands`) e `scripts/player.gd` (só a lanterna)
- Criar: `tools/weapon_pose_shots.gd`, a ferramenta de prints
- Teste: `tools/tests/test_guns.gd` (reescrito para as 7) e `tools/tests/test_flashlight.gd` (uma verificação a mais)

**Interfaces:**
- Produz em `SoldierRig`:
  - **Sai `const GUNS`.** O `_ready` carrega os 7 modelos de `Weapons.TABLE`, do mesmo jeito que hoje (mesmo cálculo de escala por `length`, mesma layer).
  - `POSES` continua com as chaves `"rifle"` e `"pistol"`, que agora são o **`hold`** da arma: `POSES[Weapons.TABLE[weapon]["hold"]]`. A pose final soma o `offset` da arma.
  - `set_weapon(w)`: a boca do cano vem de `muzzle_y` (como hoje); a mão direita fica onde está hoje (`r_target`, no `gun_pivot`); a mão esquerda (`l_target`) vai para `hands["left"]`.
  - **Encaixe de cada arma nova:** o `fix_pos` põe o cabo da arma na mão direita (no `r_target`). O `offset` move a pose inteira (arma e as duas mãos juntas); é ele que leva a coronha ao ombro. No bullpup, o cabo fica bem mais à frente da coronha, então o `offset` dele empurra a pose para a frente e os braços ficam mais esticados, como na vida real.
  - `func hand_point(name: String) -> Vector3`: o ponto `hands[name]` da arma atual, no espaço do rig (com a pose do quadro). A Tarefa 7 usa.
- **A lanterna não acende o soldado nem a arma** (pedido do Lucas, 17/12: "por que a M4 está branca?").
  - A causa: a lanterna (`Player.flashlight`) sai de 1,5 m de altura, logo acima da arma, e a acende a poucos centímetros. O guarda-mão da M4 fica com listras brancas e, visto de cima, a arma parece branca. A cor do arquivo está certa (cinza-azulado escuro).
  - O Opus testou em 17/12: com a lanterna sem acender a layer do soldado, a M4 volta à cor original. A imagem está em `C:\Zombie\saidas\posto\m4_antes_depois.png`.
  - No `Player._ready`: `flashlight.light_cull_mask = 0xFFFFF & ~PLAYER_RENDER_LAYER`, a mesma conta da `shadow_caster_mask` que já está ali.
  - Vale para as 7 armas, porque todas ficam na layer do soldado (veja o Passo 2).
- **Pontos da mão** (`hands`, em metros, no espaço do `gun_pivot`; -Z é o cano):
  - pistola e fuzis: `"left"` (onde a mão esquerda segura), `"mag"` (a boca do pente) e `"bolt"` (o ferrolho; na pistola, o fundo do slide)
  - escopetas: `"left"` (na bomba) e `"port"` (a janela de colocar cartucho, embaixo da arma)
  - no bullpup, o `"mag"` fica **atrás** do gatilho

- [ ] **Passo 1: Anotar os valores de hoje, antes de mudar qualquer coisa.** Rode um script rápido que cria o `SoldierRig`, chama `set_weapon` e imprime:
  - `l_target.position` da M4 e da pistola
  - na pose `aim`, depois de 30 `update_rig`, o **z da ponta de trás da M4** no espaço do rig: a "coronha no ombro de hoje"

  Esses números entram no teste.
- [ ] **Passo 2: Reescrever `test_guns.gd`** para as 7 armas:
  - Valem os checks de hoje (arquivo em `assets/models/guns/`, comprimento = `length` ± 0,02, boca do cano na frente ± 3 cm e na altura do cano, só a arma escolhida aparece, malhas na layer do soldado).
  - `hands["left"]` da M4 e da pistola é igual ao valor anotado no Passo 1 (± 1 mm): nada muda nelas.
  - Todos os pontos de `hands` de cada arma ficam dentro da caixa da arma, aumentada 6 cm para cada lado. As chaves exigidas dependem do `kind`.
  - Em `aim`, a ponta de trás de cada arma de `hold == "rifle"`, **menos a `shotgun_combat`**, fica a até 6 cm do valor anotado da M4: a coronha no mesmo ombro. A de combate não tem coronha: ela fica um pouco mais baixa e à frente, decidido pelas prints.
  - Em todas as armas novas, o ponto do cabo (o `r_target`) fica dentro da caixa da arma: a mão direita segura a arma de verdade.
  - `test_flashlight.gd`: `player.flashlight.light_cull_mask & Player.PLAYER_RENDER_LAYER == 0` ("lanterna não acende o soldado nem a arma") e `player.flashlight.light_cull_mask & 2 != 0` (continua acendendo os infectados).
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar o `SoldierRig` e a lanterna** e ajustar os números de cada arma nova em `weapons.gd` até o teste passar.
- [ ] **Passo 5: Ferramenta de prints `tools/weapon_pose_shots.gd`**, no mesmo jeito do `tools/pose_test.gd`.
  - **Uso:** `godot --path . -s res://tools/weapon_pose_shots.gd -- <pasta>`
  - **Saída:** uma linha de soldados por arma, nos estados `aim`, `sprint`, `slide` e `throw`, e quatro vistas (`side`, `front34`, `top` e `jogo`, esta com a câmera do jogo: deslocamento (0, 14.5, 8)).
  - **Arquivos:** `armas_<vista>.png`.
- [ ] **Passo 6: Ajustar olhando as prints**, até a mão direita estar no cabo, a esquerda no guarda-mão ou na bomba e a coronha no ombro. Mexa só nos números de `weapons.gd`. Rode o teste de novo a cada ajuste.
- [ ] **Passo 7: O Lucas aprova.** Mande as 4 prints para ele, salvas em `C:\Zombie\saidas\armas\pegada\`. Ajuste só o que ele apontar.
- [ ] **Passo 8: Rodar** `test_guns.gd`, `test_flashlight.gd`, `test_rig_check.gd`, `test_soldier_profiles.gd` e `test_soldier_override.gd`. Esperado: `OK`.
- [ ] **Passo 9: Commit.** `git add scripts/soldier_rig.gd scripts/weapons.gd scripts/player.gd tools/weapon_pose_shots.gd tools/tests/test_guns.gd tools/tests/test_flashlight.gd` e `git commit -m "Armas: soldado segura as 7 armas do jeito certo; a lanterna não clareia a arma"`

---

### Tarefa 4: Pistola + uma principal, tecla de teste, HUD e munição que cai

**Arquivos:**
- Modificar:
  - `scripts/player.gd`, `scripts/main.gd` (só a condição do drop), `scripts/pickup.gd`, `scripts/game_input.gd`
  - `scripts/hud/hud_aim.gd`, `scripts/hud/hud_corners.gd`, `scripts/hud/hud_logic.gd` (`ammo_state`) e `scripts/hud/hud_screens.gd` (a linha da lista de teclas)
- Teste: `tools/tests/test_weapon_slots.gd` (novo); acrescentar verificações em `test_weapon_keys.gd`, `test_hud_logic.gd`, `test_hud_screens.gd` e `test_hud_layout.gd`

**Interfaces:**
- Produz em `Player`:
  - `const WEAPONS := Weapons.TABLE`: o HUD continua lendo `Player.WEAPONS`
  - `var primary := "rifle"`; `weapon` é sempre `"pistol"` ou `primary`
  - `ammo`, `reserve` e `max_reserve` passam a ter **as 7 armas**, montados da tabela: `ammo = mag`, `reserve = start_reserve`, `max_reserve = max_reserve`. Pistola e M4 ficam como hoje.
  - `func give_primary(id: String) -> bool`:
    - devolve falso (e não muda nada) se `id` não for principal
    - senão: `primary = id`, pente e reserva da arma cheios, cancela a recarga e troca para ela
    - a troca é direta (`weapon = id`, `rig.set_weapon(id)` e `_fire_cd = 0.25`): **não** passa pelo `_switch`, que recusa trocar durante a granada. Assim, `weapon` nunca fica com uma arma que não é a pistola nem a principal.
    - o plano 3 (loja) usa esta mesma função
  - `func add_primary_ammo() -> int`: soma `drop` na reserva da principal, até `max_reserve`, e devolve quanto entrou de verdade
  - **Sai** `add_ammo`
  - teclas: `weapon_1` → pistola; `weapon_2` → `primary`; `weapon_next` alterna entre as duas
  - ação nova `weapon_debug` (tecla `KEY_T`, em `GameInput`): se `main.dev_run`, chama `give_primary(Weapons.next_primary(primary))`; senão, nada
- **Munição que cai:**
  - em `main.gd`, a condição do drop passa a ser `player.reserve[player.primary] < player.max_reserve[player.primary]`
  - em `pickup.gd`: `n = player.add_primary_ammo()` e `main.notify(Weapons.drop_text(player.primary, n))`
- **HUD:**
  - `HudLogic.ammo_state(ammo: int, reloading: bool, mag := 30) -> String`: "acabando" quando `ammo <= mini(LOW_AMMO, mag / 3)`. Os testes de hoje continuam valendo com o `mag` padrão.
  - `hud_aim` passa o `mag` da arma.
  - `HudCorners.weapon_width(vs: Vector2, name: String, res_txt: String) -> float`: a largura do nome (no tamanho maior, o do pisca da troca) + 10 × s + a largura da reserva, com a mesma fonte e a mesma escala `s` que o desenho do canto usa. O desenho passa a usar esta função, para os dois nunca ficarem diferentes.

- [ ] **Passo 1: Escrever os testes.**
  - **`test_weapon_slots.gd`** (monta o `main.tscn`):
    - **Começo:** `primary == "rifle"`, `weapon == "rifle"`, `ammo` e `reserve` têm as 7 chaves, e `reserve["rifle"] == 180`.
    - **`give_primary("ak")`:** devolve verdadeiro; `weapon == "ak"`, `ammo["ak"] == 30` e `reserve["ak"] == 300`.
    - **`give_primary("pistol")` e `give_primary("xyz")`:** devolvem falso e nada muda.
    - **Durante a granada:** com `state = "throw"`, `give_primary("bullpup")` deixa `weapon == "bullpup"`.
    - **Com a pistola na mão:** `_switch("pistol")` e `give_primary("shotgun")` deixam `weapon == "shotgun"`.
    - **Tecla T:**
      - com `main.dev_run = false`, `Input.action_press("weapon_debug")` por 2 quadros não muda a `primary`
      - com `dev_run = true`, cada toque passa para a próxima da ordem, e 6 toques voltam para a primeira
    - **Caixa de munição:**
      - `give_primary("shotgun_combat")`, `reserve = 0` e `add_primary_ammo() == 10`
      - com a reserva cheia, devolve 0 e a reserva não passa de 64
    - **Drop:** com a reserva da principal cheia, 200 mortes (`_on_zombie_killed` com um zumbi falso, como faz o `test_hud_hooks`) não criam nenhuma caixa de munição.
  - **`test_weapon_keys.gd`:** depois de `give_primary("bullpup")`, a tecla 2 escolhe `"bullpup"` e Q alterna entre pistola e bullpup.
  - **`test_hud_logic.gd`:**
    - `ammo_state(2, false, 6) == "low"` e `ammo_state(3, false, 6) == "ok"`
    - `ammo_state(4, false, 12) == "low"` e `ammo_state(5, false, 12) == "ok"`
  - **`test_hud_screens.gd`:** a linha das teclas é `["1 / 2", "PISTOLA / ARMA PRINCIPAL"]`.
  - **`test_hud_layout.gd`:** nas 3 resoluções, para cada `name` da tabela, `HudCorners.weapon_width(vs, name, "360") <= vs.x * 0.45`.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Rodar** os testes desta tarefa, mais `test_hud_hooks.gd`, `test_intro.gd`, `test_phases_game.gd` e `test_fx_tracer.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add` dos arquivos da tarefa e `git commit -m "Armas: pistola + uma principal, tecla T de teste, munição da arma principal"`

---

### Tarefa 5: Tiro de cada tipo (bagos, distância, empurrão, bomba)

**Arquivos:**
- Modificar: `scripts/player.gd` (`_shoot` e a bomba depois do tiro), `scripts/zombie.gd` (`take_damage`), `scripts/tracer.gd` (estilo novo)
- Teste: `tools/tests/test_weapon_shooting.gd` (novo); atualizar `test_fx_tracer.gd`

**Interfaces:**
- **`Zombie.take_damage(amount: float, dir: Vector3, at: Vector3, knock := 1.6) -> void`:** o empurrão passa a ser `dir * knock`. Quem chama com 3 argumentos continua igual.
- **`Tracer.STYLES["pellet"]`** `= {"speed": 180.0, "bolt_len": 1.6, "bolt_width": 0.04, "trail_width": 0.012, "glow": 0.8}`.
- **`Player._shoot()`** usa a tabela:
  - `rate`, `recoil`, `shake`, `volume`, `sound`, `knock` e `tracer`
  - escopetas:
    - leque e soma por infectado (Regras gerais)
    - dano de cada bago × `Weapons.falloff(w, distância)`
    - **no máximo 3 traços por tiro**: os bagos 0, 4 e 7
    - um só `hit_enemy.emit()` se algum bago acertou
  - o pente gasta 1 por tiro
  - o resto (dispersão, flash, `fired`) fica igual
- **Bomba depois do tiro:**
  - `const PUMP_ANIM := 0.42` (casa com o som da bomba: puxar perto de 0,18 s e voltar perto de 0,38 s)
  - `func pump_progress() -> float`: de 0 a 1 durante os 0,42 s depois de um tiro com `pump_after_shot`; senão, 0
  - o som `"pump"` toca uma vez, quando passam 0,08 s do tiro
  - o `Player` passa `rig.pump = pump_progress()` a cada quadro; a Tarefa 7 usa

- [ ] **Passo 1: Escrever `test_weapon_shooting.gd`.**
  - **Como montar:** `main.tscn`, com o soldado parado em (0, 0, 0).
    - Crie os infectados como faz o `test_zombie_new.gd`.
    - Espere o estado `"chase"`: a colisão só liga depois de levantar.
    - Depois, zere `speed` e ponha `hp = 1000`.
    - Aponte a mira com `player.aim_point` e ponha `player.spread_bonus = 0.0` antes de cada tiro.
    - Conte os `"hit"` pelo sinal `main.sfx.played`.
  - **Verificações:**
    - **M4, infectado a 3 m na mira:** um `_shoot()` tira exatamente 26 de vida e toca 1 `"hit"`.
    - **Escopeta (`give_primary("shotgun")`), infectado a 3 m na mira:** um `_shoot()` tira **exatamente 176** (os 8 bagos), toca **1** `"hit"`, o pente vai de 6 para 5 e no máximo 3 traços ficam ativos.
    - **Empurrão:** logo depois desse tiro, `z._knock.length()` fica perto de 3,0; com a M4, perto de 1,6.
    - **Dois infectados a 4 m, um 0,5 m à esquerda e outro 0,5 m à direita da mira:** em 10 tiros seguidos (voltando o hp a 1000 e o pente a cheio entre eles), **os dois** perdem vida em todos.
    - **Distância:** um infectado a 18 m na mira perde no máximo `176 × 0,7` e mais que 0.
    - **Bomba:**
      - escopeta: 0,3 s depois do tiro tocou exatamente 1 `"pump"`, e `pump_progress()` passou por valores entre 0 e 1
      - escopeta de combate: nenhum `"pump"`
      - escopeta com 1 no pente: o tiro que esvazia não toca `"pump"` nos 0,3 s seguintes (a recarga começa sozinha e a bomba fica para o fim dela)
  - **Em `test_fx_tracer.gd`:** o estilo esperado do traço do soldado passa a ser `Weapons.TABLE[main.player.weapon]["tracer"]`.
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Rodar** `test_weapon_shooting.gd`, `test_fx_tracer.gd`, `test_tracer.gd`, `test_zombie_new.gd` (com `--fixed-fps 60`), `test_zombie_crawler.gd` e `test_weapon_slots.gd`. Esperado: todos `OK`.
- [ ] **Passo 5: Commit.** `git add scripts/player.gd scripts/zombie.gd scripts/tracer.gd tools/tests/test_weapon_shooting.gd tools/tests/test_fx_tracer.gd` e `git commit -m "Armas: tiro de cada arma, leque da escopeta com golpe único por infectado"`

---

### Tarefa 6: Recarga de verdade (lógica)

**Arquivos:**
- Criar: `scripts/reloader.gd`
- Modificar: `scripts/player.gd`, `scripts/hud/hud_aim.gd` (recarga da escopeta)
- Teste: `tools/tests/test_reloader.gd` e `tools/tests/test_weapon_reload.gd` (novos)

**Interfaces:**
- Produz `class_name Reloader extends RefCounted`:
  - `func start(w: Dictionary, ammo: int, reserve: int) -> bool`:
    - monta os passos das Regras gerais para o `kind` de `w`
    - devolve falso (sem passos) se `ammo >= mag` ou `reserve == 0`
    - `reserve < 0` é infinita
    - escopeta: o número de cartuchos é `mag - ammo`, limitado à reserva
  - `func active() -> bool`, `func step() -> String` (`""` quando parado)
  - `func step_progress() -> float` (de 0 a 1 dentro do passo) e `func progress() -> float` (de 0 a 1 na recarga toda)
  - `func interrupt() -> void`: só nas escopetas (nos outros tipos, nada); termina o passo atual e descarta os `shell` seguintes
  - `func cancel() -> void`
  - `const SOUND_AT` (Regras gerais)
  - `func tick(delta: float) -> PackedStringArray`: os acontecimentos deste tick, em ordem: `"sound:<passo>"` quando o passo passa do seu momento de som e `"<passo>"` quando ele termina (um `tick` grande pode trazer vários)
- Muda em `Player`:
  - `var reloader := Reloader.new()`; saem `_reload_t` e `_finish_reload`
  - `_start_reload()` continua existindo (o `hud_shots` usa) e chama `reloader.start(WEAPONS[weapon], ammo[weapon], reserve[weapon])`
  - `is_reloading()` = `reloader.active()`; `reload_progress()` = `reloader.progress()`
  - `func cancel_reload() -> void`: cancela e limpa o tiro da fila
  - **é chamada** ao trocar de arma, em `give_primary`, ao morrer e em `refill_for_phase` (do plano 1, que hoje zera `_reload_t`)
  - a cada quadro, para cada passo terminado:
    - `mag_in`: enche o pente com a reserva, do jeito do `_finish_reload` de hoje
    - `shell`: +1 no pente e -1 na reserva, se ela não for infinita; se a reserva já estiver em 0, não soma
    - para cada `"sound:<passo>"`, toca `snd_prefix + passo` a -4 dB
  - **interromper (escopetas):**
    - um clique de tiro com `is_reloading()`, `ammo >= 1` e `kind == "shotgun"` chama `reloader.interrupt()` e marca `_fire_queued = true`
    - quando a recarga acaba, se `_fire_queued`, o estado é `"aim"` e os controles não estão travados: atira (`_shoot()`) e limpa
  - o `Player` passa `rig.reload_step = reloader.step()` e `rig.reload_t = reloader.step_progress()` a cada quadro
- **HUD (`hud_aim`):** durante a recarga de uma escopeta, o anel mostra `ammo / mag` em amarelo e o número da munição aparece em amarelo, para o jogador ver os cartuchos entrando. "RECARREGANDO" continua. Pistola e fuzis ficam como hoje.

- [ ] **Passo 1: Escrever `test_reloader.gd`** (sem cena; `w = Weapons.TABLE[...]`; "rodar até o fim" = `tick(0.01)` repetido, juntando os acontecimentos; nas listas de passos abaixo, tire os `"sound:..."`):
  - **M4 com 10 no pente e 100 de reserva:** passos `["mag_out", "pouch", "mag_in", "back"]`, tempo total 1,9 ± 0,02, e no fim `active() == false`.
  - **M4 vazia:** `["mag_out", "pouch", "mag_in", "bolt", "back"]`, total 2,3 ± 0,02.
  - **Sons na ordem certa (M4 vazia, lista completa):** `["sound:mag_out", "mag_out", "pouch", "sound:mag_in", "mag_in", "sound:bolt", "bolt", "back"]`; o `"sound:mag_out"` chega perto de 0,19 s (0,4 × 0,475).
  - **Não começa:** M4 com 30 no pente → `start` falso; reserva 0 → falso.
  - **Pistola com reserva -1:** começa normalmente.
  - **Escopeta com 2 de 6 e reserva 48:** 4 × `shell` + `back`, total 1,9 ± 0,02.
  - **Escopeta vazia:** 6 × `shell` + `pump` + `back`, total 3,2 ± 0,02.
  - **Escopeta vazia com reserva 3:** 3 × `shell` + `pump` + `back`.
  - **Interromper no meio do 2º `shell` (escopeta vazia):** os passos terminados são `["shell", "shell", "pump", "back"]`.
  - **`interrupt()` numa M4:** não muda nada.
  - **`progress()`:** nunca diminui e chega a 1 no fim.
  - **`tick(10.0)`:** devolve todos os passos, em ordem.
  - **`cancel()`:** `active() == false` e `step() == ""`.
- [ ] **Passo 2: Escrever `test_weapon_reload.gd`** (`main.tscn`; contar sons pelo `main.sfx.played`):
  - **M4 com 10 no pente e 100 de reserva, `_start_reload()` e 2,0 s:** pente 30, reserva 80; tocaram `mag_out` e depois `mag_in`, sem `bolt`.
  - **M4 vazia:** também toca `bolt`, depois do `mag_in`.
  - **Trocar para a pistola no meio** (antes do `mag_in`): o pente da M4 continua 10, a reserva 100 e `is_reloading()` é falso.
  - **`refill_for_phase()` no meio da recarga:** não está mais recarregando e o pente está cheio.
  - **Morrer no meio** (`take_damage(999)`): não está mais recarregando.
  - **Granada no meio:** a recarga continua durante o arremesso (como hoje) e termina com o pente cheio; a soma fecha.
  - **Pausa (Esc) no meio:** com `get_tree().paused = true` por 60 quadros, `reloader.progress()` não muda.
  - **Escopeta vazia, interrompida depois do 1º cartucho:**
    - `give_primary("shotgun")`, `ammo = 0` e `_start_reload()`
    - espere até `ammo == 1`; aperte `"shoot"` por 2 quadros (`Input.action_press`/`release`)
    - no fim: tocou exatamente 1 `"shotgun"` (o tiro da fila) depois do último `"shell"`; `ammo == (cartuchos que entraram) - 1`; `is_reloading()` falso
  - **Escopeta vazia com clique antes de qualquer cartucho:** não interrompe; a recarga carrega os 6.
  - **A soma não muda:** em todos os casos acima, `ammo + reserve` da arma no fim é igual ao do começo menos os tiros dados.
- [ ] **Passo 3: Rodar e ver falhar.**
- [ ] **Passo 4: Implementar.**
- [ ] **Passo 5: Rodar** os dois testes novos, mais `test_weapon_shooting.gd`, `test_weapon_slots.gd`, `test_phases_game.gd`, `test_intro.gd`, `test_hud_hooks.gd` e `test_hud_logic.gd`. Esperado: todos `OK`.
- [ ] **Passo 6: Commit.** `git add scripts/reloader.gd scripts/player.gd scripts/hud/hud_aim.gd tools/tests/test_reloader.gd tools/tests/test_weapon_reload.gd` e `git commit -m "Armas: recarga de verdade por tipo (pente, cartucho a cartucho, ferrolho, bomba)"`

---

### Tarefa 7: As mãos fazem a recarga

**Arquivos:**
- Modificar: `scripts/soldier_rig.gd`, `tools/weapon_pose_shots.gd` (casos de recarga)
- Teste: `tools/tests/test_weapon_rig.gd` (novo)

**Interfaces:**
- Produz em `SoldierRig`:
  - `var reload_step := ""`, `var reload_t := 0.0` e `var pump := 0.0`, preenchidos pelo `Player`
  - `var reload_hand: Node3D`: filho do rig, como o `grenade_hand`
  - **sai o balanço** (`sin(_reload_t * 9.0)`) da pose `reload`
- **Alvo da mão esquerda no IK**, decidido a cada quadro:
  - jogando granada → `grenade_hand`
  - senão, `state == "reload"` e `reload_step != ""` → `reload_hand`
  - senão → `l_target`
  - generalize o `_left_on_grenade` de hoje e só troque o alvo quando ele mudar
- **Caminho da mão em cada passo.** Pontos no espaço do rig:
  - `hand_point(...)`, da Tarefa 3
  - `mag_down = mag + (0, -0.12, 0)`, `bolt_back = bolt + (0, 0, 0.07)` e `left_back = left + (0, 0, 0.09)`, os três somados no espaço da arma
  - `VEST = base + (-0.14, -0.20, -0.16)` e `BELT = base + (-0.20, -0.48, -0.04)`, com `base = Vector3(0, chest.y, chest.z * 0.5)`, igual à pose da arma

  Cada passo sai da posição da mão no começo dele e passa pelos pontos nos tempos indicados (`smoothstep` em cada trecho):

  | passo | pontos (tempo do passo) |
  |---|---|
  | `mag_out` | `mag` (0,4) → `mag_down` (1,0) |
  | `pouch` | `VEST` (0,5) → `mag_down` (1,0) |
  | `mag_in` | `mag` (1,0) |
  | `bolt` | `bolt` (0,4) → `bolt_back` (0,7) → `bolt` (1,0) |
  | `shell` | `BELT` (0,4) → `port` (1,0) |
  | `pump` | `left` (0,3) → `left_back` (0,65) → `left` (1,0) |
  | `back` | `left` (1,0) |

  - **Suavizar:** `reload_hand.position` vai até o alvo com `1 - exp(-delta * 30)`. Assim, a troca de passo nunca dá pulo.
  - **Bomba depois do tiro:** fora da recarga, o `l_target` recua `0.09 × sin(PI × pump)` no eixo +Z da arma.

- [ ] **Passo 1: Escrever `test_weapon_rig.gd`** (`SoldierRig` solto, como o `test_guns.gd`; 40 `update_rig(1/60)` depois de cada mudança):
  - **AK, `reload` e `mag_in` com `reload_t = 1.0`:** `reload_hand` a até 3 cm de `hand_point("mag")`.
  - **AK, `pouch` com `reload_t = 0.5`:** a até 3 cm de `VEST`.
  - **Escopeta, `shell` com 0,4:** a até 3 cm de `BELT`; com 1,0, a até 3 cm de `hand_point("port")`.
  - **Alvo do IK:**
    - durante a recarga, é o `reload_hand`
    - com `reload_step = ""` e `state = "aim"`, volta a ser o `l_target`
    - jogando granada, é o `grenade_hand`, mesmo no meio da recarga
  - **Bomba:**
    - escopeta, `aim`, `pump = 0.5`: o `l_target` fica a 9 cm (± 1 cm) de onde fica com `pump = 0`
    - com `pump = 0` de novo, volta (± 1 mm)
  - **A mão não fica solta:** depois de uma recarga inteira de cada arma (passos em ordem, `reload_t` de 0 a 1), com `reload_step = ""` e 40 quadros, o alvo do IK é o `l_target`, que está em `hand_point("left")` (± 1 mm).
- [ ] **Passo 2: Rodar e ver falhar.**
- [ ] **Passo 3: Implementar.**
- [ ] **Passo 4: Prints da recarga.**
  - Acrescente ao `weapon_pose_shots.gd` uma segunda imagem por vista, `recarga_<vista>.png`, com estes casos:
    - AK: `mag_out` 1,0, `pouch` 0,5, `mag_in` 1,0 e `bolt` 0,7
    - bullpup: `mag_out` 1,0 e `mag_in` 1,0
    - escopeta: `shell` 0,4, `shell` 1,0 e `pump` 0,65
    - pistola: `mag_in` 1,0 e `bolt` 0,7
  - Ajuste `VEST`, `BELT` e os pontos de `hands` só se a mão atravessar o corpo ou errar a arma.
- [ ] **Passo 5: O Lucas aprova.** Mande as prints, salvas em `C:\Zombie\saidas\armas\recarga\`. Diga a ele que, no jogo, o movimento é rápido (de 1,9 a 2,5 s nos fuzis) e que ele vai ver isso jogando depois da revisão.
- [ ] **Passo 6: Rodar** `test_weapon_rig.gd`, `test_guns.gd`, `test_weapon_reload.gd` e `test_rig_check.gd`. Esperado: `OK`.
- [ ] **Passo 7: Commit.** `git add scripts/soldier_rig.gd tools/weapon_pose_shots.gd tools/tests/test_weapon_rig.gd` e `git commit -m "Armas: mão esquerda faz a recarga (pente, colete, ferrolho, cartucho, bomba)"`

---

### Tarefa 8: Fechar a parte

**Arquivos:**
- Modificar: `LEIA-ME.md`, `tools/fx_shots.gd` (a lista `_weapon_list` ganha `"shotgun"`, trocando com `give_primary`) e `tools/hud_shots.gd` (print novo `troca_escopeta_recarga`: `give_primary("shotgun")`, `ammo = 2`, `_start_reload()` e foto depois de 40 quadros)

- [ ] **Passo 1: `LEIA-ME.md`.**
  - Na Estrutura, acrescente:
    - `scripts/weapons.gd` → tabela das 7 armas (força, munição, modelo e onde as mãos seguram)
    - `scripts/reloader.gd` → os passos da recarga de cada tipo de arma
  - Embaixo do `Jogar fase.bat`, acrescente: `No Jogar fase.bat, a tecla T troca a arma principal (só para testar).`
- [ ] **Passo 2: Rodar todos os testes de `tools/tests/`.** Esperado: todos `OK`.
- [ ] **Passo 3: Rodar** o `tools/hud_shots.gd` (1600×900) e o `tools/fx_shots.gd`, e olhar as prints: nada cortado ou sobreposto.
- [ ] **Passo 4: Jogo de verdade, rápido.** Rode o `tools/playtest.gd` do jeito que o topo dele explica e confira que não aparece erro no console.
- [ ] **Passo 5: Commit.** `git add LEIA-ME.md tools/fx_shots.gd tools/hud_shots.gd` e `git commit -m "Armas: LEIA-ME e prints"`
- [ ] **Passo 6: Lembrar o Lucas da revisão** (obrigatório, pedido dele). Ainda **não** peça para ele jogar. Diga a ele exatamente isto:
  > Terminei a parte 2 (armas na mão), no ramo `armas-na-mao`. Antes de você jogar, abra uma conversa com o Opus e peça: "revise o ramo armas-na-mao procurando bugs, seguindo o plano planos/2026-12-17-armas-na-mao-plano.md". Depois da revisão, você joga e aprova.

  Não faça merge nem push.

---

## Depois da revisão do Opus: o Lucas joga
Esta parte é conduzida por quem estiver com o Lucas depois da revisão.
- **Testes do Lucas:**
  - pelo `Jogar fase.bat` (fase 2, por exemplo), apertar **T** para passar pelas 6 armas principais e, em cada uma: atirar, recarregar com o pente cheio pela metade e com ele vazio, trocar para a pistola e voltar
  - na escopeta: esvaziar, recarregar e clicar no meio para parar e atirar
  - escopeta de perto contra a horda colada (deve derrubar mais de um) e de longe (deve perder força)
  - pegar caixas de munição com cada arma
- **Perguntas:**
  - Alguma arma está forte ou fraca demais?
  - A recarga parece de verdade?
- **Ajustes:**
  - números de arma: só na `Weapons.TABLE`; depois, rodar `test_weapons_table.gd`, que confere "a principal mais forte que a pistola"
  - pegada ou mão: só nos `hands` e `offset`, com as prints de novo
  - `git add scripts/weapons.gd` (e os testes, se os números esperados mudaram) e `git commit -m "Armas: ajuste depois de jogar"`
- **Quando ele aprovar:** a próxima parte é a loja e o dinheiro (plano 3): `planos/2026-12-17-loja-dinheiro-plano.md`. Numa conversa nova com o Sonnet, o Lucas pede: "execute o plano planos/2026-12-17-loja-dinheiro-plano.md". A ordem completa está em "Ordem dos planos", no desenho.
