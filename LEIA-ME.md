# Tiro Zombie (protótipo)

Shooter top-down 3D de horda de zumbis, feito no **Godot 4.7**.
Começa com 1 zumbi e **cada zumbi morto faz nascer +2**.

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
| Botão esquerdo | atirar (M4 automática, pistola semi) |
| Shift | correr — arma vai pra cima e **não atira** |
| C / Ctrl / Espaço (correndo) | deslizar |
| R | recarregar |
| 1 / 2 / Q / roda do mouse | pistola / M4 |
| G ou botão direito | granada (cai onde está a mira) |
| Esc | pausa — Enter recomeça depois de morrer |

## Infectados

A cada dez nascimentos, os cinco tipos aparecem em ordem aleatória.

| Inimigo | Vida base | Quantidade em cada 10 |
|---|---:|---:|
| Zombiegirl | 100 | 3 |
| Romero | 100 | 3 |
| Parasite | 200 | 1 |
| Pumpkinhulk | 300 | 1 |
| Cachorro zumbi | 65 | 2 |

A vida dos novos inimigos aumenta 1,5% da base por abate, até o limite de 60% de bônus.
O cachorro sempre corre e é o mais rápido da horda. Mire no corpo dele para o soldado baixar o tiro.
Quando morre por granada, ele cai de lado. Os humanoides podem continuar rastejando por alguns segundos.

## Estrutura
- `scenes/main.tscn` → cena principal (o resto é montado por código)
- `scripts/main.gd` → câmera, horda (+2 por morte), granadas
- `scripts/intro.gd` → abertura da história do fungo (câmera sobre a arena, texto e faixas de cinema; qualquer tecla pula; só na primeira partida)
- `scripts/arena/` → a arena, um arquivo por assunto: `arena_layout.gd` (tabela com a posição de tudo), `arena.gd` (monta muros, obstáculos e decoração), `arena_ground.gd` (chão de asfalto e chão de fora), `arena_lighting.gd` (luzes, postes, névoa e partículas), `arena_navigation.gd` (por onde os zumbis contornam os obstáculos), `arena_vegetation.gd` (mato e árvores)
- `scripts/player.gd` → jogador, armas, stamina, deslizar
- `scripts/soldier_rig.gd` → soldado do Mixamo: animações + arma nas mãos (IK) + poses (perfil de ossos no topo do arquivo)
- `scripts/pose_overlay.gd` → pose de deslizar feita por código
- `scripts/zombie.gd` → vida, tamanho, colisão, velocidade e comportamento dos infectados
- `scripts/zombie_look.gd` → escala dos modelos e animações compartilhadas por tipo
- `assets/models/infectados/` → cinco modelos GLB com texturas, esqueletos e animações
- `assets/models/zombie2/` → originais do zumbi anterior, preservados fora da importação pelo arquivo `.gdignore`
- `scripts/hud.gd` + `scripts/hud/` → HUD "quarentena": `hud_style.gd` (cores e letra), `hud_logic.gd` (tempos e estados), `hud_tape.gd` (fita do topo), `hud_aim.gd` (mira e fôlego), `hud_corners.gd` (vida e arma), `hud_screens.gd` (teclas, pausa, morte)
- `scripts/fx.gd`, `scripts/sfx.gd` → efeitos e sons (os arquivos de som ficam em `assets/sounds`)
- `tools/` → testes automáticos (bot que joga sozinho e tira prints)
- `assets/models/arena/` → modelos da arena (caminhão, barris, árvores...)
- `assets/CREDITS.txt` → origens e licenças dos modelos e dos sons
