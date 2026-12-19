# Plano 10: otimização (mesma horda, placa mais folgada)

## Contexto

A GTX 1060 5 GB do Lucas chegou a 78 °C jogando. Ele acha que o peso vem dos muitos zumbis na tela. **A horda não muda**: ela é a alma do jogo. Continuam a mesma quantidade, velocidade, vida, sorteios e visual.

**Sobre os 78 °C:** isso é normal para uma 1060 jogando. Ela só começa a se segurar sozinha perto de 83 °C. Ela esquenta porque trabalha a 100% enquanto o jogo não chega aos quadros que pode mostrar. No teste pesado (90 zumbis), hoje o jogo dá 43 quadros por segundo em DirectX 12. Para a placa esfriar, o jogo precisa ficar mais leve, passar de 60 quadros e ter uma trava em 60. Aí a placa folga um pedaço de cada quadro.

**O que pesa hoje (lido no código):**
1. O projeto pede o DirectX 12 desde 17/12, para esconder o borrão das explosões (`project.godot`). No PC do Lucas, o Vulkan foi 29% mais rápido: 56,0 contra 43,4.
2. O jogo não tem trava de quadros própria.
3. Cada zumbi tem até 4 pedaços (chamadas de desenho) e 65 ossos animados, 40 deles nos dedos. Cada um faz sombra do sol e sombra da lanterna (`player.gd`, a lanterna tem `shadow_enabled = true`). Com 90 zumbis, isso multiplica.
4. Um zumbi fora da tela continua animando (`zombie.gd`, `zombie_look.gd`).
5. Cada magro tem 2 cones de feixe, ou seja, 2 chamadas a mais por magro (`zombie_eye_beam.gd`). Na fase 7, 80% da horda é de magros.
6. A cada tiro, o jogo cria uma luz e um clarão novos. A cada acerto, cria partículas e uma malha novas, e às vezes uma mancha nova. Tudo isso é jogado fora logo depois (`fx.gd`).
7. O corpo morto fica 9 s fazendo sombra, e os 3 últimos segundos são afundando (`zombie.gd`).

## Decisões do Lucas (19/12)

- **Volta para o Vulkan.** A 1060 roda DirectX 12, então o Godot não troca sozinho. Quando tiver .exe, o jogador escolhe entre DirectX 12 e Vulkan (fica para o plano do menu).
- **Trava em 60 quadros**, e 30 na pausa.
- **Dedos parados só nos 4 zumbis da horda.** O Abominação e o Rei dos Esporos não mudam. Antes de valer, vão fotos lado a lado para ele aprovar.
- **Corpo afundando sem sombra.**
- **Recusados para o PC dele:** sombra do sol mais simples, serrilhado 2x e sombra de canto (SSAO) mais leve. No PC dele isso fica como hoje. Esses ajustes viram só as opções "Média" e "Baixa".
- **Qualidade gráfica preparada (Alta, Média, Baixa)** num lugar só. O menu liga a opção depois. Hoje o jogo usa a Alta, que é o visual de hoje.

## Parte A: ajustes pedidos em 19/12 (fazer antes da otimização, ramo `ajustes-resgate` a partir da `main`)

Mexa só no que está escrito. Não releia o jogo inteiro.

**A1. Lanterna só no escuro** (`scripts/player.gd`, `scripts/main.gd`)
- O que aconteceu: em 17/12 a ideia de a lanterna seguir o escuro ficou como pergunta no desenho ("segue sem resposta do Lucas"). O plano 9 só fez ela apagar no resgate (`Player.flashlight_on`, commit f78166a). Nas outras fases ela ficou sempre acesa.
- A regra (pedido do Lucas, 19/12): **a lanterna só fica acesa à noite, nas fases 4, 5 e 6.** Ela fica apagada:
  - na 1 (fim de tarde)
  - na 2 (pôr do sol)
  - na 3 (anoitecendo)
  - na 7 (amanhecer)
  - no resgate
- Não use os postes como regra: eles ficam acesos também na 3 e na 7.
- Ponha uma chave `"flashlight": true/false` em cada hora de `scripts/arena/day_cycle.gd`, que é a tabela das horas, para ficar num lugar só.
- O `main.gd` acende ou apaga a lanterna quando a fase começa (`start_phase` e a volta da pausa entre fases), pela hora daquela fase. Isso substitui as duas linhas soltas (307 e 331). O resgate continua apagando.
- Testes: ajuste `test_flashlight`, `test_day_cycle` e `test_rescue_game`, com os casos "fase 1, 2, 3 e 7 apagada" e "fase 4, 5 e 6 acesa".

**A2. Caças na cinemática: só o volume** (`scripts/rescue/final_bombing.gd`, linha 229)
- `snd.volume_db` passa de −3,0 para −6,0. É o começo estourado. Use uma constante com nome. Nada mais muda.

**A3. Hélice no jogo: só o som** (`scripts/rescue/helicopter.gd`)
- Crie uma constante só para a hélice durante a partida, de −6 para 0 dB, e use-a no `loop_3d`.
- A cena final continua com `LOOP_DB` (−6), sem mudar.

**A4. Atirador do helicóptero: só o som do tiro e o dano** (`scripts/rescue/door_gunner.gd`)
- **Som:** na partida, ele estava baixo demais (−7 dB, e ainda cai com a distância). Crie uma constante só para a partida, em 0 dB, usada em `fire_at`. A cinemática continua com `SOUND_DB`.
- **Dano:** `DAMAGE` passa de 20 para 24. A M4 do soldado continua mais forte (26). Ajuste o teste que confere esse número, se houver.

**A5.** Bateria de `tools/tests/` passando. Um commit por item. Depois, o Lucas joga o `Jogar fase.bat` → `7r` e aprova no ouvido. Se ainda estiver baixo ou alto, ajuste só o número.

## Estado atual e como continuar

- **Parte A:** feita no ramo `ajustes-resgate` (31ca1cf, 735579b, e3f2cb8, 5b696ec). Falta o Lucas aprovar no ouvido.
- **Tarefa 0:** feita (88e0745).
- **Tarefa 1:** feita. Base em `C:\Zombie\saidas\otimizacao\medidas.md`. O gargalo é o processador.
- **Tarefa 2:** feita. Vulkan como padrão; fotos sem borrão em `saidas\otimizacao\vulkan`. Cenas a 46,2 e b 40,6 quadros/s.
- **Tarefa 3:** feita. `scripts/graphics_settings.gd` (Alta/Média/Baixa) e trava de 60/30. O medidor aceita a qualidade como 3º argumento.
- **Tarefa 4:** feita. Fotos em `saidas\otimizacao\dedos\antes_depois_*.png`. **Aprovado pelo Lucas em 19/12.**
- **Tarefa 5:** feita, commit 8052242. Bateria 88/88.
- **Tarefa 6:** feita, commit 0537b43. Bateria 89/89. LOD conferido: funciona, não precisa chamar o Opus por isso.
- **Tarefa 7:** feita, commit 0011266. Bateria 90/90. Fotos em `saidas\otimizacao\efeitos`.
- **Tarefa 8:** feita. Medida final em `saidas\otimizacao\medidas.md` e registro em `registro-do-plano-10.md`. Meta de 60 não atingida (processador).
- **Tarefa 9 e revisão final:** feitas, sem defeito grave. **Falta:** o Lucas testar e pedir a revisão do Opus (dedos já aprovados). Nada foi juntado à `main`.
- **19/12:** o Lucas deu o ok; `ajustes-resgate` e `otimizacao` juntados à `main` (5df1eaf), bateria 90/90.

A cada tarefa terminada, marque aqui qual foi e o commit.

## Regras gerais

- **Nada muda na horda:** quantidade, velocidade, vida, sorteios, sons e visual (fora os dedos, que o Lucas liberou).
- **Nada muda nos bosses.** A única exceção é o conserto do Vulkan nos efeitos deles, que só esconde a partícula até ela começar a soltar.
- **Regra do Vulkan:** toda CPUParticles3D que nasce parada, ou que fica guardada para usar depois, fica `visible = false` até o primeiro `emitting = true`. É o mesmo jeito do `scripts/fx/bomb_fx.gd`, em `_start`. Ver [[godot-vulkan-defeito-explosoes]].
- **Medir um de cada vez:** nada pesado rodando junto (Blender, gravação). O PC do Lucas é a referência de PC fraco.
- **Um commit por tarefa**, no ramo `otimizacao`, que sai da `main` (08ac269). Faça o commit só pelo caminho dos arquivos da tarefa.
- **Bateria de `tools/tests/` passando** no fim de cada tarefa.
- **Código limpo:** dados num lugar só, constantes com nome, funções curtas, lógica separada de som e de nó, e o mesmo estilo dos arquivos que já existem.

## Tarefas

### Tarefa 0: ramo e plano
- Crie o ramo `otimizacao` a partir da `main`.
- Salve este plano em `planos/2026-12-19-otimizacao-plano.md` e faça o commit só desse arquivo.
- Atenção: os planos antigos aparecem apagados na pasta `planos/` (no git eles continuam salvos). Não faça commit dessas remoções. Isso é com o Lucas.

### Tarefa 1: o medidor (vem antes de tudo)
Arquivo: `tools/stress_test.gd`.
- Dentro do teste, a placa fica solta: vsync desligado e `Engine.max_fps = 0`.
- Ligue `RenderingServer.viewport_set_measure_render_time(...)`.
- Grave a média e o pior 1% destes números:
  - quadros/s
  - tempo da placa (`viewport_get_measured_render_time_gpu`)
  - tempo do processador no desenho (`..._cpu`)
  - `Performance.TIME_PROCESS` e `TIME_PHYSICS_PROCESS`
  - `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `RENDER_TOTAL_PRIMITIVES_IN_FRAME` e `RENDER_TOTAL_OBJECTS_IN_FRAME`
- O teste recebe 3 argumentos: o arquivo de saída, a cena e a qualidade (esta só a partir da Tarefa 3).
  - **Cena a** (a de sempre): fase 7, 90 vivos, soldado andando em círculo, sem atirar.
  - **Cena b** (a pior): fase 6 à noite, com postes e lanterna acesos, 90 vivos e a AK atirando sem parar na horda (sangue, faíscas, traçantes e clarões).
- **Medida de base na `main`:** as duas cenas, em DirectX 12 e em Vulkan (`--rendering-driver d3d12` e `vulkan`), 3 vezes cada. Anote a mediana em `C:\Zombie\saidas\otimizacao\medidas.md`.
- Escreva na tabela quem é o gargalo: a placa (tempo da placa maior) ou o processador.

### Tarefa 2: Vulkan de volta
- Conserte as partículas que nascem paradas, todas em efeitos dos chefes. O conserto só esconde cada uma até ela começar a soltar:
  - `scripts/fx/ground_break.gd`: `_particles`, a terra se abrindo do Abominação (confira também `_seep`)
  - `scripts/boss/spore_spit.gd`: `splash`, o cuspe do Rei
  - `scripts/fx/spore_jets.gd`: `_emitter`, os jatos do Rei
- Procure qualquer outra CPUParticles3D no jogo que nasça parada.
- No `project.godot`, use `rendering_device/driver.windows="vulkan"` com a troca automática para DirectX 12 ligada. Acerte `tools/tests/test_render_driver.gd`.
- Confira com fotos em Vulkan, repetindo várias vezes, para pegar o defeito que aparece só na primeira leva:
  - **primeiro o bombardeio da cena final** (`resgate_shots.gd`), onde o Lucas viu o borrão. O conserto de `bomb_fx.gd` já está no código, mas nunca rodou em Vulkan dentro do jogo.
  - várias granadas juntas
  - a chegada do Abominação (`boss_shots.gd`)
  - o cuspe e os jatos do Rei

  Se alguma borrar, pare e avise o Lucas para chamar o Opus.
- Meça as cenas a e b.

### Tarefa 3: qualidade num lugar só e trava de 60
- Crie `scripts/graphics_settings.gd` (`class_name GraphicsSettings`), com a tabela ALTA / MEDIA / BAIXA e uma função que aplica a escolhida:

  | | ALTA (padrão = hoje) | MEDIA | BAIXA |
  |---|---|---|---|
  | Serrilhado | MSAA 4x | MSAA 2x | sem MSAA + FXAA |
  | Sombra de canto (SSAO) | como hoje | baixa, meia resolução | desligada |
  | Sombra do sol | 4 camadas, 45 m | 2 camadas, 45 m | 2 camadas, 35 m |
  | Sombra da lanterna | ligada | ligada | desligada |
  | Brilho (glow) | ligado | ligado | ligado |

- Em todas as qualidades: `Engine.max_fps` fica em 60 no jogo e 30 na pausa. O vsync continua como hoje.
- `ArenaLighting.build` e a lanterna do `Player` leem a qualidade, em vez de terem números soltos. O `main.gd` aplica a qualidade ao abrir e troca a trava ao pausar e despausar.
- Teste novo, `tools/tests/test_graphics_settings.gd`: a ALTA dá exatamente os valores de hoje, e a trava muda na pausa.
- Meça as cenas a e b nas 3 qualidades (a tabela já serve para o menu depois).

### Tarefa 4: dedos parados na horda
- Em `ZombieLook._get_library()`, tire as faixas dos ossos dos dedos. Use uma constante com as palavras `Thumb`, `Index`, `Middle`, `Ring` e `Little` (nomes do perfil humanoide) e uma função curta. Só na biblioteca da horda: `abominacao_look.gd` e `rei_look.gd` não mudam.
- Tire fotos lado a lado, antes e depois, na câmera do jogo e de perto (Walk, Run, Punch e Death), com `tools/zombie_shots.gd`. Salve em `C:\Zombie\saidas\otimizacao\dedos\`. **O Lucas aprova antes do merge.**
- Meça o tempo do processador.

### Tarefa 5: zumbi longe da tela não anima
- Cada zumbi ganha um `VisibleOnScreenNotifier3D` com uma caixa maior que o corpo. A folga é para a sombra do sol que entra na tela: altura do corpo ÷ tangente da altura do sol mais baixa do `DayCycle`, com mínimo de 2 m. Calcule isso numa função.
- Fora da tela, o `AnimationPlayer` fica com `active = false` e o `ZombieHeadRaise` fica parado. Quando o zumbi volta à tela, os dois ligam de novo. O corpo anda, persegue e ataca igual.
- Teste: um zumbi fora da tela não anima, volta a animar quando entra e continua andando o tempo todo.
- Tire fotos na fase 1 (fim de tarde, a sombra mais comprida) com zumbis na beira da tela. A sombra que entra na tela tem que estar mexendo.
- Meça.

### Tarefa 6: menos desenho por zumbi
- **Feixe do magro:** os 2 cones viram uma malha só, montada uma vez, com os cones na mesma posição, cor e tamanho de hoje. O Rei continua com o `attach_at` de hoje. Tire foto de perto dos olhos, antes e depois.
- **Corpo afundando sem sombra:** quando o corpo começa a afundar (o morto, depois de 6 s; a metade rastejando, depois de `CRAWL_TIME`), as malhas param de fazer sombra.
- **Conferir as versões leves das malhas (LOD):** na cena a, meça `RENDER_TOTAL_PRIMITIVES_IN_FRAME` com o `mesh_lod_threshold` normal e com 0. Se der igual, o LOD não está funcionando nos zumbis. Anote isso e avise o Lucas para chamar o Opus. Não conserte por conta própria.
- **`ZombieHeadRaise`:** guarde o número dos ossos da cabeça e do pescoço na primeira vez. Hoje ele procura pelo nome a cada quadro.
- Meça.

### Tarefa 7: efeitos reaproveitados (`scripts/fx.gd`)
- **Clarão do cano e luz do impacto:** poucas luzes e clarões guardados, que acendem e apagam. Hoje o jogo cria e apaga um a cada tiro. A cor, o tamanho e o tempo ficam iguais.
- **Faíscas, poeira, lascas, sangue e terra ao nascer:**
  - Os emissores ficam guardados e são reusados com `restart()`.
  - Use uma malha e um material para todos. Hoje o `dirt_burst` cria um material novo a cada zumbi.
  - Separe os emissores guardados por quantidade de partículas, porque mudar `amount` refaz a memória e traz o bug do Vulkan de volta.
- **Manchas de sangue:** o limite de 160 continua. A mancha mais velha é reusada, em vez de apagada e criada de novo.
- **Regra do Vulkan:** tudo que é guardado fica escondido até a primeira vez.
- Teste novo: depois do aquecimento, 200 tiros não criam nós novos.
- As fotos de `spark_shots.gd` e `fx_shots.gd` têm que sair iguais antes e depois.
- Meça a cena b.

### Tarefa 8: medida final e registro
- Tabela final em `medidas.md`: antes (DirectX 12, `main`) e depois, nas cenas a e b, nas 3 qualidades.
- Registro das decisões em `C:\Zombie\saidas\otimizacao\registro-do-plano-10.md`.
- No LEIA-ME, uma linha sobre `scripts/graphics_settings.gd`.

### Tarefa 9: lembrar o Lucas da revisão
Frase pronta para o Lucas mandar numa conversa nova:
> "Opus, revisa o ramo `otimizacao` (plano 10, otimização) procurando bugs."

## Depois da revisão do Opus (teste do Lucas)
- Com o MSI Afterburner aberto, jogue a fase 6 (noite) e a 7 até juntar bastante zumbi. Anote a temperatura, o uso da placa (%) e os quadros por segundo, e compare com os 78 °C de antes.
- Confira que nada mudou: a horda, as explosões (sem borrão), os olhos do magro e as sombras.
- Aprove as fotos dos dedos.

## Fica para depois (não entra neste plano)
- **Plano do menu:**
  - opção Alta, Média e Baixa
  - escolha entre DirectX 12 e Vulkan (a escolha vai num `override.cfg` ao lado do .exe, que o Godot lê ao abrir, e o jogo pede para reiniciar)
- **Roupas do homem e da mulher numa textura só** (4 → 2 pedaços por zumbi): só se a medida mostrar que as chamadas de desenho pesam. Na fase 7 quase todos são magros, então ganha pouco.
- **Godot 4.8**, que corrige o bug do Vulkan no próprio motor.

## Verificação
- A bateria de `tools/tests/` passa a cada tarefa.
- O medidor da Tarefa 1 roda antes e depois de cada tarefa, e os números ficam na tabela.
- Fotos conferidas: explosões em Vulkan, dedos, sombra na beira da tela, olhos do magro e efeitos de tiro.
- **Meta:** a cena b passar de 60 quadros com a placa solta. Com a trava em 60, a placa folga e esquenta menos.
