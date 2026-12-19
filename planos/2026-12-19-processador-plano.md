# Plano 12: aliviar o processador (mesma horda)

## Contexto

O plano 10 levou a cena pesada de 29 para 44 quadros por segundo, mas não passou de 60. Quem limita é o **processador**, um Xeon E5-2670 v3 de núcleo lento (`C:\Zombie\saidas\otimizacao\medidas.md`, qualidade Alta, cena b):

- placa: ~10,5 ms
- process: ~13,6 ms
- física: ~11,7 ms

A física sozinha já passa dos 16,7 ms de um quadro de 60 quando roda mais de uma vez no mesmo quadro.

**A horda não muda:** quantidade, velocidade, como empurram e cercam, sorteios e visual. Este plano é feito de **experimentos medidos**. Cada um só fica se ganhar mais que a variação da máquina (~10%), não mudar nada que se veja ou se sinta e passar nos testes. O que mudar a sensação de jogo vai para o Lucas decidir, jogando.

**Pedido do Lucas (19/12):** o Xeon dele (2,3 GHz por núcleo, até ~3,1) **não é a referência**. Um Ryzen 5 ou um i3 atual tem núcleo bem mais rápido e não vai sentir o peso. Então:
- **não precisa chegar a 60 no PC dele;**
- fique só com o que é invisível e fácil (Tarefas 1 a 5);
- **a Tarefa 6 não é feita**, porque ela mexe na sensação do jogo;
- se um experimento der trabalho demais para pouco ganho, descarte.

## Estado atual e como continuar

Feito em 19/12, no ramo `processador` (criado a partir do `efeitos`). Ficou só a Tarefa 4 (Jolt, commit "motor de física Jolt"); as Tarefas 2, 3 e 5 foram descartadas e a 6 não foi feita. Registro em `saidas\processador\registro-do-plano-12.md`. Falta o Lucas jogar e o Opus revisar.

## Regras gerais

- **Nada muda na horda nem nas armas.** Os zumbis continuam se empurrando (camada 4 na máscara), contornando obstáculos e atacando igual.
- **Medir com rigor:**
  - `tools/stress_test.gd`, cenas a e b, qualidade Alta, **5 rodadas intercaladas** (antes, depois, antes, depois...), usando a mediana;
  - nada pesado rodando junto;
  - anotar em `C:\Zombie\saidas\processador\medidas.md`.
- **Ganhou menos que a variação → desfaz** e anota "descartado".
- **Um commit por experimento que ficou**, ramo `processador` a partir da `main` (depois do merge do plano 11), só com os arquivos da tarefa.
- **Bateria de `tools/tests/` passando** (`--headless --fixed-fps 60`).
- **Código limpo:** dados num lugar só, constantes com nome, funções curtas, lógica separada de som e de nó, e o mesmo estilo dos arquivos que já existem.

## Tarefas

### Tarefa 0: ramo
Crie o ramo `processador` a partir da `main`.

### Tarefa 1: onde o processador gasta (só medida, não fica no jogo)
- No `stress_test.gd`, um modo "raio-x" que liga e desliga uma coisa por vez e mede o process e a física de cada vez:
  1. tudo normal;
  2. sem animar os zumbis (`AnimationPlayer.active = false` em todos);
  3. zumbis sem esbarrar uns nos outros (tirar a camada 4 da máscara);
  4. zumbis sem o `ChasePath` (andam reto);
  5. sem os efeitos de tiro (cena b com o `fx` desligado).
- Escreva a tabela "quanto custa cada parte" em `medidas.md`. Ela decide a ordem das tarefas seguintes: comece pela que mais pesa.

### Tarefa 2: contas que se repetem à toa (invisível)
Mude só o jeito de calcular, não o resultado:
- **`scripts/chase_path.gd` `direction`:**
  - `get_current_navigation_path()` devolve uma cópia do caminho inteiro a cada quadro para cada zumbi. Guarde o tamanho do caminho quando ele é refeito (a cada `REPATH_INTERVAL`).
  - Guarde também a `arena.navigation` em vez de buscar `main.get("arena")` todo quadro.
- **`scripts/main.gd` `alive_count`:** hoje monta a lista do grupo `zombies` a cada quadro. Troque por um contador que sobe ao nascer e desce no `killed` ou ao sair da árvore. Um teste confere que o contador bate com o grupo.
- **`scripts/zombie.gd`:** procure outras buscas por nome ou por grupo dentro de `_physics_process` (`find_child`, `get_nodes_in_group`) e guarde o resultado.
- Meça.

### Tarefa 3: poeira e vaga-lumes sem conta no processador (invisível)
- **A poeira da arena** (`arena_lighting.gd`, `Dust`, CPUParticles3D com 70) passa para um MultiMesh com shader movido pela hora, como as folhas do plano 11. Fica com a mesma aparência, quantidade, área e velocidade.
- **Os vaga-lumes** (`fireflies.gd` `_process`) hoje calculam os 40 a cada quadro no GDScript. Leve o voo e o pisca para o shader, com a mesma conta e a mesma `SEED`.
- O teste `test_fireflies` precisa ser adaptado: ele pode ler as mesmas funções estáticas que alimentam o shader.
- Fotos antes e depois iguais. Meça.

### Tarefa 4: motor de física Jolt (experimento)
- O Godot 4.7 traz o Jolt Physics pronto, sem download (confira na documentação do 4.7). No `project.godot`, troque `physics/3d/physics_engine` para `"Jolt Physics"`.
- Rode a bateria inteira. Atenção especial a:
  - empurrão do soldado
  - investida do Abominação
  - granada quicando
  - corpos jogados pelas bombas (`ragdoll_toss.gd`)
  - vento da hélice
  - metade rastejando
- Meça a física.
- Ficou mais rápido e os testes passaram → fica. Mas **o Lucas joga a fase 3b e a 7r antes do merge**, para sentir se algo mudou no empurra-empurra.
- Quebrou algo ou não ganhou → desfaz e anota.

### Tarefa 5: menos voltas no `move_and_slide` (experimento)
- Nos zumbis, `max_slides` passa de 6 (o padrão) para 4.
- Confira com o raio-x que o "esbarrar" ficou mais barato e que a horda cerca igual: foto da horda em volta do soldado parado, antes e depois.
- Se a horda atravessar uma à outra ou travar em quina, desfaz.

### Tarefa 6: experimentos que mudam a sensação (só com o Lucas)
Faça os dois só se, depois das Tarefas 2 a 5, a cena b continuar abaixo de 60. Cada um vai num ramo de teste próprio, com vídeo e a medida, e **o Lucas joga e decide**:
- **(a) física a 30 por segundo com interpolação** (`physics_ticks_per_second = 30` + `physics/common/physics_interpolation = true`):
  - Corta a conta da física pela metade, e o movimento continua liso na tela.
  - Risco: tiro, mira e soco podem parecer um tico atrasados.
- **(b) zumbis da tela animados a 30 quadros, metade em cada quadro:**
  - Corta a conta da animação pela metade.
  - Risco: andar um pouco "picado" de perto.
  - Vídeo lado a lado, na câmera do jogo.

Sem o "sim" do Lucas, nenhum dos dois fica.

### Tarefa 7: medida final e registro
- Tabela final em `saidas\processador\medidas.md`: antes (`main`) e depois, nas cenas a e b, nas 3 qualidades.
- `saidas\processador\registro-do-plano-12.md` com o que ficou e o que foi descartado, e por quê.
- No LEIA-ME, só se algum arquivo novo entrou.

### Tarefa 8: lembrar o Lucas da revisão
Frase pronta:
> "Opus, revisa o ramo `processador` (plano 12) procurando bugs."

## Depois da revisão do Opus (teste do Lucas)
- Jogar a fase 3b, a 6 e a 7 até o resgate (7r). Conferir que a horda empurra, cerca e morre igual, e anotar os quadros por segundo e a temperatura no MSI Afterburner.

## Verificação
- Bateria de `tools/tests/` passando em cada tarefa.
- Raio-x da Tarefa 1 e medidas antes e depois de cada experimento, com a mediana de 5 rodadas intercaladas.
- **Meta:** ganhar o que der sem mudar nada que se veja ou se sinta. Passar de 60 no Xeon do Lucas **não é obrigatório**.
