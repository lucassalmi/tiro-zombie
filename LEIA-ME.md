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
| Botão esquerdo | atirar (M4 automática, pistola e shotgun semi) |
| **Ctrl** | **agachar** — a arma desce e a mira fica mais firme |
| Shift | correr — arma vai pra cima e **não atira** |
| C / Espaço (correndo) | deslizar |
| R | recarregar |
| 1 / 2 / 3 / Q / roda do mouse | pistola / M4 / shotgun |
| G ou botão direito | granada (cai onde está a mira) |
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

| Arma | Pente | Dano | Observação |
|---|---:|---:|---|
| Pistola | 12 | 34 | semi, sempre tem |
| M4 | 30 | 26 | automática |
| **Shotgun** | 7 | 23 × 9 bolinhas | leque; perde força de 7 m a 24 m (até 30%); bombeia sozinha |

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
- `scripts/player.gd` → jogador, armas, stamina, deslizar e agachar
- `scripts/soldier_rig.gd` → soldado do Mixamo: animações + arma nas mãos (IK) + poses
- `scripts/pose_overlay.gd` → poses de deslizar e de agachar feitas por código
- `scripts/zombie.gd` → vida, tamanho, colisão, velocidade, rastejar e rastro de sangue
- `scripts/zombie_look.gd` → escala dos modelos e animações compartilhadas por tipo
- `scripts/hud.gd` + `scripts/hud/` → HUD "quarentena": `hud_style.gd` (cores e letra), `hud_logic.gd` (tempos e estados),
  `hud_tape.gd` (fita do topo e o aviso de onda), `hud_aim.gd` (mira e fôlego), `hud_corners.gd` (vida e arma),
  `hud_screens.gd` (teclas, pausa, morte), `hud_minimap.gd` (o minimapa)
- `scripts/fx.gd`, `scripts/sfx.gd` → efeitos e sons (os arquivos de som ficam em `assets/sounds`)
- `tools/` → testes automáticos (bot que joga sozinho e tira prints) e as ferramentas de mapa
- `assets/models/base/`, `assets/models/mercado/` → os dois mapas
- `assets/models/arena/` → modelos soltos da arena (caminhão, barris, mato...)
- `assets/CREDITS.txt` → origens e licenças dos modelos e dos sons

## Testes

Rodam sem abrir janela e devolvem 0 quando passa tudo:

```
godot --headless --path . --fixed-fps 60 -s res://tools/tests/test_ondas.gd
```
