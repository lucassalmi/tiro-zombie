# Tiro Zombie (protótipo)

Jogo 3D de sobrevivência a ondas de zumbis, feito no **Godot 4.7**.

- **`Jogar Rodovia.bat`** abre direto a Rodovia 209 em terceira pessoa. No editor, abra `scenes/rodovia.tscn` e aperte F6.
- **`Jogar.bat`** mantém a visão de cima e o menu da base militar e do mercado.

## Rodovia 209

Use o mouse para girar a câmera e mirar no centro da tela. O **W** anda para a frente da câmera. **Esc** pausa e libera o mouse. Aperte de novo para voltar.
Perto de paredes e grades a câmera se aproxima. Se ficar sem espaço, o soldado fica transparente até a câmera poder recuar.

As rampas nas pontas do viaduto levam às pistas inferiores. O radar gira com a câmera, mostra os itens em verde e indica com uma seta quando o inimigo está em outro nível.
Dá para mirar para baixo e acertar os cachorros em pé. Agachar continua ajudando na precisão.
As ondas e as armas são as mesmas dos outros mapas. O recorde da rodovia fica em `user://recorde_rodovia.txt`.

## Como jogar
- Precisa do **Godot 4.7** instalado (use a mesma versão em todos os PCs pra não bagunçar os arquivos do projeto):
  `winget install --id GodotEngine.GodotEngine --exact --version 4.7.2`
- Clique duas vezes em `Jogar.bat` (ou abra o projeto no Godot com `Abrir no Godot.bat` e aperte F5).
  Na primeira execução, o Godot precisa importar os modelos, sons e texturas. O `Jogar.bat` espera essa preparação terminar antes de abrir o jogo.
- Os `.bat` acham o Godot sozinhos (`tools/achar-godot.bat`): procuram a instalação do winget, a pasta Downloads e o PATH.
  Se o seu Godot estiver em outro lugar, crie a variável de ambiente `GODOT_EXE` com o caminho do `.exe`.

| Tecla | Ação |
|---|---|
| WASD | mover |
| Mouse | mirar |
| Botão esquerdo | atirar (UZI e M4 automáticas, calibre 12 e sniper semi) — com a granada escolhida, arremessa |
| **Botão direito** | **mirar** — anda mais devagar, o tiro fica certeiro e a sniper abre a luneta |
| **Espaço** | **pular** (gasta fôlego) |
| **Ctrl** | **agachar** — a arma desce, a mira fica mais firme e o soldado passa por baixo de coisa baixa |
| Shift | correr — arma vai pra cima e **não atira** |
| **C** (correndo) | **deslizar** |
| R | recarregar |
| 1 / 2 / 3 / 4 | UZI / M4 / CALIBRE 12 / SNIPER |
| **5 ou G** | **granada** — ela é escolhida como se fosse uma arma; o arremesso é no botão esquerdo |
| Q / roda do mouse | passa de uma pra outra (a granada entra na roda) |
| Esc | pausa — Enter recomeça depois de morrer |

### Como acertar o cachorro na visão de cima
O cachorro zumbi é baixo: em pé o soldado segura a arma a 1,35 m e o tiro passa **por cima** das costas dele.
Agachado no **Ctrl** a arma desce pra 0,72 m e o tiro pega. Agachado você anda devagar, então saiba a hora.

## As ondas

A onda só acaba quando o último infectado dela morre. Entre uma e outra tem uma pausa curta,
e no fim de cada onda caem **munição e granada** perto do soldado.

| Onda | Nome | O que vem |
|---:|---|---|
| 1 | OS MAGROS | 12 magros (Zombiegirl e Romero) |
| 2 | A MATILHA | 14 cachorros — **agache** ou mire para baixo na rodovia |
| 3 | O GRANDÃO | 1 Parasite no meio de 14 magros |
| 4 | OS DOIS GRANDES | Parasite + Pumpkinhulk e 10 Romero |
| 5 | A HORDA | 24 magros e 6 cachorros |
| 6 | MATILHA E GRANDÃO | 16 cachorros, 1 Pumpkinhulk, 6 Romero |
| 7 | O CERCO | 2 Parasite, 2 Pumpkinhulk, 10 magros, 8 cachorros |
| 8 | QUARENTENA ROMPIDA | 46 infectados, os cinco tipos |

Da onda 9 em diante a lista **volta pra onda 5** e cada volta traz 35% mais bicho (aparece "+1", "+2"... no nome).
No máximo 34 infectados vivos ao mesmo tempo — o resto fica na fila e vai nascendo conforme você mata.
A vida dos novos aumenta 1,5% da base por abate, até o limite de 60% de bônus.

| Inimigo | Vida base |
|---|---:|
| Zombiegirl | 100 |
| Romero | 100 |
| Parasite | 200 |
| Pumpkinhulk | 300 |
| Cachorro zumbi | 65 |

O cachorro sempre corre e é o mais rápido da horda. Quando morre por granada, ele cai de lado.
Os humanoides podem continuar **rastejando** por alguns segundos, e deixam um **rastro de sangue** no chão.

## As armas

| Arma | Tecla | Pente | Dano | Observação |
|---|:--:|---:|---:|---|
| UZI | 1 | 25 | 19 | automática de mão, munição infinita — é a arma que sempre tem |
| M4 | 2 | 30 | 26 | automática |
| **CALIBRE 12** | 3 | 7 | 23 × 9 bolinhas | leque; perde força de 7 m a 24 m (até 30%); bombeia sozinha. **Na cabeça, arranca a cabeça** |
| **SNIPER** | 4 | 5 | 165 | tiro a tiro; no botão direito abre a **luneta** e dá zoom |
| Granada | 5 ou G | — | — | escolhida como arma; o botão esquerdo arremessa onde está a mira |

Os modelos das armas são do 8sianDude e do pack do Remington 870 — os créditos e as licenças estão em `assets/CREDITS.txt`.

**O sangue é líquido**: as gotas saem esticadas na direção do tiro, com uma névoa vermelha junto, e escorrem no chão.
Quando o **calibre 12 acerta a cabeça**, ela é recortada do próprio modelo do infectado, sai voando pingando sangue
e o pescoço solta um jato — o corpo cai na hora e não rasteja.

**As luzes dos postes falham quando um chefão chega perto** (Parasite ou Pumpkinhulk): de 30 m elas começam a dar
piscada, e coladas nele quase apagam. Quando o chefão morre ou se afasta, a luz volta sozinha.

## Os mapas

No começo aparece a **tela de escolha**. Os dois são de noite e **fora do muro é escuro total**.
O muro tem **brechas** — é por elas que os infectados entram, e elas piscam em vermelho no minimapa.

- **BASE MILITAR** — pátio cercado com hangares, alojamento, torre de holofote, guaritas, caça, caminhão e mísseis.
- **ESTACIONAMENTO DO MERCADO** — shopping fechado, vagas vazias e postes acesos.

O **minimapa** fica no canto de cima à direita: mostra o muro, as brechas, os prédios, os itens no chão,
os infectados (uma cor por tipo), quem está rastejando e pra onde o soldado está olhando.

Para conferir se um mapa tem algum problema (peça em cima de peça, brecha tapada, soldado nascendo dentro de um prédio):

```
godot --headless --path . -s res://tools/mapa_check.gd -- todos
godot --headless --path . -s res://tools/mapa_check.gd -- sugerir base
```

## Estrutura
- `scenes/main.tscn` → cena principal (o resto é montado por código)
- `scripts/main.gd` → câmera, ondas, granadas, drops e a escolha do mapa
- `scripts/menu.gd` → tela de escolha do mapa
- `scripts/waves.gd` → a tabela das ondas, a fila de quem nasce e a pausa entre elas
- `scripts/intro.gd` → abertura da história do fungo (qualquer tecla pula; só na primeira partida)
- `scripts/arena/` → a arena, um arquivo por assunto: `arena_layout.gd` (a porta de entrada, escolhe o mapa),
  `map_base.gd` e `map_mercado.gd` (as tabelas de cada mapa), `map_check.gd` (confere as tabelas),
  `arena.gd` (monta muros com brechas, cenário e peças), `arena_props.gd` (recorta as peças do modelo da base),
  `arena_ground.gd` (chão), `arena_lighting.gd` (luzes, postes e névoa), `arena_navigation.gd` (por onde os zumbis contornam), `arena_vegetation.gd` (mato)
- `scripts/player.gd` → jogador, armas, stamina, pular, deslizar, agachar e mirar
- `scripts/soldier_rig.gd` → soldado do Mixamo: animações + arma nas mãos (IK) + poses
- `scripts/pose_overlay.gd` → poses de deslizar e de agachar feitas por código
- `scripts/zombie.gd` → vida, tamanho, colisão, velocidade, rastejar, rastro de sangue e cabeça arrancada
- `scripts/zombie_look.gd` → escala dos modelos, animações compartilhadas e o recorte da cabeça
- `scripts/head_chunk.gd` → a cabeça arrancada voando (corpo rígido com pingos de sangue)
- `scripts/bone_shrink.gd` → some com o osso da cabeça no corpo que ficou
- `scripts/boss_lights.gd` → as luzes dos postes falhando quando um chefão chega perto
- `scripts/hud.gd` + `scripts/hud/` → HUD "quarentena": `hud_style.gd` (cores e letra), `hud_logic.gd` (tempos e estados),
  `hud_tape.gd` (fita do topo e o aviso de onda), `hud_aim.gd` (mira e fôlego), `hud_corners.gd` (vida e arma),
  `hud_screens.gd` (teclas, pausa, morte), `hud_minimap.gd` (o minimapa)
- `scripts/fx.gd`, `scripts/sfx.gd` → efeitos e sons (os arquivos de som ficam em `assets/sounds`)
  — o sangue é líquido: gotas esticadas na direção do voo, névoa vermelha e o jato do pescoço decepado
- `tools/` → testes automáticos (bot que joga sozinho e tira prints) e as ferramentas de mapa:
  `gun_axes.gd` (mede a arma e acha cano, empunhadura e pente), `gun_hands.gd` (renderiza o soldado segurando cada arma),
  `texture_shrink.gd` e `model_shrink.gd` (encolhem textura e modelo baixado)
- `assets/models/guns/` → as quatro armas (UZI, M4, calibre 12 e sniper)
- `assets/models/base/`, `assets/models/mercado/` → os dois mapas
- `assets/models/arena/` → modelos soltos da arena (caminhão, barris, mato...)
- `assets/CREDITS.txt` → origens e licenças dos modelos e dos sons

## Testes

Rodam sem abrir janela e devolvem 0 quando passa tudo:

```
godot --headless --path . --fixed-fps 60 -s res://tools/tests/test_ondas.gd
```

Alguns dos testes: `test_guns.gd` (as quatro armas nas mãos), `test_controles.gd` (pular, agachar, mirar e a granada
como arma), `test_cabeca.gd` (o calibre 12 arrancando a cabeça), `test_luz_chefao.gd` (os postes piscando com o chefão),
`test_ondas.gd`, `test_rodovia.gd`, `test_hud_*.gd` e `test_zombie_*.gd`.
O `test_base.gd` é só a base dos outros — não se roda ele sozinho.
