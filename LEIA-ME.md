# Tiro Zombie (protótipo)

Shooter top-down 3D de horda de zumbis, feito no **Godot 4.7**.
Começa com 1 zumbi e **cada zumbi morto faz nascer +2**.

## Como jogar
- Precisa do **Godot 4.7** instalado (use a mesma versão em todos os PCs pra não bagunçar os arquivos do projeto):
  `winget install --id GodotEngine.GodotEngine --exact --version 4.7.2`
- Clique duas vezes em `Jogar.bat` (ou abra o projeto no Godot com `Abrir no Godot.bat` e aperte F5).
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

## Estrutura
- `scenes/main.tscn` → cena principal (o resto é montado por código)
- `scripts/main.gd` → mapa teste, câmera, horda (+2 por morte), granadas
- `scripts/player.gd` → jogador, armas, stamina, deslizar
- `scripts/soldier_rig.gd` → animações do soldado + arma nas mãos (IK) + poses
- `scripts/pose_overlay.gd` → pose de deslizar feita por código
- `scripts/zombie.gd` → zumbi (nasce do chão, persegue, ataca, morre)
- `scripts/hud.gd`, `scripts/fx.gd`, `scripts/sfx.gd` → interface, efeitos e sons (os arquivos de som ficam em `assets/sounds`)
- `tools/` → testes automáticos (bot que joga sozinho e tira prints)
- `assets/CREDITS.txt` → origem dos modelos e dos sons (todos CC0)
