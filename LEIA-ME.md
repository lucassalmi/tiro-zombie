# Tiro Zombie (protótipo)

Shooter top-down 3D de horda de zumbis, feito no **Godot 4.7**.
Campanha de 7 fases: cada fase tem um total de infectados, e **cada um que você mata chama mais 2** até o total da fase sair. A fase 3 fecha com o primeiro chefe, **o Abominação**, e a fase 6 com **o Rei dos Esporos**. Morreu, volta **uma fase** (morreu na 6, joga a 5 inteira, começando pela loja dela, com o dinheiro e as armas que tinha lá; na fase 1, repete a 1).

## Como jogar
- Precisa do **Godot 4.7** instalado (use a mesma versão em todos os PCs pra não bagunçar os arquivos do projeto):
  `winget install --id GodotEngine.GodotEngine --exact --version 4.7.2`
- Clique duas vezes em `Jogar.bat` (ou abra o projeto no Godot com `Abrir no Godot.bat` e aperte F5).
- O jogo abre num menu com **JOGAR** e **VÍDEO** (mouse, setas ou W/S; Enter ou clique escolhe; Esc volta). Em VÍDEO a qualidade é **ALTA** (o visual completo) ou **DESEMPENHO** (mais leve, para quando travar ou a imagem falhar); a escolha fica guardada. O menu volta depois da vitória, não depois de morrer nem no `Jogar fase.bat`.
- Nas placas AMD RX 400/500 o jogo troca sozinho o jeito de suavizar as bordas (SMAA no lugar do MSAA), senão a imagem sai em blocos.
- Para testar uma fase direto: clique duas vezes em `Jogar fase.bat` e digite o número (não conta para o recorde).
- No `Jogar fase.bat`, a tecla T troca a arma principal (só para testar).
- No `Jogar fase.bat`, digite **3b** para começar já no chefe (o Abominação), com a AK, ou **6b** para começar já no Rei dos Esporos, com a bullpup grande. Com duas armas principais: **3b2** (AK + M4) e **6b2** (bullpup grande + bullpup).
- Os chefes têm mais vida para quem leva **duas** armas principais (depende de quais são); com uma só, a vida é a de sempre (Abominação 10.540, Rei 12.000). O golpe de mão dos dois tira **34** de vida: três derrubam.
- Depois dos 250 da fase 7 vem o resgate: 60 s até um helicóptero pousar num canto sorteado, uma seta amarela mostra onde, e chegar na porta termina a campanha com a cena final. No `Jogar fase.bat`, **7r** começa direto no resgate.
- A partir da fase 2, o Jogar fase.bat começa na loja, com o dinheiro das fases anteriores.
- Os infectados nascem **perto das 4 bocas de túnel nos muros, fora da tela** (mais chance no túnel mais perto de você), e a boca geme quando solta um. Parado em cima de uma boca, a horda vem dos outros túneis.
- Os `.bat` acham o Godot sozinhos (`tools/achar-godot.bat`): procuram a instalação do winget, as pastas Downloads, Desktop e Documentos (e as do OneDrive), `C:\Godot`, `Arquivos de Programas\Godot` e o PATH.
  Se não acharem, pedem para você **arrastar o `.exe` do Godot para a janela** e apertar Enter; o caminho fica guardado em `godot-caminho.txt` (só neste PC, não vai para o GitHub) e não pergunta de novo.
  Se quiser mudar de Godot, apague o `godot-caminho.txt` ou crie a variável de ambiente `GODOT_EXE` com o caminho do `.exe`.
- Na primeira vez, e de novo quando os arquivos do jogo mudam (por exemplo, uma versão nova copiada por cima da pasta antiga), o `Jogar.bat` prepara o jogo (converte modelos e sons) antes de abrir; leva um pouco. Sem mudança, abre direto.

| Tecla | Ação |
|---|---|
| WASD | mover |
| Mouse | mirar |
| Botão esquerdo | atirar (fuzis automáticos; pistola e escopetas, um tiro por clique) |
| Shift | correr — arma recolhida no peito e **não atira** |
| C / Ctrl / Espaço (correndo) | deslizar |
| R | recarregar |
| 1 / 2 / 3 / Q / roda do mouse | 1 pistola, 2 e 3 armas principais (a 3 só com o segundo espaço); Q e roda passam por todas |
| G ou botão direito | granada (cai onde está a mira) |
| Esc | pausa — Enter recomeça depois de morrer |

## Estrutura
- `scenes/main.tscn` → cena principal (o resto é montado por código)
- `scripts/main.gd` → câmera, horda (fases e +2 por morte), granadas
- `scripts/phases.gd` → tabela das 7 fases (total, força e quantos vivos)
- `scripts/spawn_picker.gd` → quem escolhe onde o infectado nasce: perto da boca de um túnel (mais chance no mais perto do soldado), fora da tela (também de onde a câmera vai estar quando a subida acabar, com o soldado andando) e longe do soldado
- `scripts/campaign.gd` → andamento da campanha (fase atual, +2 até o total, pausa entre fases, vitória)
- `scripts/checkpoint.gd` → o que você tinha ao chegar em cada loja, para voltar uma fase quando morre
- `scripts/shop.gd` → regras da loja entre as fases (dinheiro, o que está à venda, comprar, equipar, melhorar a pistola)
- `scripts/shop/` → tela da loja: `shop_view.gd` (a tela), `shop_card.gd` (cartão de arma), `shop_widgets.gd` (caixas, botões, barras e fita)
- `scripts/menu/main_menu.gd` → o menu do começo (JOGAR e VÍDEO)
- `scripts/intro.gd` → abertura da história do fungo (câmera sobre a arena, texto e faixas de cinema; qualquer tecla pula; só na primeira partida)
- `scripts/arena/` → a arena, um arquivo por assunto: `arena_layout.gd` (tabela com a posição de tudo), `arena.gd` (monta muros, obstáculos e decoração), `arena_fence.gd` (a cerca de arame em cima dos muros, com os postes de luz como postes da cerca), `arena_ground.gd` (chão de asfalto e chão de fora), `arena_lighting.gd` (céu, sol, luzes, postes, névoa e partículas), `arena_navigation.gd` (por onde os zumbis contornam os obstáculos), `arena_vegetation.gd` (mato e árvores), `tunnel_mouth.gd` (a boca de cada túnel nos muros: o modelo com as peças juntas por material, a colisão, a luz da entrada que falha, o fungo, a névoa, os esporos e o gemido) e `lamp_flicker.gd` (a falha da lâmpada, que o poste da arena e o túnel dividem)
- `scripts/arena/posto_kit.gd` → peças do posto militar (sacos de areia, concreto, cerca, caixotes, barris, caixa de munição), separadas dos modelos do Sketchfab
- `scripts/arena/day_cycle.gd` → as 7 horas do dia, uma por fase (do fim de tarde à noite fechada e ao amanhecer)
- `scripts/arena/fireflies.gd` + `firefly.gdshader` → os vaga-lumes (pequenos insetos que aparecem quando as luzes acendem)
- `scripts/arena/leaves.gd` + `leaf.gdshader` → as folhas secas que o vento leva (o voo inteiro é feito pela placa de vídeo)
- `scripts/player.gd` → jogador, armas, stamina, deslizar
- `scripts/weapons.gd` → tabela das 7 armas (força, munição, modelo e onde as mãos seguram)
- `scripts/reloader.gd` → os passos da recarga de cada tipo de arma
- `scripts/soldier_rig.gd` → soldado do Mixamo: animações + arma nas mãos (IK) + poses (perfil de ossos no topo do arquivo)
- `scripts/pose_overlay.gd` → pose de deslizar feita por código
- `scripts/zombie.gd` → zumbi (nasce do chão, persegue, ataca, morre; morto por granada vira metade e rasteja)
- `scripts/zombie_look.gd` → visual do zumbi: os 4 modelos da horda (o magro é o corredor), materiais e animações do Mixamo
- `scripts/zombie_eye_beam.gd` → feixe dos olhos: vermelho no magro e verde no Rei dos Esporos
- `scripts/zombie_head_raise.gd` → o magro levanta o rosto enquanto o feixe está aceso, para os olhos aparecerem de cima
- `scripts/hud.gd` + `scripts/hud/` → HUD "quarentena": `hud_style.gd` (cores e letra), `hud_logic.gd` (tempos e estados), `hud_tape.gd` (fita do topo), `hud_aim.gd` (mira e fôlego), `hud_corners.gd` (vida e arma), `hud_screens.gd` (teclas, pausa, morte)
- `scripts/boss/` → os chefes: `boss.gd` (o que todo chefe faz igual: subir, levar dano, morrer, o tapa e o andar), `boss_spec.gd` (o cartão de dados de cada um), `boss_look.gd` (base do visual), `abominacao.gd` e `abominacao_look.gd` (o Abominação), `rei_dos_esporos.gd` e `rei_look.gd` (o Rei dos Esporos: névoa que queima, chamado, cuspe, tapa e fúria), `spore_spit.gd` (a bola de esporos com o círculo e a nuvem que queima), `boss_fight.gd` (a chegada e a luta, com os extras que o chefe chama) e `boss_screen.gd` (se ele está na tela)
- `scripts/boss/abominacao_aura.gd` + `aura.gdshader` → os efeitos da Abominação: aura vermelha na silhueta, brasas e a luz no chão
- `scripts/fx/` → a terra se abrindo: `ground_break.gd` (o andamento), `ground_break_shapes.gd` (placas e rachaduras) e `ground_break_materials.gd` (os desenhos); a explosão da granada: `blast_cloud.gd`; a névoa de esporos do Rei: `spore_fog.gd` (névoa em volume e nuvens) e `spore_jets.gd` (os 4 jatos dos ombros)
- `scripts/chase_path.gd` → o caminho até o soldado, usado pelos zumbis e pelo chefe
- `scripts/hud/hud_boss_bar.gd` → a barra de vida do chefe
- `scripts/hud/hud_arrow.gd` → a seta amarela do resgate (aponta o helicóptero)
- `scripts/rescue/` → o resgate: `rescue_rules.gd`, `rescue.gd`, `helicopter.gd`, `door_gunner.gd`, `rescue_puppet.gd`, `gun_mount.gd`; e a cena final: `final_scene.gd`, `final_bombing.gd`, `cinema_overlay.gd`
- `scripts/fx/bomb_fx.gd`, `scripts/fx/ragdoll_toss.gd` → a explosão das bombas e os corpos jogados
- `scripts/fx/shell_casings.gd` + `shell_casings.gdshader` → as cápsulas que saem das armas, por calibre
- `scripts/fx/muzzle_shapes.gd` + `muzzle_flash.gdshader` → o clarão do cano, com um formato por tipo de arma
- `scripts/fx/gun_smoke.gd` + `gun_smoke.gdshader` → os fiapos de fumaça depois da rajada
- `scripts/fx/blood_pools.gd` + `blood_pools.gdshader` → as manchas de sangue no chão, que se espalham, brilham molhadas e secam (o desenho sai do `tools/build_blood_atlas.gd`)
- `scripts/arena/wall_blood.gd` → o sangue seco no topo do muro e os fios molhados na face de dentro
- `scripts/arena/rain.gd` + `rain_sound.gd` → a chuva da fase 3 ao começo da 7 (só em volta do soldado) e os sons dela
- `assets/resgate/` → o helicóptero, o caça, as animações e os sons do resgate
- `tools/resgate_shots.gd` → fotos e medidas de peso do resgate e da cena final
- `scripts/graphics_settings.gd` → qualidade dos gráficos (Alta, Média e Baixa; no menu a Baixa se chama Desempenho) e a trava de 60 quadros por segundo (30 na pausa)
- `scripts/fx.gd`, `scripts/sfx.gd` → efeitos e sons (os arquivos de som ficam em `assets/sounds`)
- `tools/` → testes automáticos (bot que joga sozinho e tira prints)
- `tools/fence_shots.gd` → fotos da cerca de arame nos muros (de cima, no jogo, nos postes de luz e nos cantos)
- `tools/tunel_shots.gd` → fotos das 4 bocas de túnel (de dia e de noite), da arena de cima e da horda chegando
- `tools/boss_shots.gd` → fotos dos chefes (Abominação e Rei dos Esporos) e da terra se abrindo
- `tools/casing_shots.gd`, `muzzle_shots.gd`, `tracer_video.gd`, `impact_shots.gd`, `blast_shots.gd`, `leaf_shots.gd`, `abomination_shots.gd` → fotos e vídeos dos efeitos
- `assets/ui/guns/` → fotos das armas que aparecem na loja (feitas por `tools/shop_icons.gd`)
- `assets/models/arena/` → modelos da arena (caminhonete, container, caminhão, árvores...)
- `assets/models/posto/` → modelos do posto (Sketchfab; autores e licenças no `assets/CREDITS.txt`)
- `assets/models/tuneis/` → o modelo da boca do túnel (feito no Blender por script, texturas próprias)
- `assets/models/zombies/` → os 4 zumbis do Sketchfab e as animações (licenças no `assets/CREDITS.txt`)
- `tools/zombie_bone_map.gd` → grava o mapa de ossos que encaixa as animações nos 4 zumbis
- `assets/CREDITS.txt` → origem e licença dos modelos e dos sons (nem tudo é CC0: confira lá antes de publicar o jogo)
