# Plano 11: efeitos novos (tiro, cápsulas, granada, folhas e Abominação)

## Contexto

O Lucas pediu efeitos mais bonitos nas armas e nas bombas, sem pesar. O plano 10 mostrou que **quem segura os quadros é o processador**: process de ~10,5 a 13,6 ms e física de ~11 ms, contra 9 a 10 ms da placa (`C:\Zombie\saidas\otimizacao\medidas.md`). Então todo efeito novo tem que custar quase nada para o processador.

Tudo é feito em GDScript e shader, sem download.

## Decisões do Lucas (19/12)

- **Cápsulas reais por arma**, todas de latão, menos a da escopeta:

  | arma | cápsula |
  |---|---|
  | escopeta e escopeta de combate | cartucho 12, vermelho, com a base de latão dourada |
  | M4, bullpup, bullpup grande e o atirador do helicóptero | 5,56 de latão |
  | AK | 7,62×39 de latão, como as outras (ele recusou o aço pintado) |
  | pistola | 9 mm de latão |

  - Sai **só o estojo vazio**, sem a ponta da bala.
  - Referência dele: 3 fotos (cartucho 12 vermelho e dourado, cartucho de fuzil de latão e bala de pistola).
- **Tiro:**
  - O traço continua **reto**, só mais bonito.
  - Clarão do cano com formato por tipo de arma.
  - Fumacinha depois da rajada.
  - Faísca do impacto mais brilhante.
- **Granada:**
  - mais brilho
  - fumaça que fica alguns segundos
  - anel de poeira correndo pelo chão
  - pedaços de terra voando
  - **Sem** ar tremendo de calor ("não precisa exagerar").
- **Folhas:** as "manchas marrons voando" são as folhas de `scripts/arena/arena_lighting.gd` (`LEAF_*`). Hoje são quadrados marrons de 16 cm sem luz, que de noite parecem manchas. Elas ficam como o vaga-lume ficou: com formato de folha, girando e balançando.
- **Abominação, só efeitos** (sem espinhos e sem mudar o modelo):
  - olhos vermelhos acesos com o feixe curto
  - aura vermelha pulsando em volta do corpo
  - brasas vermelhas subindo
  - luz vermelha fraca no chão
  - sangue mais molhado
  - aura maior na investida
  - O Rei dos Esporos **não muda**.
- **O atirador do helicóptero ganha tudo do tiro**, na partida e na cinemática: clarão, traço, impacto e cápsulas de 5,56.

## Estado atual e como continuar

Ramo `efeitos`. A cada tarefa terminada, marque aqui qual foi e o commit.

- Tarefa 0: feita (48441a9).
- Tarefa 1 (cápsulas): feita. Fotos em `saidas\efeitos\capsulas`; falta o Lucas escolher real ou 1,5x (`CASING_SCALE`, hoje 1,0).
- Tarefa 2 (clarão e fumacinha): feita. Fotos em `saidas\efeitos\clarao`.
- Tarefa 3 (traço): feita. Fotos e vídeo em `saidas\efeitos\traco`.
- Tarefa 4 (faísca): feita. Fotos em `saidas\efeitos\faisca`.
- Tarefa 5 (granada): feita. Fotos e vídeo em `saidas\efeitos\granada`.
- Tarefa 6 (folhas): feita. Fotos em `saidas\efeitos\folhas`.
- Tarefa 7 (Abominação): feita. Fotos e vídeo em `saidas\efeitos\abominacao`.
- Tarefas 8 e 9 e revisão final: feitas. Falta a aprovação do Lucas e a revisão do Opus. Registro em `saidas\efeitos\registro-do-plano-11.md`.
- Pedidos do Lucas no meio (19/12): traço mais grosso, por calibre, Bullpup Grande a maior; faixa amarela do chão retirada.

## Regras gerais

- **Nada muda na horda, nos números das armas nem nos sons.** Só o visual dos efeitos listados.
- **Quase nada para o processador.** Todo efeito novo segue o jeito do `scripts/fx/blast_cloud.gd`:
  - um MultiMesh por tipo e vagas guardadas;
  - o GDScript só escreve a hora de nascer, o ponto e a velocidade no `custom_data` uma vez;
  - **o shader faz o movimento pela idade**;
  - nada de laço em GDScript por partícula a cada quadro e nada de criar nó a cada tiro.
  - Use `GPUParticles3D` só quando um MultiMesh não servir. Não use `CPUParticles3D` nova.
- **Regra do Vulkan:** tudo que é guardado fica escondido até a primeira vez (ver `bomb_fx.gd` `_start` e `fx.gd` `_take`).
- **Medir cada tarefa** com `tools/stress_test.gd` (cena b, qualidade Alta, 3 rodadas intercaladas com a `main`). O process da cena b não pode subir mais que 0,3 ms nem a placa mais que 0,5 ms. Se subir, simplifique antes de seguir. Anote em `C:\Zombie\saidas\efeitos\medidas.md`.
- **Fotos antes de valer:** cada efeito tem foto ou vídeo curto em `C:\Zombie\saidas\efeitos\<efeito>\`, na câmera do jogo e de perto. O Lucas aprova.
- **Um commit por tarefa**, ramo `efeitos` a partir da `main`, só com os arquivos da tarefa (os planos antigos aparecem apagados na pasta `planos/`: não faça commit disso).
- **Bateria de `tools/tests/` passando** em cada tarefa (`--headless --fixed-fps 60`, como no plano 10).
- **Código limpo:** dados num lugar só, constantes com nome, funções curtas, lógica separada de som e de nó, e o mesmo estilo dos arquivos que já existem.

## Tarefas

### Tarefa 0: ramo e planos
Crie o ramo `efeitos` a partir da `main` e faça o commit deste plano e do plano 12 (`planos/2026-12-19-processador-plano.md`).

### Tarefa 1: cápsulas (`scripts/fx/shell_casings.gd`, novo)
- **Formas feitas no código** (`SurfaceTool`, um torno de 8 lados, tamanhos reais em metros):
  - 9 mm: cilindro reto de 19 × 9,9 mm.
  - 5,56: 45 × 9,6 mm, com o gargalo afinando no último quarto.
  - 7,62×39: 39 × 11,3 mm, mais cônico, com gargalo curto.
  - 12: 70 × 20 mm, com o corpo vermelho de plástico fosco e a base de latão de 16 mm, com o aro.
- **Materiais:**
  - latão: dourado, metálico 1,0 e aspereza 0,35;
  - plástico do 12: vermelho escuro (perto de `#8E1A14`) e aspereza 0,6.
  - Um MultiMesh por calibre, ou seja, 4 chamadas de desenho, todas sem sombra.
- **Movimento no shader, pela idade:**
  1. sai da janela da arma para a direita, um pouco para cima e para trás, girando;
  2. cai com a gravidade;
  3. quica uma vez no chão (y = 0), com perda;
  4. fica deitado uns 4 s;
  5. afunda e some.
- Quando o estojo nasce no alto (a porta do helicóptero), ele cai até o chão da arena.
- **Vagas:** 96 no total, divididas por calibre. Acima disso, o mais velho é reaproveitado.
- **De onde sai, por arma:** a janela de ejeção de cada modelo de arma. Meça com `tools/gun_inspect.gd` e guarde como `"eject"` em `scripts/weapons.gd`, junto dos dados de cada arma.
  - Nas bullpups, a janela fica **atrás do punho**.
  - O atirador usa a M4 pelo `GunMount` (`scripts/rescue/gun_mount.gd`), da mesma janela.
- **Quando sai:**
  - pistola, fuzis, escopeta de combate e atirador: no tiro (`player.gd` `_shoot`; `door_gunner.gd` `shoot`);
  - **escopeta de bomba:** na bombada (`player.gd` `_tick_pump`, no mesmo momento do som `pump`) e no fim da recarga vazia, que termina com a bomba (`reloader.gd`, passo `"pump"`).
- **Tamanho na tela:** no tamanho real, o estojo tem só 2 ou 3 pontinhos de tela na câmera de cima. Tire fotos com o tamanho real e com 1,5×, e **o Lucas escolhe** (constante `CASING_SCALE`).
- Testes:
  - o calibre certo por arma;
  - a escopeta de bomba solta na bombada, e não no tiro;
  - 300 tiros não criam nós;
  - as vagas não passam de 96.

### Tarefa 2: clarão do cano e fumacinha (`scripts/fx.gd` `muzzle_flash`)
- O clarão vira um shader com formato, alinhado ao cano (usa a base do `muzzle` que já chega em `muzzle_flash`):
  - **pistola:** estrela pequena;
  - **fuzil:** cone estreito e comprido, com 4 pontas em cruz;
  - **escopeta:** leque largo e curto.
- Cada um tem o miolo branco-quente e a borda laranja, e dura 1 ou 2 quadros (como hoje). A luz guardada de hoje continua.
- A chamada passa a receber o tipo da arma (`WEAPONS[weapon]["kind"]`). O atirador usa "rifle".
- **Fumacinha:** uns 3 a 5 fiapos cinzas que saem do cano e sobem devagar por ~1 s depois que a rajada para (0,25 s sem atirar). Um MultiMesh guardado, movido pela idade.
- Fotos de cada arma atirando, na câmera do jogo e de perto.

### Tarefa 3: traço mais bonito (`scripts/tracer.gd`)
- **Continua reto**, com a mesma velocidade, o mesmo comprimento e os mesmos estilos (`rifle`, `pistol`, `pellet`, `cine`).
- No `SHADER`:
  - miolo branco-quente mais fino;
  - halo laranja macio mais largo em volta;
  - uma cauda que vai sumindo com uma curva suave (hoje é linear);
  - um brilho leve na ponta da frente.
- Ajuste só o shader e as constantes de cor. A fita, a velocidade e a luz não mudam.
- Fotos e um vídeo curto de uma rajada da M4 e do atirador na cinemática (`cine`).

### Tarefa 4: faísca do impacto (`scripts/fx.gd` `_make_metal_sparks`, `_make_stone_sparks`)
- Mais brilho: a cor sobe acima de 1 para o glow pegar, e o pontinho quente do impacto fica um pouco maior.
- Os emissores guardados continuam os mesmos (pode mudar a cor e o material, **não o `amount`**).
- Fotos do tiro na parede de pedra e na caminhonete.

### Tarefa 5: granada mais caprichada (`scripts/fx/blast_cloud.gd` e `blast_cloud.gdshader`)
- Novas camadas no mesmo MultiMesh, no mesmo jeito das que já existem (`COUNTS`):
  - **anel de poeira:** uma faixa no chão que corre para fora até uns 5 m e some em ~0,6 s;
  - **pedaços de terra:** uns 12 torrões escuros que voam em arco, caem e somem;
  - **fumaça que fica:** parte da fumaça dura mais (uns 6 s, subindo e abrindo devagar). Suba o `MAX_LIFE` só o necessário.
- **Mais brilho:** o fogo e o clarão do começo ficam um pouco mais fortes. A luz `_flash_energy` sobe um pouco.
- **Sem ar tremendo de calor.**
- Confira que 6 granadas juntas ainda ficam numa chamada de desenho e que a primeira granada da partida não engasga (o ensaio `WARM_AT` continua).
- Fotos e vídeo curto de 1 granada e de 4 juntas, de dia (fase 1) e de noite (fase 6).

### Tarefa 6: folhas de verdade (`scripts/arena/arena_lighting.gd`, novo `leaves.gd` e `leaf.gdshader`)
- O emissor `Leaves` (CPUParticles3D) é trocado por um MultiMesh com shader, como o vaga-lume. Mas aqui **o shader faz todo o voo pela hora**: o vento atravessa a arena, a folha dá voltas e balança. O GDScript não mexe em nada a cada quadro.
- **Folha com forma** desenhada no shader: oval pontuda com nervura. Cores variando entre marrom seco, amarelo queimado e verde-oliva escuro.
- **Recebe a luz da cena**, então de noite fica escura e não vira mancha. As duas faces aparecem.
- Mesma quantidade (14, pode ir a 20), mesmo vento (`LEAF_WIND`). `set_leaves` continua escondendo na cena final.
- Fotos de dia e de noite, de cima e de perto.

### Tarefa 7: Abominação com efeitos (`scripts/boss/abominacao_look.gd` e `abominacao.gd`)
- **O Rei não muda.**
- **Olhos vermelhos:**
  - Ache os olhos na textura `pele_cor.png`, faça uma máscara de brilho (`olhos_brilho.png`, preta com os olhos acesos) e ligue a emissão como o `rei_look.gd` faz em `_make_eyes_glow`.
  - Ponha o feixe curto vermelho com `ZombieEyeBeam.attach_at`, medindo os olhos como foi feito no Rei.
  - Foto de perto para o Lucas aprovar a posição.
- **Aura:**
  - Um `next_pass` no material da pele, com um shader de borda vermelha (fresnel) que pulsa devagar e aparece de cima.
  - Ela tem uma força (`aura`), que fica normal andando e **cresce no aviso e na investida** (estados `"warn"` e `"charge"` em `abominacao.gd` `_set_state`) e volta depois.
- **Brasas:** um `GPUParticles3D` guardado, preso ao corpo, com poucas brasas vermelhas e alaranjadas subindo e apagando. Fica mais forte na investida. Siga a regra do Vulkan, mesmo sendo GPU.
- **Luz no chão:** uma OmniLight3D vermelha fraca, sem sombra, perto dos pés. Ela pulsa junto com a aura.
- **Sangue molhado:** na hora de montar (`prewarm`), faça uma vez uma textura de aspereza a partir da `pele_cor.png`. Onde for vermelho de sangue fica brilhante (aspereza ~0,3); o resto fica 0,8 como hoje. Guarde no próprio `AbominacaoLook`.
- **As cópias do bombardeio da cena final** usam `AbominacaoLook.build`, então ganham olhos, aura e sangue. As brasas e a luz ficam só na luta.
- Meça a cena da luta com `tools/boss_shots.gd` / `Jogar fase.bat` → `3b`.
- Fotos e vídeo: andando, no aviso, na investida, de dia e de noite.

### Tarefa 8: medida final e registro
- A tabela de `saidas\efeitos\medidas.md`, antes (`main`) e depois, nas cenas a e b e na luta do Abominação.
- Registro das decisões em `saidas\efeitos\registro-do-plano-11.md`.
- No LEIA-ME, uma linha para cada arquivo novo.

### Tarefa 9: lembrar o Lucas da revisão
Frase pronta:
> "Opus, revisa o ramo `efeitos` (plano 11) procurando bugs."

## Depois da revisão do Opus (teste do Lucas)
- Aprovar as fotos e os vídeos de cada efeito (e escolher o tamanho das cápsulas: real ou 1,5×).
- Jogar a fase 1, a 3b e a 6 com o MSI Afterburner: conferir os quadros por segundo e a temperatura, comparando com o fim do plano 10.

## Verificação
- Bateria de `tools/tests/` passando.
- Medidor antes e depois de cada tarefa, dentro do limite das Regras gerais.
- Fotos e vídeos aprovados pelo Lucas.
