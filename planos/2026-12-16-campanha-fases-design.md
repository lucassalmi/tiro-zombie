# Campanha em fases — desenho (16/12/2026)

Combinado com o Lucas na conversa de 16/12/2026. Quem implementa é o Sonnet. A campanha é grande, então vira **vários planos**, um por vez (ordem no fim). O primeiro é `2026-12-16-fases-plano.md`.

## Intenção
Hoje o jogo é só "aguentar o máximo": a horda cresce +2 por morte para sempre e o recorde é de mortes. O Lucas quer uma **campanha com começo, meio e fim**: cada fase com o seu total de infectados, dois bosses no caminho e o **resgate de helicóptero** fechando a história do fungo. A abertura já promete isso: "O resgate está vindo".

Se ficar longo e cansativo demais, os números da tabela serão ajustados jogando. O Lucas já concordou com isso.

## O que o Lucas decidiu
- **Cada fase tem um total fixo de infectados.** Na fase 2 são 70 ao todo. A fase acaba quando o último deles morre.
- **O +2 vira o ritmo da horda.** Cada kill chama mais 2 do total da fase para a arena, até todos terem saído.
- **Todo infectado morre pela mão do jogador.** Nenhum some sozinho e ninguém morre "programado". Por isso o total precisa fechar certinho com o +2 (veja "A conta do +2").
- **A fita mostra a contagem subindo:** "FASE 2 // INFECTADOS 036/070", em que o primeiro número é quantos o jogador já matou na fase.
- **São 7 fases.** A lista dele pulava da fase 3 para a 5. Tratei como engano na numeração, avisei e ele não corrigiu.
- **Pausa entre as fases:** a fita mostra **"FASE 2"**.
- **Morreu, recomeça da fase 1.** Nas palavras dele, "é a dureza da vida".
- **Tela de morte:** "FASE 3 · FALTAVAM 12 INFECTADOS". Quando falta só um, fica "FASE 3 · FALTAVA 1 INFECTADO".
- **Final:** quando cai o último dos 250 da fase 7, aparece "RESGATE EM 60s" e **a horda volta com o +2 até um teto de 450 infectados** (Lucas, 17/12, para não pesar no computador; antes era sem limite). Um helicóptero **militar** chega com um **atirador**: um soldado com a mesma skin do jogador, armado com uma **M4**, que **não morre**. Ele começa a atirar quando o helicóptero se aproxima da arena e continua atirando depois do pouso. **Sem helipad** (17/12): o pouso é num dos 4 cantos, sorteado. **Não tem texto final:** o fim é uma cinemática (veja "Resgate de helicóptero e a cena final").
- **Armas e dinheiro:** ao passar de fase o jogador ganha dinheiro e compra armas do Ultimate Gun Pack (Quaternius, CC0, já baixado em `C:\Zombie\downloads\ultimate-gun-pack`).
  - A cada fase aparece uma arma nova na loja.
  - **A pistola fica sempre**, como arma secundária.
  - A loja vende **só armas principais**: fuzis de assalto (o que o Lucas chama de metralhadora) e escopetas. Pistolas, uzis e revólveres não entram.
  - Os detalhes estão na seção "Loja de armas", aprovada em 17/12.
- **A arena vira um posto avançado militar da quarentena.** Na abertura, "posto base" passa a ser "posto avançado".
- **O dia passa durante a campanha** e **a luz dos postes acompanha:** os postes só acendem quando já está bem escuro e apagam de manhã.
- **Os zumbis comuns vão ganhar uma pele mais realista.** A de hoje ficou "semi-infantil". Isso muda a escolha de 15/12.
- **O Lucas procura e baixa os arquivos** (modelos, animações e sons). O Claude só diz o que precisa e quais licenças servem.

## Tabela das fases
| Fase | Total de infectados | Como a fase termina |
|---|---|---|
| 1 | 50 | o último morre |
| 2 | 70 | o último morre |
| 3 | 100 | o último morre + **boss fraco** (Grandão) |
| 4 | 120 | o último morre |
| 5 | 170 | o último morre |
| 6 | 200 | o último morre + **boss forte** (Rei dos Esporos) |
| 7 | 250 | o último morre; depois vem o **resgate** (helicóptero) |

- **O boss forte fica na fase 6** (decisão do Lucas, 17/12), a penúltima. A fase 7 é só horda normal: quando cai o último dos 250, começa o "RESGATE EM 60s" com até 450 infectados (veja o teto na seção do resgate).

Total: 960 infectados, mais até 450 no resgate.

## A conta do +2
- A fase começa com alguns infectados saindo do chão. Cada kill chama mais 2, até o total da fase ter saído. Depois disso não sai mais nenhum, e o jogador mata os que restam.
- Todos os totais são pares, então **o começo também é par** (2, 4, 4, 6, 8, 10, 12). Assim o +2 sempre fecha certinho no total. Exemplo da fase 2: começa com 4; depois de 33 kills já saíram 4 + 66 = 70; dali em diante o jogador limpa os 37 que restam.
- A arena nunca fica vazia antes da hora: enquanto falta sair alguém, cada kill traz pelo menos um novo. **Na fase normal, nenhum infectado afunda nem some.**
- Quando há infectados demais vivos ao mesmo tempo (o limite da fase), os chamados esperam na fila e saem conforme abre espaço.

## Abordagens consideradas
- **A) Meta total da partida** (a fase 2 acaba quando o contador chega a 70): partida curta, horda sem pausa. **Recusada:** o Lucas quer a meta por fase.
- **B) Meta por fase com a horda +2 infinita**, em que os que sobram afundam no fim. A fita precisava de dois números (infectados e kills da fase), o que confundia o Lucas, e o afundar era um sumiço "do nada". **Trocada pela C.**
- **C) Total fixo por fase, com o +2 como ritmo (escolhida).** Um número só na fita, e todo infectado morre pela mão do jogador.
- **D) Uma arena diferente por fase:** daria muito trabalho de arte. O dia passando dá variedade sem trocar de mapa.

## Como funciona (decisões do Opus, o Lucas pode mudar)
- **Cada fase tem a sua força.** Hoje o zumbi chega ao máximo por volta de 40 kills. Agora cada fase tem os seus valores de corredores, vida, velocidade e vivos ao mesmo tempo, e a **fase 7 é o máximo de hoje**. Na **fase 1 não há corredores**: o olho azul começa a aparecer na fase 2, e essa é a novidade dela.
- **A pausa dura 6 s.** A fita mostra "FASE N" e a faixa de mensagens mostra "META 70 · COMEÇA EM 3". A munição enche (pente e reserva da M4) e a vida sobe +30. Granadas não são repostas, para continuarem raras.
- **No começo da partida**, a fita mostra "FASE 1" por 3 s.
- **O "+2" que pulava embaixo da fita sai.** Agora o número sobe de 1 em 1 e um "+2" ao lado confundiria. A nuvenzinha de esporos continua aparecendo a cada kill, e a frase dos esporos continua na lista de teclas.
- **O número vermelho pulsa quando há muito infectado vivo na arena** (de 30 a 90 vivos). Antes ele pulsava pelo total.
- **Recorde = a fase mais longe que o jogador chegou.** A tela mostra "RECORDE FASE 4", ou "RESGATADO" para quem zerou. O recorde vai para um arquivo novo, e o recorde antigo de mortes deixa de ser usado. "NOVO RECORDE" aparece na faixa ao entrar numa fase inédita. "RECORDE FASE 4 · FALTAM 7" aparece quando faltam até 10 kills para passar o recorde.
- **Tela de morte:** "VOCÊ MORREU", depois "FASE 3 · FALTAVAM 12 INFECTADOS", e as linhas MORTES (da partida toda), TEMPO e RECORDE. "MÁXIMO DE INFECTADOS" sai. O **tempo** é para medir se a campanha está longa demais.
- **Vitória provisória:** até existir o helicóptero, matar o último da fase 7 mostra "VOCÊ SOBREVIVEU". O plano do helicóptero coloca o resgate antes dessa tela.
- **`Jogar fase.bat`** pergunta a fase e começa nela, sem abertura. Serve para testar sem precisar de 220 kills até o boss. Partidas começadas por ele **não mexem no recorde**.

## Fim de fase na fita (revisão do Opus, 17/12; o Lucas escolheu a opção 1)
**O problema que a revisão do plano 1 achou:** no último kill, a fase já virava na mesma hora. A fita ia de "049/050" direto para "FASE 2" e depois "000/070"; o "050/050" nunca aparecia. Além disso, esse último kill não fazia o número pular nem soltava esporos. Com a loja (plano 3), a fita mostraria "FASE 2 · 000/070" enquanto a faixa diz "FASE 1 CONCLUÍDA +$1.000".

**Por que importa:** fechar a fase é o momento de "consegui". O jogador precisa ver o total completo.

**Abordagens:**
1. **A pausa continua com 6 s (escolhida pelo Lucas).** No último kill, o número pula para 050/050, com os esporos, e fica 2 s. Depois a fita mostra "FASE 2" nos 4 s restantes. O ritmo do jogo não muda.
2. A pausa passa para 8 s: primeiro 2 s de 050/050, depois os 6 s de "FASE 2". Recusada: o jogo fica mais tempo parado.
3. Não mexer no jogo e só tirar o 050/050 do teste do Lucas. Recusada: perde o momento de "fechei a fase".

**Regra:** do último kill até a fase seguinte começar, a fita mostra a fase que acabou com o total completo ("FASE 1 // INFECTADOS 050/050"). A única exceção é quando a faixa "FASE N" está na tela.
- No plano 1, a faixa "FASE 2" entra 2 s depois do último kill e fica até o fim da pausa.
- No plano 3, a fita mostra a fase completa durante toda a espera antes da loja, junto com "FASE 1 CONCLUÍDA +$1.000". A faixa "FASE 2" entra quando a loja fecha, como o plano 3 já diz.
- Na fase 7 nada muda: o número já fica em 250/250 atrás da tela de vitória, e agora ele também pula no último kill.
- **Caso raro, aceito:** se o soldado morre nessa hora (só a própria granada mata, porque não há infectado vivo), a fita atrás da tela escura mostra "FASE 1 · 050/050", e a tela de morte diz "FASE 2 · FALTAVAM 70 INFECTADOS". As duas coisas são verdade: a fase 1 foi fechada e a fase 2 ainda não começou. *(chamada do Opus)*

**Junto, a segunda correção da revisão:** numa partida aberta pelo `Jogar fase.bat`, a faixa não mostra mais o aviso "RECORDE FASE N · FALTAM X", porque essa partida não grava recorde. A tela de morte continua mostrando o recorde de verdade, só como informação. *(chamada do Opus)*

**Fica com quem implementa:** o plano 1, Tarefa 7, diz os nomes e os testes.

## Bosses (planos futuros; regras combinadas agora)
- **Como funciona uma fase com boss:** quando o último infectado do total morre, o boss chega com um aviso na faixa de mensagens. A fase só termina quando o boss morre.
- **O Abominação (fase 3; antes chamado de Grandão):** o "Bloodthirsty Zombie Monster" do Sketchfab, um brutamontes curvado, com espinhos nos ombros e nos braços (ItsKrish7, CC BY 4.0). O desenho completo está na seção "O Abominação, o boss da fase 3 (plano 6)".
- **O Rei dos Esporos (fase 6, o boss final; nome dado pelo Lucas em 17/12):** modelo próprio (decisão do Lucas, 17/12): a criatura "Necromorph Horror Creature" do Sketchfab (adhamasalah, CC BY 4.0; o Lucas cuida da parte de ser inspirada em Dead Space), **mudada pelo Opus**: os tentáculos das costas viraram brotos curtos nos ombros e a pele ficou verde de fungo. Como o nome diz, ele manda nos esporos: uma **névoa verde sai dele o tempo todo** e fica em volta dele (pedido do Lucas). Além disso, solta nuvens de esporos e dessas nuvens nascem infectados em volta dele. É a regra dos esporos virando boss. Com metade da vida, fica furioso e mais rápido. Os infectados das nuvens são extras: não entram no total da fase. O desenho completo está na seção "O Rei dos Esporos, o boss da fase 6 (plano 7)".
- **Animações:** do Mixamo (o Lucas baixa).
- **Granada nos bosses:** a morte por granada com a metade do corpo rastejando **não vale para os bosses** (decisão do Lucas, 17/12). A granada só tira vida deles.
- **Modelos já preparados (17/12):** `C:\Zombie\saidas\zumbi\para-mixamo\boss_grandao.fbx` (30 mil triângulos; veio curvado, no meio de um passo e com os braços para baixo, então o Mixamo pode errar o esqueleto: se errar, o Opus arruma a pose no Blender) e `boss_rei_dos_esporos.fbx` (24 mil triângulos, de braços abertos). Os originais pesavam 454 mil e 609 mil triângulos.

## O Abominação, o boss da fase 3 (plano 6)
**Desenho conversado com o Lucas em 17/12.** Ele respondeu às 3 dúvidas da revisão ("Pode fechar assim") e pediu a terra se abrindo.

**Por quê:** a fase 3 fecha com o primeiro boss. Tem que ser uma luta de verdade, curta e marcante, diferente da horda e diferente do Rei dos Esporos (que chama infectados). Lento e sozinho, ele seria fácil demais: bastaria andar para trás atirando. A investida resolve isso, porque obriga quem joga a desviar. E tudo o que ele faz de importante tem que acontecer **dentro da tela**: a câmera do jogo mostra uns 8 m acima do soldado, 6 m abaixo e 10 m para cada lado.

### O que quem joga vê
- **Nome (pedido do Lucas):** "O ABOMINAÇÃO", no masculino, com "O".
  - faixa de mensagens: "O ABOMINAÇÃO CHEGOU"
  - barra de vida: "ABOMINAÇÃO"
  - tela de morte: "FASE 3 · FALTAVA O ABOMINAÇÃO"
- **Chegada:**
  - O número da fita pula para 100/100 no último kill, como em toda fase.
  - 1 s depois, **a terra se abre dentro da tela**, a uns 7 m do soldado, fora dos obstáculos (veja "A terra se abrindo", logo abaixo). **Ele nasce onde cabe inteiro na tela, até o alto da cabeça** (pergunta do Lucas, 17/12). Em cima da tela a cabeça só cabe até uns 4 m, então quase sempre ele nasce na diagonal de cima ou do lado.
  - Ele sai do buraco com o rugido longo e a tela tremendo. A faixa diz "O ABOMINAÇÃO CHEGOU", e a barra de vida aparece embaixo da fita.
  - Enquanto sobe (uns 2 s), ele não leva dano, como os infectados que estão saindo do chão.
  - **Munição na chegada (pedido do Lucas):**
    - quando ele sai do chão, a munição do soldado enche como entre fases (pente e reserva das duas armas)
    - as granadas sobem para 3 se o soldado tiver menos *(o 3 é decisão do Opus: é o que o soldado tem no começo do jogo; encher até 6 deixaria a luta fácil, porque 6 granadas bem colocadas quase matam ele sozinhas)*
    - **a vida não enche**: chegando machucado, uma investida pode matar, e essa é a tensão da luta. A vida enche normalmente quando a fase fecha.
  - **Ninguém mais nasce** até ele morrer.
- **Tamanho e jeito:** uns 2,7 m, curvado (uma vez e meia um infectado). Anda devagar, a 1,2 m/s (quem anda na horda faz de 1,5 a 2,2), contornando os obstáculos como a horda.
- **Corrida pesada (pedido do Lucas):**
  - **Quando:** o soldado fica a mais de 10 m, ou ele sai da tela.
  - **Como:** corre atrás do soldado a 5,5 m/s, contornando os obstáculos. O soldado anda a 4,8 e corre a 7,8, mas correr gasta fôlego, então uma hora ele alcança.
  - **Quando para:** volta a andar quando chega a 8 m e está na tela.
- **Investida (escolha do Lucas):**
  - **Quando:** a cada 5 a 7 s (sorteado), se ele estiver **na tela** e entre 4 e 10 m do soldado (pedido do Lucas). Assim quem joga sempre vê o aviso.
  - **Aviso:** ele para, vira para o soldado e ruge por 1 s. No fim do rugido, a direção trava.
  - **O ataque:** dispara reto a 9 m/s, por até 16 m. Ele não desvia de nada, então **quem joga pode se esconder atrás de um obstáculo para ele bater**.
  - **Se pegar o soldado** (pedido do Lucas): tira **65** de vida (de 100) e empurra o soldado longe. Pega no máximo uma vez por investida.
  - **Se bater no muro ou num obstáculo:**
    - para na hora, com a batida pesada e a tela tremendo
    - fica **tonto 2 s**, e durante esse tempo todo dano nele vale o dobro
  - **Se não bater em nada:** freia em meio segundo e volta a andar.
- **Soco de perto:** quando o soldado está a até 2,2 m, ele dá um tapa com as garras, que tira 20 e empurra. Fica 1,5 s sem socar de novo.
- **Vida:** **10.540** (decisão do Lucas em 17/12: mais vida no boss, não menos dano nas armas). São 310 dos 330 tiros do pente total da AK (34 por tiro, pente de 30): quem mira bem sobra pouca bala; a pistola tem o mesmo dano e munição sem fim.
- **Tiro não faz ele cambalear.**
- **Granada** *(decisão do Opus, para ela ser "a melhor arma contra ele", como combinado)*:
  - vale 4 vezes contra ele: uma granada bem colada tira uns 1.080, mais ou menos um pente
  - faz ele tremer (a animação de dor)
  - **não corta ao meio** (decisão do Lucas)
- **Morte:**
  - ele cai de costas, com o som de morte, fica uns 5 s no chão e afunda
  - a fase fecha no momento em que ele morre, igual ao último kill de qualquer fase: fita, dinheiro e loja seguem os planos 1 e 3
  - ele conta como 1 nas MORTES da partida e não solta caixa *(decisões do Opus)*
- **Se o soldado morrer na luta:** "FASE 3 · FALTAVA O ABOMINAÇÃO". Morreu, recomeça, como hoje.
- **Para testar** *(decisão do Opus)*: o `Jogar fase.bat` aceita "3b", que começa a fase 3 já com os 100 mortos e o Abominação chegando. Partida de teste não mexe no recorde, como já é hoje.

### A terra se abrindo (pedido do Lucas, 17/12)
O Lucas pediu que fosse feita com as ferramentas do Godot e gerada pelo código, do tamanho certo para o boss, com rachaduras de verdade e combinando com o gráfico do jogo.

**O que quem joga vê** (tudo dentro da tela, a uns 7 m do soldado):
1. **O chão treme e racha (0,8 s).**
   - A tela começa a tremer de leve e sobe um ronco grave.
   - Rachaduras finas e tortas saem do ponto onde ele vai nascer e correm para fora, com galhos, até uns 3,5 m.
   - Um pouco de poeira sobe das rachaduras.
2. **O chão estoura (0,3 s).**
   - Num círculo de uns 1,8 m, o asfalto se parte em 7 a 9 placas irregulares, que levantam e tombam para fora, como lajes quebradas.
   - Pedaços de asfalto voam, uma nuvem grossa de poeira sobe e a tela treme forte.
   - No meio aparece um buraco fundo e escuro, e o rugido longo começa.
3. **Ele sai do buraco** (uns 2 s), subindo no meio da poeira, com o rugido.
4. **Durante a luta:**
   - a poeira baixa e o buraco vira uma cratera rasa de entulho, com as placas tombadas em volta e as rachaduras no chão
   - fica assim a luta toda
   - **nada disso tem colisão**: o soldado e o boss passam por cima sem enroscar, e, como a cratera é rasa, ninguém parece flutuar
5. **Quando a fase fecha,** a cratera, as placas e as rachaduras somem devagar, durante a espera antes da loja.

**Como é feito** *(decisões do Opus)*:
- **Tudo é gerado na hora pelo código e sai diferente a cada vez.** Nada de modelo ou imagem pronta.
- **As placas mostram o mesmo asfalto do chão.**
  - Elas usam o desenho do chão da arena (o mesmo shader do `ArenaGround`, com as rachaduras, a grama e as faixas que estavam ali), preso à posição de onde cada placa saiu.
  - Ao tombar, cada placa leva o pedaço exato de chão que estava ali.
  - A borda da placa é asfalto quebrado e terra.
- **O formato das placas** sai de um diagrama de Voronoi:
  - pontos sorteados no círculo, e cada um vira uma placa
  - as placas são recortadas com `Geometry2D` e montadas em 3D com `SurfaceTool`, com 12 cm de espessura
  - o movimento delas é feito pelo código, sem física, então é sempre seguro e nada sai voando para longe
- **O buraco é desenhado, não cavado.**
  - É um disco no chão com um shader que mostra a parede de terra descendo e escurecendo com a fundura (o truque do "interior falso").
  - O chão de verdade continua inteiro por baixo, então a colisão e o mapa dos caminhos não mudam.
  - A fundura do desenho vai de 3 m (enquanto ele sai) a 30 cm (a cratera), e a troca fica escondida pela poeira.
- **As rachaduras em volta** são um shader num quadrado deitado no chão:
  - linhas tortas que crescem a partir do centro, com galhos, e afinam na ponta
  - têm relevo (a borda pega luz) e escurecem o chão por baixo
  - usam a luz da cena, então a lanterna e a hora do dia funcionam nelas
- **Pedaços e poeira:** `CPUParticles3D`, como as outras partículas do jogo. Os pedaços de asfalto têm formato irregular e a poeira é grossa. Tudo é iluminado pela cena, sem brilho próprio.
- **Proporcional:** todos os tamanhos saem da altura do boss: placas num raio de 0,65 × a altura e rachaduras até 1,3 × a altura. O efeito é uma peça própria, que o Rei dos Esporos (plano 7) pode reaproveitar com o tamanho dele.
- **Som:**
  - o ronco e o estouro usam os sons de chão que o jogo já tem, mais graves e mais altos, tratados junto com os outros sons do boss
  - se o Lucas quiser um som próprio de chão rachando, basta pôr na pasta `sons grandao`
- **Peso:** acontece uma vez, com umas 9 placas e umas 150 partículas, então não pesa.

### Os jeitos que o Opus pesou
- **A luta (o Lucas escolheu a investida):**
  - **A. Investida:** escolhida.
  - **B. Com horda junto:** recusada, porque fica parecido demais com o Rei dos Esporos.
  - **C. Só lento e resistente:** recusada, porque fica sem graça.
- **As animações** (só um jeito bom): as próprias do Mixamo, baixadas pelo Lucas com o Abominação carregado lá.
  - Encaixar nele as 7 animações da horda daria um infectado grande, sem rugido, sem investida e sem tonto.
  - Como as animações vieram do próprio modelo, entram sem encaixe nenhum (o mapa de ossos do plano 5 não é usado aqui).
- **A câmera** (revisão do Opus, respondida pelo Lucas): em vez de afastar a câmera durante a luta, o boss se ajusta à tela de hoje. Ele nasce dentro dela, só investe dentro dela e corre atrás quando fica longe. A câmera não muda.
- **O código** *(decisão do Opus)*: o boss é um tipo novo, separado do `Zombie`. O `Zombie` tem muita coisa só da horda (corredor, visual sorteado, metade rastejando), e misturar os dois deixaria os dois mais difíceis de mexer. O que os dois usam igual (andar contornando, levar tiro, levar granada) segue o mesmo jeito do `Zombie`.

### Não é deste plano
- o Rei dos Esporos (plano 7), os túneis (plano 8), o helicóptero e as cópias do bombardeio (plano 9, que vai reaproveitar este modelo)
- mudar a horda, as armas, a loja ou as horas do dia
- **Conta como falha, mesmo se "funcionar":**
  - o boss preso numa quina ou atravessando muro e obstáculo na investida
  - a investida pegando o soldado duas vezes
  - a fase fechando antes de o boss morrer
  - o boss nascendo dentro de obstáculo ou em cima do soldado
  - infectado nascendo durante a luta
  - a barra de vida que não acompanha o dano
  - a animação torta ou o pé escorregando no andar, na corrida e na investida
  - a terra se abrindo fora da tela, ou a investida começando fora dela
  - uma placa ou a cratera prendendo, empurrando ou fazendo alguém parecer flutuar
  - placas ou rachaduras com cor ou brilho diferentes do chão em volta
  - a munição não enchendo na chegada, ou a vida enchendo

### Como fica por dentro (decidido pelo Opus; o Lucas deixou o "como" com ele)
1. **Modelo:**
   - `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\boss_grandao.fbx`, que vai para `assets/models/bosses/abominacao/abominacao.fbx`
   - 30 mil triângulos, esqueleto `mixamorig` de 57 ossos (sem os mindinhos, porque ele tem 4 garras)
   - a textura da pele é a original do modelo (`C:\Zombie\downloads\zumbis\bloodthirsty_zombie_monster\textures\material_0_baseColor.png`, 1024×1024, só cor; o modelo não tem mapa de relevo)
   - um material só, com aspereza 0,8 e na camada de render 2 (a lanterna ilumina)
2. **Animações** (`C:\Zombie\downloads\mixamo abominacao\`, todas do mesmo esqueleto, conferidas pelo Opus no Blender; andar e investida vieram "In Place"):

   | Arquivo do Lucas | Uso no jogo |
   |---|---|
   | `Mutant Idle.fbx` | parado (quando o soldado morre) |
   | `Mutant Walking.fbx` | andar |
   | `Zombie Run.fbx` | investida |
   | `Roar.fbx` | rugido: inteiro na chegada; o trecho mais forte, acelerado para caber em 1 s, antes da investida |
   | `Mutant Swiping.fbx` | soco de perto |
   | `Dizzy Idle.fbx` | tonto |
   | `Zombie Reaction Hit.fbx` | dor (granada) |
   | `Dying Backwards.fbx` | morte (o corpo anda 1,3 m para trás ao cair, sem colisão) |

3. **Sons** (`C:\Zombie\downloads\sons grandao\`), tratados pelo Opus (corta, engrossa as vozes finas, iguala o volume, tira os estouros). **O Lucas aprovou no ouvido em 17/12** ("Ficaram bons"). Os 15 `.ogg` prontos estão em `C:\Zombie\saidas\sons\abominacao\`:

   | Som | Arquivo | Autor e licença |
   |---|---|---|
   | rugido longo (chegada) | `476083__icyjim__cloverfield-roar.wav` | IcyJim, CC0 |
   | rugido curto (antes da investida; 6 variações) | `troll-roars.ogg` | Darsycho, CC0 (OpenGameArt, "big scary troll sounds") |
   | soco pegando | `423010__ogsoundfx__monster-bite-on-armor-wav.wav` | OGsoundFX, CC BY 4.0 |
   | dor | `567998__leadstarson__monster_sound_medium_pain.wav`, `103533__tschapajew__pain_scream_serious_2.wav` e `76959__michel88__deathe.wav` | Leadstarson, CC0; tschapajew e Michel88, Sampling+ (com crédito) |
   | morte | `678437__mrsoundguy84859983975479387597__zombie-scream.wav` | mrsoundguy84859983975479387597, CC0 |
   | batida no muro | `697736__magnuswaker__wall-street-crash.wav` | MagnusWaker, CC0 |

4. **Campanha:**
   - a linha da fase 3 em `Phases.TABLE` ganha `"boss": "abominacao"`
   - quando o último do total morre numa fase com boss, a campanha entra num estado novo, "boss", em vez de fechar a fase
   - a fase fecha quando o boss morre
   - a fita continua mostrando 100/100 durante a luta
5. **Acertar o boss:**
   - as balas já acertam qualquer coisa da camada 4 que tenha `take_damage`, então o boss fica na camada 4
   - ele **não** entra no grupo `zombies`, para não contar como infectado vivo
   - a granada (`main.explode`) passa a pegar também o boss
6. **Empurrão no soldado:** o `Player` ganha um empurrão que vai sumindo, como o `_knock` do `Zombie`. Durante o empurrão, o soldado continua podendo atirar.
7. **Investida batendo:** ele se move com colisão. Quando bate em algo da camada 1 (muro e obstáculos) de frente para onde vai, para e fica tonto. Não atravessa nada e não sai da arena.
8. **Peso:** é um modelo só, de 30 mil triângulos, e não nasce ninguém durante a luta, então não precisa de teste de estresse novo.
9. **Créditos:** o modelo (ItsKrish7, CC BY 4.0, com o que mudou: menos triângulos, esqueleto do Mixamo e animações do Mixamo) e os 8 sons, com um teste que confere.
10. **"Na tela":** a posição do peito dele dentro da imagem da câmera do jogo, com uma margem de 8% da borda.
11. **A terra se abrindo:**
    - é uma peça própria, que recebe o ponto e a altura do boss
    - o desenho do chão (`ArenaGround.SHADER`) passa a poder ler a posição de origem de cada ponto, para as placas levarem o asfalto certo
    - um teste confere que o chão da arena continua com a mesma aparência
12. **Munição na chegada:** a parte de munição do `Player.refill_for_phase()` vira uma função própria, usada na chegada do boss e no fim da fase.

### Paradas para o Lucas
- **Antes do plano:** ouvir os sons tratados pelo Opus.
- **No meio do plano:** fotos tiradas da câmera do jogo, com a luz da fase 3 ("anoitecendo", plano 4):
  - 6 quadros da terra se abrindo e ele saindo
  - o Abominação rugindo, na investida, tonto e caído

### Ordem
O plano 6 vem depois do 5, num ramo que sai do `zumbi-realista`. Ele usa a fase 3 e a fita do plano 1, a loja do plano 3 e a luz do plano 4.

### O que fica para quem constrói
Nomes de arquivos de código, funções e constantes; o trecho exato do rugido de 1 s; a velocidade de cada animação para o pé não escorregar; o tamanho da cápsula; o desenho da barra de vida no estilo do HUD Quarentena; e a conta exata dos shaders da terra se abrindo (rachaduras, buraco e placas) e das partículas.

## O Rei dos Esporos, o boss da fase 6 (plano 7)
**Desenho conversado com o Lucas em 17/12.** Ele deu o nome, escolheu a luta "B, chama e cospe", decidiu que os extras ficam para quem joga terminar e escolheu a névoa "C, as duas juntas". **Desenho aprovado pelo Lucas em 17/12** ("Aprovado"), já com as 4 decisões do Opus depois da revisão.

**Depois do plano escrito (17/12), o Lucas mandou 3 fotos de referência e pediu o olho verde.** As fotos estão em `C:\Zombie\saidas\rei_dos_esporos\referencias\`:
- `1_poca_acida.png`: a poça da queda da bola
- `2_bola_acida.png`: a bola
- `3_nevoa_jatos.webp`: os jatos dos ombros e a névoa no chão ("só que maior e mais névoa")

**Por quê:** é o boss final, na fase 6, a noite mais escura do jogo. Tem que ser diferente do Abominação:
- **Abominação:** o perigo é ele mesmo, de perto, com a investida.
- **Rei dos Esporos:** o perigo vem dos infectados que ele chama e do cuspe que vem de longe.

Um boss lento e sozinho morre fácil, porque basta andar para trás atirando. Aqui a pressão vem de três coisas ao mesmo tempo:
- a horda que ele chama
- o cuspe, que obriga a desviar
- a névoa, que queima quem chega perto

Como no Abominação, tudo o que ele faz de importante acontece **dentro da tela**. A câmera mostra uns 8 m acima do soldado, 6 m abaixo e 10 m para cada lado.

### O que quem joga vê
- **Nome (dado pelo Lucas):** "O REI DOS ESPOROS", com "O".
  - faixa de mensagens: "O REI DOS ESPOROS CHEGOU"
  - barra de vida: "REI DOS ESPOROS"
  - tela de morte com ele vivo: "FASE 6 · FALTAVA O REI DOS ESPOROS"
- **Chegada:** igual à do Abominação (plano 6).
  - O número da fita pula para 200/200 no último kill.
  - 1 s depois, **a terra se abre dentro da tela**, a uns 7 m do soldado, onde ele cabe inteiro na tela até o alto da cabeça.
    - Com 3 m de altura, a cabeça só cabe em cima da tela até uns 3,9 m do soldado, e embaixo da tela até uns 4,9 m.
    - Então ele quase sempre nasce dos lados da tela.
  - A névoa verde já sai do buraco junto com ele.
  - Ele sobe com o grito longo. A faixa diz "O REI DOS ESPOROS CHEGOU" e a barra de vida aparece.
  - Enquanto sobe (uns 2 s), não leva dano.
  - **Na chegada:**
    - a munição enche (pente e reserva)
    - as granadas sobem para 3 se o soldado tiver menos
    - a vida não enche (mesma regra do Abominação)
  - **Nenhum infectado normal nasce durante a luta.** Só os extras que ele chama.
- **Tamanho e jeito:** 3 m, magro e curvado para frente, um pouco mais alto que o Abominação (2,7 m), por ser o boss final. É magro, então não tampa a tela. Anda devagar, a 1 m/s, contornando os obstáculos como a horda.
- **Apressa o passo:**
  - **Quando:** o soldado fica a mais de 12 m, ou ele sai da tela.
  - **Como:** anda rápido a 3,5 m/s (4,5 quando furioso). O soldado é mais rápido que isso, mas os infectados que ele chama correm atrás.
  - **Quando para:** volta ao passo normal quando chega a 10 m e está na tela.
- **A névoa (o tempo todo):**
  - envolve ele num raio de uns **3 m**, das pernas até o peito (uns 2 m), grossa e sempre se mexendo. O Lucas pediu "maior e mais névoa" que a foto 3 (17/12); antes era 2,5 m, das pernas à cintura.
  - **queima o soldado** que estiver dentro: 15 de vida por segundo
  - não machuca os infectados
- **Tapa:** quando o soldado está a até 2,2 m, ele dá um tapa que tira 20 e empurra um pouco. Fica 1,5 s sem dar outro.
- **Chamado:**
  - **Quando:** a cada 8 s, ele para, grita e estoura 3 nuvens de esporos em volta dele, a uns 2 a 3,5 m.
  - **O que sai delas:** de cada nuvem sobem 2 infectados do chão, um logo depois do outro, com a força da fase 6.
  - **Limite:** nunca passam de **18 extras vivos** ao mesmo tempo. Se o chamado fosse passar disso, ele chama só os que faltam para 18. Se já houver 18, o chamado não acontece.
  - **Onde nascem:** só em chão livre, fora dos obstáculos e dos muros. A nuvem que não acha lugar livre não estoura.
  - As nuvens do chamado **não queimam**: elas são só o lugar de onde os extras saem.
  - O primeiro chamado vem logo depois que acaba o grito da chegada.
  - **Fora da tela, chama sem parar** (pedido do Lucas, 17/12, depois do plano aprovado: "quando o player fica longe dele, perde de vista, ele começa a gerar infectado sem parar"):
    - na tela, tudo continua como acima (a cada 8 s; furioso, a cada 5 s)
    - enquanto ele estiver fora da tela, estoura **1 nuvem com 2 infectados a cada 2 s**, perto dele, como no chamado normal *(números do Opus, escolhidos pelo Lucas)*
    - **o limite continua o mesmo:** 18 extras vivos (24 furioso)
    - fora da tela ele chama **andando**, sem parar para gritar, e o som é só o da nuvem estourando *(decisão do Opus: ninguém vê o grito, e parar a cada 2 s faria ele nunca chegar)*
    - é o castigo por fugir dele: quem perde o Rei de vista volta e encontra uma multidão
- **Cuspe:**
  - **Quando:** a cada 3,5 a 4,5 s (sorteado), se ele estiver **na tela** e o soldado estiver a pelo menos 5 m. Nunca no meio de um chamado.
  - **O movimento:** ele para, vira para o soldado e dá o tranco da cabeça.
  - **O aviso:** no tranco sai a bola de esporos, e na mesma hora aparece **um círculo verde no chão, onde o soldado estava**.
  - **A queda:** a bola voa em arco por cima de tudo e cai no meio do círculo **exatamente 1 s depois**. Quem se mexe escapa.
  - **Se pegar** (o soldado dentro do círculo, de 1,2 m de raio, na hora da queda): tira **20**.
  - **Depois da queda:** fica uma nuvem do tamanho do círculo, que queima 10 por segundo durante 3 s.
  - **Como cai (pedido do Lucas, 17/12, foto 1):** a bola estoura num respingo de gotas verdes e deixa uma **poça verde** no chão, com fios de fungo brilhando no meio. A poça fica durante os 3 s da nuvem e some junto com o anel.
  - **A regra que quem joga aprende:** onde tem anel verde no chão, dói. O anel fica aceso durante os 3 s da nuvem e some com ela. As nuvens do chamado, que não queimam, não têm anel.
- **Furioso (com metade da vida, uma vez só):**
  - ele para e dá o grito longo; não fica imune durante o grito
  - a névoa fica mais grossa e mais escura
  - anda a 1,6 m/s
  - chama a cada 5 s, com até **24** extras vivos
  - cospe **3 bolas em leque**: uma no soldado e duas a 2,5 m para cada lado dele, cada uma com o seu círculo e caindo ao mesmo tempo
- **Vida:** **12.000** (decisão do Lucas em 17/12). São 343 dos 420 tiros do bullpup grande (35 por tiro, pente de 60 e 360 de reserva), 14% a mais que o Abominação; com as 3 granadas ele cai com uns 251 tiros.
  - É menos que o Abominação porque quem joga também gasta munição e tempo nos extras.
  - O bullpup grande é a arma nova da loja antes da fase 6.
- **Tiro não faz ele cambalear.** Às vezes ele solta um som de dor, como o Abominação.
- **Granada:** vale 4 vezes contra ele, faz ele se encolher (a animação de dor) e **não corta ao meio** (regra dos bosses).
- **Os extras:**
  - são infectados normais da fase 6, com corredores, metade rastejando e tudo
  - **não contam no total da fase**: a fita fica em 200/200
  - contam nas MORTES da partida
  - soltam munição como os outros (16% de chance quando a reserva não está cheia), porque gastam munição de quem joga
  - **não soltam granada** *(decisão do Opus, depois da revisão)*. Hoje um infectado solta granada em 6% das mortes. Com uns 50 extras numa luta, isso daria umas 3 granadas, e cada uma vale 4 vezes no boss: juntas, tirariam quase metade da vida dele. É a mesma razão de a chegada encher as granadas só até 3.
- **Morte dele:**
  - ele cai com o som de morte, a névoa se desfaz em uns 3 s, ele fica uns 5 s no chão e afunda
  - para de chamar; as nuvens de cuspe que já estavam no chão terminam o tempo delas
  - bolas que ainda estavam no ar caem normalmente, e os extras que já estavam subindo de uma nuvem contam no "RESTAM"
  - a área da névoa que queima não muda quando ele fica furioso (só o visual fica mais grosso)
  - a barra some; ele conta como 1 nas MORTES e não solta caixa
- **Os extras que sobram (decisão do Lucas: quem joga termina o serviço):**
  - eles continuam vivos e atrás do soldado; ninguém some e ninguém cai sozinho
  - a faixa mostra "O REI DOS ESPOROS CAIU" por 2 s e depois **"RESTAM 12 INFECTADOS"**
    - o número é quantos extras ainda estão vivos naquela hora, então pode ser 3, 12 ou 24
    - ele desce a cada um que morre; com 1 vira "RESTA 1 INFECTADO"
  - **a fase fecha quando o último extra cai**, igual ao último kill de qualquer fase: fita, dinheiro e loja seguem os planos 1 e 3
  - se ele morrer sem nenhum extra vivo, a fase fecha na hora
- **Se o soldado morrer:**
  - com ele vivo: "FASE 6 · FALTAVA O REI DOS ESPOROS"
  - com ele morto e extras vivos: a frase de sempre, "FASE 6 · FALTAVAM 12 INFECTADOS" ou "FASE 6 · FALTAVA 1 INFECTADO"
- **Para testar:** o `Jogar fase.bat` aceita "6b", que começa a fase 6 com os 200 mortos, o Rei dos Esporos chegando e o bullpup grande na mão. Partida de teste não mexe no recorde.

### A névoa e as nuvens (escolha do Lucas: "C, as duas juntas")
**O que quem joga vê:**
- **A névoa:**
  - uma nuvem verde-escura e baixa em volta dele, que se mexe devagar, com fiapos escapando para os lados e para cima
  - pontinhos verdes flutuando dentro dela, com um brilho fraco, para ele aparecer mesmo na noite fechada da fase 6
  - quando a lanterna do soldado ou um poste bate nela, aparece o facho de luz dentro da névoa
- **Os jatos dos ombros (pedido do Lucas, 17/12, foto 3):**
  - dos brotos dos ombros saem 4 jatos de esporos verdes, 2 em cada ombro, para cima e para fora, como vapor
  - eles acompanham o corpo nas animações e deixam rastro quando ele anda
  - furioso, saem mais fortes e mais escuros; param quando ele morre
- **Os olhos (pedido do Lucas, 17/12: "um olho verde brilhante como se fosse o vermelho"):**
  - verdes e brilhando, iguais ao vermelho do magro: os olhos pintados de verde na pele, com brilho próprio, e o mesmo feixe pequeno de 2 cm, em verde
  - o feixe acende quando ele termina de sair do chão e apaga quando ele morre
  - as texturas foram feitas pelo Opus: `C:\Zombie\saidas\zumbi\olhos-rei\`
- **Furioso:** a névoa fica mais grossa e mais escura.
- **As nuvens do chamado e do cuspe** têm o mesmo visual, menores e passageiras: aparecem rápido, ficam e se desfazem.
- **Quando ele morre,** a névoa se desfaz em uns 3 s.

**Como é feito** *(decisões do Opus)*:
- **A névoa de verdade é a do Godot**, uma névoa em volume (`FogVolume`):
  - vai presa a ele, com um shader de névoa (`shader_type fog`)
  - o shader faz a densidade com um ruído em 3D que corre com o tempo, preso ao mundo e não a ele: quando ele anda, a névoa parece sair dele, e não ser arrastada
  - a névoa é mais densa embaixo e some para cima e para as bordas
  - tem um brilho próprio bem fraco, verde
  - as luzes que já existem (lanterna e postes) clareiam a névoa sozinhas, porque a névoa em volume do Godot recebe a luz da cena
- **Só existe névoa onde ele e as nuvens estão:**
  - a névoa em volume do ambiente é ligada com densidade zero, então o resto da arena não ganha névoa nenhuma
  - ela é **ligada quando ele chega e desligada quando a névoa dele termina de sumir**, então as outras fases não mudam nada e não gastam nada
  - a névoa comum de distância que o jogo já tem continua como está
- **Partículas por cima** (`CPUParticles3D`, como as outras partículas do jogo):
  - poucos fiapos de fumaça verde-acinzentada, com a textura macia das outras fumaças, recebendo a luz da cena
  - pontinhos verdes pequenos, com brilho fraco
- **As nuvens do chamado e do cuspe** são a mesma peça da névoa, com tamanho e tempo de vida próprios.
- **O círculo do cuspe:**
  - um anel verde-esporo no chão (a cor verde do HUD), com brilho próprio para aparecer no escuro
  - tem duas partes: a borda, que é exatamente a área que machuca, e um preenchimento que se fecha da borda para o centro durante o 1 s da queda, mostrando quanto falta
  - depois da queda, a borda continua acesa durante os 3 s da nuvem que queima e some junto com ela *(decisão do Opus, depois da revisão: assim a nuvem que queima nunca se confunde com a do chamado)*
- **A bola de esporos (pedido do Lucas, 17/12, foto 2):** ácido verde vivo, de uns 35 cm, molhado e brilhante:
  - o miolo verde-amarelado parece aceso
  - a superfície treme
  - deixa um rastro de gotas esticadas caindo e um pouco de fumaça verde
  - o arco é feito pelo código e passa por cima de tudo
- **A poça (pedido do Lucas, 17/12, foto 1):** uma textura feita pelo Opus (`C:\Zombie\saidas\rei_dos_esporos\poca\`): mancha verde com bordas em gomos e fios de fungo brilhando no meio. É um plano deitado embaixo do anel, molhado, que recebe a luz da lanterna.
- **Pausa:** com o jogo pausado, a névoa também para de se mexer.

### Os jeitos que o Opus pesou
- **A luta (o Lucas escolheu a B):**
  - **A. Só chama:** recusada, porque podia parecer uma fase normal com um alvo grande.
  - **B. Chama e cospe:** escolhida. O perigo vem de longe, então fica diferente da investida do Abominação, e combina com os esporos.
  - **C. Chama, e a névoa cresce com o dano:** recusada.
- **Os extras quando ele morre (o Lucas escolheu a 2):**
  - **1. Caem junto com ele:** recusada.
  - **2. Quem joga termina o serviço:** escolhida, seguindo a regra dele de que todo infectado morre pela mão de quem joga.
- **A névoa (o Lucas escolheu a C):**
  - **A. Só partículas:** recusada, porque de perto fica com cara de manchas.
  - **B. Só a névoa de verdade do Godot:** sem os pontinhos, ele some no escuro.
  - **C. As duas juntas:** escolhida.
- **O código** *(decisão do Opus)*: só um jeito bom, que é reaproveitar o que o plano 6 deixou pronto.
  - **O que se reaproveita:** a luta de boss (`BossFight`), o "na tela" (`BossScreen`), a terra se abrindo (`GroundBreak`) e a barra de vida.
  - **O que é novo:**
    - o Rei dos Esporos, um tipo de boss novo, do mesmo jeito que o `Abominacao`
    - a peça da névoa e das nuvens
    - a bola com o círculo
  - **Os extras são o mesmo `Zombie` da horda**, com uma marca de que são extras. Criar um tipo novo de infectado só para eles duplicaria tudo.

### Não é deste plano
- o helicóptero, o resgate e a cinemática (plano 9)
- os túneis
- mudar o que o Abominação faz no jogo (o código dele pode ser reorganizado, sem mudar nada), a horda, as armas, a loja ou as horas do dia
- névoa em volume em qualquer outro lugar do jogo
- **Conta como falha, mesmo se "funcionar":**
  - um extra contando no total da fase, a fase fechando com extra vivo, ou um extra sumindo ou caindo sozinho
  - um extra nascendo dentro de obstáculo, de muro ou fora da arena
  - mais extras vivos do que o limite
  - um infectado normal nascendo durante a luta
  - o cuspe saindo com ele fora da tela, ou o círculo num lugar diferente de onde a bola cai
  - o cuspe machucando fora do círculo, ou não machucando dentro dele
  - a névoa queimando fora da área que se vê, ou não queimando dentro dela
  - a arena mudando de aparência quando ele não está, ou a névoa em volume ficando ligada depois da luta
  - a tela de som e de dor do soldado disparando sem parar dentro da névoa
  - ele nascendo com parte do corpo fora da tela, ou sumindo de repente perto da borda
  - a animação torta ou o pé escorregando no andar, no andar rápido e nos ataques
  - o jogo ficando pesado na luta com 24 extras e a névoa

### Como fica por dentro (decidido pelo Opus; o Lucas deixou o "como" com ele)
1. **Modelo:**
   - `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\boss_rei_dos_esporos.fbx` vai para `assets/models/bosses/rei_dos_esporos/rei_dos_esporos.fbx`
   - 24 mil triângulos, esqueleto `mixamorig` de 57 ossos, 1,9 m no arquivo (o jogo escala para 3 m)
   - a pele é a verde de fungo feita pelo Opus, que estava só dentro do modelo e foi salva em `C:\Zombie\saidas\zumbi\texturas-prontas\rei_dos_esporos\B_fungo_verde.png` (2048×2048, só cor). O jogo usa a cópia com os olhos pintados de verde, `C:\Zombie\saidas\zumbi\olhos-rei\rei_cor_olhos.png`
   - um material só, com aspereza 0,8, na camada de render 2 (a lanterna ilumina), e a mesma folga de visibilidade do Abominação, para ele nunca sumir perto da borda da tela
2. **Animações:** 6 do Mixamo (`C:\Zombie\downloads\mixamo rei dos esporos\`, todas do mesmo esqueleto do modelo, conferidas pelo Opus no Blender em 17/12) e 3 feitas pelo Opus (`C:\Zombie\saidas\zumbi\rei_dos_esporos_anims\`, em 17/12, porque o Lucas só achou versões pagas):

   | Arquivo do Lucas | Uso no jogo |
   |---|---|
   | `Mutant Breathing Idle.fbx` | parado (quando o soldado morre) |
   | `andar.res` (Opus) | andar: o `Walking.fbx` do Lucas sem o quadril ir para a frente, como o "In Place" do Mixamo (1,6 s, repete) |
   | `Mutant Run.fbx` | andar rápido (veio "In Place") |
   | `Mutant Roaring.fbx` | grito da chegada (inteiro) e da fúria (o trecho mais forte) |
   | `Zombie Scream.fbx` | chamado (as nuvens estouram no pico do grito) |
   | `Zombie Headbutt.fbx` | cuspe (a bola sai no tranco da cabeça) |
   | `Zombie Punching.fbx` | tapa |
   | `dor.res` (Opus) | dor (granada), sem sair do lugar: o tranco da `Standing React Large From Right.fbx` no tronco e na cabeça, o reflexo de susto (cabeça afunda, ombros sobem, braços fecham, joelhos dobram) e os pés presos no chão (1,0 s) |
   | `morte.res` (Opus) | morte, diferente da do Abominação: toma o golpe, cai de joelhos com as garras no chão e tomba de cara no chão; nada atravessa o chão (2,8 s; anda 1,3 m para a frente na queda, 2,1 m no tamanho do jogo) |

   Nenhuma é igual às da horda ou às do Abominação. A `Standing React Large From Right.fbx` e a `Mutant Dying.fbx` não entram no jogo.
   - **Os 3 `.res`** são animações do Godot montadas direto no esqueleto do modelo (faixas `Skeleton3D:mixamorig_<osso>`, 30 quadros por segundo). O FBX que sai do Blender gira os eixos dos ossos, por isso o Opus não usou FBX. Conferidas no Godot, tocando como no jogo: os ossos ficam no mesmo lugar que no Blender (até 0,004 mm). O jogo põe a repetição no andar.
3. **Sons** (`C:\Zombie\downloads\sons rei dos esporos\`), tratados pelo Opus. **O Lucas aprovou no ouvido em 17/12** ("Ficaram bons"):
   - o que foi feito: corte, mono, as vozes dos dois autores no mesmo tom (mais aguda que a do Abominação), volume igualado e picos segurados
   - os 16 `.ogg` prontos estão em `C:\Zombie\saidas\sons\rei_dos_esporos\`, com o script em `_como_foi_feito\prep_rei.py`
   - o tapa usa o `boss_hit` do Abominação, e os extras saindo do chão usam o som de sempre

   | Som no jogo | Arquivo | Autor e licença (como estava no Freesound) |
   |---|---|---|
   | `rei_scream_long` (chegada e fúria) | `25713__wolfsinger__inhuman-screech.wav` | Wolfsinger, CC BY |
   | `rei_scream` (chamado; 3 variações) | `483763__joao_janz__crazy-creature-screeching-1_1.wav` e `483761__..._1_3.wav` | Joao_Janz, CC0 |
   | `rei_pain` (3) e `rei_death` (1) | `177451`, `177438` e `177441` (`s_pain_slith`) e `177428` (`s_death_slith_01`) | Andromadax24, CC BY |
   | `rei_spit` (3) | `676317__rubberduck9999__gross-monster-spitting-belching-effect-02.flac` e `712957__goony124__zombiespit.wav` | rubberduck9999, CC0; goony124, CC BY |
   | `rei_splat` (2) | `495118__nebulasnails__wet-splat-1.mp3` e `515619__mrickey13__splatsquish-2.wav` | nebulasnails e mrickey13, CC0 |
   | `spore_burst` (3) | `90143__pengo_au__steam_burst.wav`, `208111__planman__poof-of-smoke.wav` e `187332__baidonovan__carbonation-release-and-fizz.wav` | pengo_au, Planman e baidonovan, CC0 |

4. **Campanha:**
   - a linha da fase 6 em `Phases.TABLE` ganha `"boss": "rei_dos_esporos"`
   - o `BossFight` do plano 6 ganha o Rei dos Esporos na tabela de bosses
   - **o fim da luta muda:** o aviso de fim de luta do plano 6 passa a sair quando o boss morreu **e** não sobra nenhum extra dele vivo; no Abominação, que não chama ninguém, isso é na hora em que ele morre, como antes
   - a fita continua em 200/200 a luta toda
5. **Extras:**
   - o `main` cria cada extra com o mesmo `Zombie` da horda, no ponto que a nuvem escolheu, com a força da fase 6, saindo do chão como os outros
   - cada extra leva uma marca de extra (um grupo próprio, além de `zombies`)
   - quando um extra morre:
     - conta nas MORTES e rola a munição
     - **não** anda a campanha
     - atualiza o "RESTAM N" se o boss já caiu
     - fecha a luta se for o último com o boss morto
   - o limite de 18 ou 24 conta só os extras vivos (a metade rastejando da granada não conta como viva, mas a loja espera ela sumir, como hoje)
6. **Acertar o boss:** igual ao Abominação (camada 4, fora do grupo `zombies`, granada pegando ele).
7. **O que os dois bosses têm em comum** *(decisão do Opus, depois da revisão)*:
   - **O problema:** o plano 6 deixou as peças de boss presas ao Abominação. A luta, a barra de vida e o atalho de teste leem direto o nome, a vida, a altura e o grito dele, e o atalho sempre dá a AK.
   - **O que é comum:**
     - sair do chão sem levar dano
     - levar tiro e granada
     - morrer uma vez só
     - ficar caído e afundar
     - o som de dor com intervalo
     - o tapa de perto
     - andar contornando
   - **A solução:** o que é comum vira uma base de boss, e o Abominação e o Rei dos Esporos são feitos em cima dela.
   - Cada boss diz os seus dados próprios: título, nome da barra, texto de chegada, vida, altura, grito da chegada e a arma do atalho de teste (AK no "3b", bullpup grande no "6b").
   - A luta, a barra e o atalho passam a ler esses dados do boss da vez.
   - **O Abominação não muda nada no jogo**: o código dele só é reorganizado, e todos os testes do plano 6 continuam passando sem mudar.
8. **Na tela:** o `BossScreen` do plano 6 usa a altura do peito fixa do Abominação (1,6 m). Ela passa a vir de cada boss: 0,6 × a altura, que dá os mesmos 1,6 m no Abominação e 1,8 m no Rei dos Esporos.
9. **Queimadura no soldado:**
   - a névoa e a nuvem do cuspe tiram vida aos poucos, a cada quadro
   - o aviso de dor (a tela vermelha e o som de dor) toca **no máximo a cada 0,6 s**, para não disparar sem parar
10. **A névoa no ambiente:**
    - a luz da arena ganha um jeito de ligar e desligar a névoa em volume, sempre com densidade zero no resto
    - **um teste confere** que, com ela desligada, a arena fica com a mesma aparência de antes, e que ela desliga sozinha depois da luta e quando a fase recomeça
11. **Peso:**
    - um modelo de 24 mil triângulos, até 24 extras, umas 10 névoas pequenas ao mesmo tempo no pior caso e poucas partículas
    - a névoa em volume só fica ligada nessa luta
    - o Lucas confere se o jogo fica leve quando jogar
12. **Créditos:**
    - o modelo: adhamasalah, CC BY 4.0, com o que mudou (menos triângulos, tentáculos encolhidos, pele verde de fungo, esqueleto e animações do Mixamo)
    - os sons da tabela acima
    - um teste que confere
13. **Recomeço no meio da luta:** começar outra fase (morrer e recomeçar, ou o `Jogar fase.bat`) apaga na hora:
    - o boss, a névoa, as nuvens, as bolas e os círculos
    - os extras
    - a terra
    - a névoa em volume, que é desligada

### Paradas para o Lucas
- **Antes do plano:**
  - ~~ouvir os 16 sons tratados~~ (aprovados em 17/12)
  - ~~trocar as 3 animações~~ (feitas pelo Opus em 17/12; o Lucas olha a foto `C:\Zombie\saidas\zumbi\rei_dos_esporos_anims\fotos\rei_3_animacoes.png`)
- **No meio do plano:** fotos tiradas da câmera do jogo, com a luz da fase 6 ("noite fechada", plano 4):
  - 6 quadros da terra se abrindo e ele saindo com a névoa
  - a névoa com o facho da lanterna passando nela
  - ele de perto: os olhos verdes e os jatos dos ombros
  - a bola de perto, o respingo e a poça
  - um chamado, com as nuvens e os extras subindo
  - um cuspe, com o círculo, a bola no ar e a nuvem depois da queda
  - ele furioso e ele caído
  - a faixa com "RESTAM N INFECTADOS"

### Ordem
O plano 7 vem depois do 6, num ramo que sai do `abominacao`. Ele usa a fase 6 e a fita do plano 1, a loja e o bullpup grande do plano 3, a noite fechada do plano 4 e as peças de boss do plano 6.

### O que fica para quem constrói
- nomes de arquivos de código, funções e constantes
- os trechos exatos e a velocidade de cada animação, para o pé não escorregar, e o momento do tranco e do pico do grito
- o tamanho da cápsula e quanto ele afunda para nascer
- a conta do shader da névoa e das partículas
- o desenho da bola e do anel do círculo

Os números de vida, dano, tempo e distância são o primeiro chute do Opus e se ajustam depois de o Lucas jogar.

## Túneis nos muros (plano 8)

**Desenho conversado com o Lucas em 17/12.** Decisões dele, nas palavras dele quando dá:
- **4 túneis, um em cada muro,** "pro player entender que os zumbis vêm dos túneis" e para eles não ficarem "spawnando do nada"
- **o infectado não sai do túnel:** "ele spawna no chão normal, só que num raio próximo". Continua subindo do chão, como hoje, perto da boca de um túnel, sem quem joga ver nascer
- **só os infectados normais**, inclusive a horda do resgate (plano 9). Os bosses saem do chão como hoje, e os extras do Rei dos Esporos nascem perto dele
- **o visual segue a foto dele** (`C:\Zombie\saidas\tuneis\referencias\boca_do_tunel.png`) "como base apenas", com efeitos especiais e nas proporções do jogo e do muro
- **a boca fica na altura do muro** (1,4 m), como na foto: "deixa assim mesmo na altura"

**Por quê:** hoje o infectado pode nascer em qualquer canto da arena, e às vezes parece que surgiu do nada. Com os túneis, quem joga entende de onde a horda vem.

### O que quem joga vê
**A boca do túnel**, uma em cada muro. **Modelo aprovado pelo Lucas em 17/12** ("Aprovado"), pelas fotos em `C:\Zombie\saidas\tuneis\fotos\` (medidas no `LEIA-ME.txt` da mesma pasta):
- **um portal de concreto colado na face de dentro do muro:** 3 m de largura, 0,3 m de espessura e a altura do muro (1,4 m), com uma capa lascada em cima
- **na frente dele, um poço aberto com a escada:** 10 degraus de 0,2 m descem 2 m, com muretas de concreto de 0,7 m dos lados e um patamar lá embaixo
  - ocupa 3,1 m ao longo do muro e 3,45 m para dentro da arena
  - concreto de blocos grandes, velho e manchado, com as quinas lascadas (textura feita pelo Opus)
- **a porta fica lá embaixo, toda abaixo do chão** (1,8 m × 1,95 m): o muro do jogo continua inteiro por cima, e o corredor passa por baixo dele e some no escuro
- **a grade:** uma folha aberta, encostada na parede do poço; a outra arrancada, caída no patamar: "eles arrebentaram"
- **faixa amarela e preta gasta** em cima da porta e em cima das muretas
- **entulho** nos degraus e no chão na frente
- **por que mudou da caixa com teto** *(decisão do Opus, aprovada nas fotos)*: a câmera olha de cima, e a primeira versão (uma caixa de concreto com teto saindo do muro) só mostrava o teto nos muros de baixo e dos lados. Com o poço aberto, a escada, a grade e a luz aparecem em qualquer muro. A foto da caixa ficou em `C:\Zombie\saidas\tuneis\versao_caixa\`.

**Os efeitos** (pedido do Lucas: "adicione lá os efeitos especiais"; escolhas do Opus):
- **duas luzes amarelas fracas,** acesas o dia todo, porque é embaixo da terra:
  - a lâmpada com grade em cima da porta, que ilumina o poço e **falha de vez em quando** *(decisão do Opus: é a que a câmera vê)*
  - a do corredor, lá no fundo, acesa sem piscar
- fungo verde brilhando fraco nas beiradas das muretas, nos degraus e em volta da porta, da cor dos esporos do Rei, bem mais fraco
- esporos subindo devagar e uma névoa baixa saindo pela escada e se desfazendo na frente da boca
  - feitos só com partículas *(decisão do Opus, depois da revisão)*: a névoa de verdade do Godot continua só na luta do Rei, como manda o plano 7, para não pesar em todas as fases
- **o gemido do túnel:** quando nasce um infectado perto de um túnel, sai um gemido baixo, com eco, lá de dentro. No máximo um a cada 4 s por túnel, para não virar um coro

**As regras:**
- o soldado não entra: a boca é um obstáculo, como o muro
- **o painel colado no muro segura tiro e granada,** como o muro
- **o poço funciona como um obstáculo baixo** *(decisão do Opus, com a forma nova)*: o tiro passa por cima dele, como nos barris e nos sacos, e a granada quica em cima, na altura das muretas, sem cair na escada
- os infectados contornam a boca
- a metade rastejando também não passa por cima do buraco: para na beira
- nenhum infectado entra nem sai do túnel

**Onde ficam** *(decisão do Opus; os pontos exatos são medidos no plano)*:
- muros de cima e de baixo: no meio
- muros dos lados: o meio tem um poste, então a boca fica do lado do poste que tem mais espaço, entre ele e a barreira de concreto de cima do muro (do outro lado, os sacos de areia ficam a uns 3,4 m do poste e a boca não cabe) *(decisão do Opus, depois da revisão)*
  - se a boca de 3 m não couber sem encostar no poste, ela fica até 0,5 m mais estreita nos muros dos lados
  - a barricada aprovada no plano 4 não muda. Peça da barricada em cima do muro, ao lado da boca, pode: fica natural
- longe dos cantos (onde o helicóptero do plano 9 pousa) e dos postes
- a câmera olha para a parte de cima da tela, então o túnel do muro de cima aparece de frente, com a porta e a grade, igual à foto. Nos outros, a escada aparece descendo, de cima e de lado
- **pontos medidos no plano 8:** muro de cima `(0, 0, −28)`, muro de baixo `(0, 0, 28)`, muros dos lados `(±28, 0, 3,5)`, entre o poste (z = 0) e a barreira de concreto (z ≈ 7,6)

### Onde os infectados nascem
- cada infectado normal nasce **num raio perto da boca de um túnel**: de 2 a 8 m da boca, do lado de dentro da arena *(números do Opus)*, e sobe do chão como hoje, com a terra e o som de sempre
- **sempre fora da tela**, com uma folga na borda, e a pelo menos 13 m do soldado, como hoje
- **qual túnel:** sorteado entre os que têm lugar fora da tela, com mais chance para os mais perto do soldado *(decisão do Opus: senão, com o soldado num canto, a horda teria que andar 40 m, e a luta ficaria parada)*
- se nenhum túnel tiver lugar (raro), nasce como hoje, em qualquer lugar fora da tela e a 13 m
- vale para o começo de cada fase, para os +2 de cada morte e para a horda do resgate (plano 9)
- **não muda:**
  - os bosses saem do chão onde saem hoje (o Abominação, de propósito, dentro da tela)
  - os extras do Rei nascem perto dele
  - quantos nascem e o ritmo
- **o que muda no jeito de jogar:** os infectados chegam pelos lados, em grupos, e o começo de cada fase fica um pouco mais calmo, porque eles andam mais. Se ficar fácil, ajusta depois que o Lucas jogar.

### Os jeitos que o Opus pesou (o Lucas deixa o "como" com ele)
- **A. O Opus faz o túnel no Blender (escolhido):** concreto lascado, escada, grade torta e o corredor escuro, com a pedra do muro do jogo e na medida dele. O Lucas vê fotos do ângulo da câmera do jogo antes do plano, como foi com o helicóptero. Os efeitos ficam no código do jogo.
- **B. Montar com blocos simples no Godot,** como o muro de hoje: recusado. Fica quadrado demais, e a grade torta fica feia.
- **C. O Lucas baixar um modelo pronto:** recusado. É difícil achar um que combine com a foto e com a altura do muro.

### Como fica por dentro *(decisões do Opus)*
1. **O modelo (pronto e aprovado):** `C:\Zombie\saidas\tuneis\boca_tunel.glb`, feito pelo Opus no Blender por script, com as peças separadas (painel, muretas, escada, corredor, grade, as duas portas, lâmpadas, fungo, entulho, faixas) e os pontos vazios das duas luzes. Texturas próprias (concreto e faixa). Já na escala do jogo, com o `+Z` virado para dentro da arena.
2. **A tabela:** os 4 túneis entram na `ArenaLayout` (posição e giro), e a conta de "bloqueado" passa a contar as bocas, como conta os obstáculos.
3. **O buraco no chão:** o desenho do chão abre o retângulo do poço (2 cm a mais de cada lado, embaixo das muretas). É só o desenho; quem segura o soldado é a colisão da boca.
4. **A colisão:** duas caixas por boca. O painel, da altura da colisão do muro, segura tiro e granada. O poço, na altura das muretas (0,7 m), é um obstáculo baixo: segura o soldado, os infectados e a granada, e o tiro passa por cima. O mapa dos caminhos dos infectados desvia das duas, porque é feito a partir das colisões.
5. **Os efeitos:** a luz que pisca, o fungo que brilha, os esporos e a névoa saem do código, com a mesma cara dos esporos do Rei, mais fracos.
6. **O nascer:** o `main` troca o sorteio de hoje pelo sorteio perto dos túneis. O "fora da tela" usa a mesma conta da chegada do Abominação (`BossScreen.on_screen`).
7. **O som:** o Opus faz os gemidos com eco a partir dos gemidos que o jogo já tem (`groan`), antes do plano.
8. **Grama, flores, mato e barricada** não ficam em cima das bocas.

### Paradas para o Lucas
- **Antes do plano (feito):** fotos do modelo, do ângulo da câmera do jogo, de dia e de noite; e ouvir o gemido com eco. **O Lucas aprovou os dois em 17/12** ("Aprovado").
  - o plano não faz o modelo nem o som: usa `C:\Zombie\saidas\tuneis\boca_tunel.glb` e os 4 `tunnel_groan_*.ogg` de `C:\Zombie\saidas\sons\tuneis\`, e as medidas (colisão, buraco, pontos das bocas, pontos das luzes) saem do modelo aprovado
- **No meio do plano:** fotos tiradas no jogo de cada túnel, de dia e de noite, e uma foto de cima da arena inteira com os 4.

### Ordem
É o plano 8. Vem depois do Rei dos Esporos (plano 7), num ramo que sai do ramo do Rei. O plano 9 (resgate) sai do ramo dos túneis.

### Não é deste plano
- infectado saindo de dentro do túnel (o Lucas não quer: ele nasce no chão, perto)
- entrar no túnel
- abrir ou fechar a grade

### O que fica para quem constrói
- nomes de arquivos, funções e constantes
- a conta exata do sorteio do túnel
- os pontos exatos das bocas (medidos com o modelo)
- quanto e quando a luz pisca

Os números de raio e de chance são o primeiro chute do Opus e se ajustam depois de o Lucas jogar.

## Posto avançado, helipad e o dia passando (plano 4)
- **Posto militar:** modelos do Sketchfab, com cara mais realista (17/12: o Lucas achou o "Toon Shooter Game Kit" da Quaternius com gráfico fraco). Ele baixou em glTF para `C:\Zombie\downloads\posto-sketchfab\`; fotos tiradas no Godot em `C:\Zombie\saidas\posto\modelos\`.

  | Pasta | O que é | Autor e licença | Cuidado ao usar |
  |---|---|---|---|
  | `sacos-de-areia` | parede de sacos de areia pronta (4,6 × 1,0 m) | G4AGamingLabs, CC BY 4.0 | 20 mil triângulos: poucas cópias |
  | `barreira-de-concreto` | barreiras de concreto, cercas de obra e placas | Myjato, CC BY 4.0 | o arquivo vem em centímetros (escala ×100); **sem o barril vermelho** (`pCylinder4`, material `lambert7`), pedido do Lucas |
  | `cerca-arame` | cerca de tela modular (5 peças) | FrodoUndead, CC BY 4.0 | vem grande demais (6,9 m de altura): reduzir para uns 2,2 m |
  | `caixas-barris-militar` | caixotes de madeira com lona, barris verdes e rede de camuflagem | Mateusz Woliński (jeandiz), CC BY 4.0 | — |
  | `caixa-municao` | caixa de munição de metal (troca a caixinha verde de hoje) | Console Art Cybernetic, licença Standard do Sketchfab (uso comercial liberado dentro do jogo; não pode repassar o arquivo solto) | tamanho real (26 cm): aumentar para aparecer no chão |

- **Fora do posto (17/12, pedido do Lucas):** sem torre de vigia (o soldado não sobe) e sem barraca. Pouca peça com colisão: "prop demais com colisão acaba atrapalhando".
- ~~**Helipad fica para mais à frente (17/12):**~~ **Sem helipad** (decisão do Lucas, 17/12, no desenho do resgate: o pouso é num dos 4 cantos, sorteado). O texto antigo: quando chegar a hora do helipad, o Lucas quer procurar um **posto pequeno já com o helipad dentro**, no estilo do jogo, para o Godot 4.7. O lugar planejado continua o canto inferior esquerdo (perto de x = −22, z = +22), respeitando as folgas da `ArenaLayout`: a luz do meio em (−14, 0, 14) e as manchas de grama.
- **Como o posto fica (aprovado pelo Lucas em 17/12: "Pode trocar... pode seguir"):**
  - **Trocar, não somar:** os 4 obstáculos de hoje viram peças militares, nos mesmos lugares. Continuam 2 altos (seguram o tiro) e 2 baixos (o tiro passa por cima):

    | Hoje | Vira |
    |---|---|
    | caminhonete (alta) | barreiras de concreto com painel de obra, em fila |
    | contêiner (alto) | caixotes empilhados com lona |
    | barris (baixos) | barris verdes com a rede de camuflagem |
    | pneus (baixos) | parede de sacos de areia |

  - **Em cima do muro:** as barreiras de trânsito viram sacos de areia e barreiras de concreto, alternados, com a cerca de tela em alguns trechos. É só enfeite; quem segura os infectados continua sendo o muro.
  - **No chão:** fica como está. A caixa de munição **não é enfeite de chão** (o Lucas, 17/12): ela só troca a caixa que cai dos infectados.
  - **Munição que cai dos infectados:** a caixinha verde vira a caixa de munição nova, com uns 50 cm, e **mantém o brilho amarelo de hoje** (pedido do Lucas). Continua subindo, descendo e girando.
  - **Fora do muro:** caminhão, carro, contêiner vermelho, sofá e árvores ficam como estão, por enquanto.
  - **Chamadas do Opus** (o Lucas pode mudar nas prints):
    - os pneus viram **uma parede reta** de sacos de areia, e não um "ninho" em L. A parede é uma peça só no caminho; o L seria duas.
- **O dia passando, em detalhe (aprovado em 17/12):**
  - a hora muda devagar durante a contagem de 6 s depois da loja
  - os postes e as 5 luzes do meio acendem juntos, na pausa antes da fase 3
  - a fase 4 é a noite de hoje, sem nenhuma mudança
  - **chamadas do Opus:**
    - os vaga-lumes só aparecem com as luzes acesas
    - o poste que falha só falha aceso
    - se a pedra do muro ficar escura demais de dia, a cor dela também segue a hora
  - apagar as luzes no começo do resgate fica para o plano do helicóptero
- **Lanterna do soldado:** continua sempre acesa. A sugestão de ela acompanhar o escuro segue sem resposta do Lucas e vira pergunta quando ele jogar.
- **Abordagem (chamada do Opus; o Lucas deixou o "como" comigo):** cada pacote do Sketchfab traz várias peças num arquivo só. O jogo separa as peças na hora de montar a arena, com uma tabela que diz quais pedaços de cada arquivo formam cada peça.
  - **Descartado: salvar uma cena nova por peça.** O Godot guarda mal as malhas de um glTF importado quando a cena é salva de novo.
  - **Descartado: separar no Blender.** É trabalho manual, fora do projeto, e o Lucas não usa o Blender.
- **O dia passando** (aprovado pelo Lucas). A troca acontece durante a pausa entre as fases:

  | Fase | Hora do dia | Postes |
  |---|---|---|
  | 1 | fim de tarde | apagados |
  | 2 | pôr do sol | apagados |
  | 3 | anoitecendo | **acendem** na pausa antes da fase 3 |
  | 4 | noite | acesos |
  | 5 | noite alta | acesos |
  | 6 | noite fechada (boss forte) | acesos; o poste que falha continua falhando |
  | 7 | amanhecer | acesos; **apagam** quando começa o resgate |

  **Sugestão do Opus:** a lanterna do soldado acompanha os postes (acende no escuro e apaga de manhã).

## Loja de armas (planos 2 e 3; números aprovados pelo Lucas em 17/12)
- **Onde fica:** na pausa entre as fases. O jogo para, a loja abre com o mouse, o jogador compra e aperta "PRÓXIMA FASE", e aí começa a contagem. A primeira loja é a que abre antes da fase 2.
- **Só duas armas na mão** (regra do Lucas): uma principal e a pistola. A principal comprada substitui a atual. O que já foi comprado fica do jogador e dá para trocar de volta na loja sem pagar de novo.
  - **Por isso toda arma principal tem que dar conta da horda inteira sozinha.** Nenhuma é "arma de boss": a escopeta precisa servir para a fase toda, de perto e de longe.
- **Morreu:** volta para a fase 1 só com pistola e M4, sem dinheiro e sem a pistola reforçada.
- **Fora da loja** (decisão do Lucas, 17/12):
  - **sniper:** o tiro é lento e a horda é grande, não combina
  - **pistolas, uzis e revólveres:** a pistola de hoje é a única arma secundária
- **"Metralhadora", para o Lucas, é fuzil de assalto automático.** Não tem metralhadora montada nem bipé.
- **Bullpups entram:** são os três fuzis pretos do canto de baixo, à direita, da imagem do pack. O Lucas aprovou depois de ver a imagem. Conferido por foto em 17/12 (`C:\Zombie\saidas\armas\galeria_ak_bullpup.png`): o de pente curvo é o `Bullpup_3` e o maior, com empunhadura, é o `Bullpup_1`.
- **Regra de equilíbrio** (pedido do Lucas: "cada fase passada fica mais difícil, mas não pode ficar fácil demais"):
  - a arma nova de cada loja **só compensa a vida maior** dos infectados: um fuzil novo derruba um infectado da sua fase em cerca de 0,4 s, como a M4 na fase 1
  - a quantidade, os corredores, a velocidade e quantos vêm juntos continuam subindo, então **cada fase fica mais difícil mesmo com a melhor arma**
  - quem fica sem comprar sente mais: com a M4 na fase 7 são 7 tiros por infectado
  - **a arma principal é sempre mais forte que a pistola**, mesmo com a pistola reforçada no nível 2
- **O que a loja vende e a força de cada coisa** (primeiro chute; M4 e pistola são os números de hoje; o modelo exato de cada arma o Lucas escolhe por prints):

  | Loja antes da | Item | Modelo do pack | Dano por tiro | Tiros por segundo | Pente | Força (dano por segundo) | Para derrubar 1 infectado da fase em que chega | Preço |
  |---|---|---|---|---|---|---|---|---|
  | (começo) | Pistola | a de hoje | 34 | até 6,7 (um clique por tiro) | 12 | 227 | fase 1: 3 tiros | — |
  | (começo) | M4 | `AssaultRifle2_1` (a de hoje) | 26 | 11 | 30 | 286 | fase 1: 4 tiros (0,36 s) | — |
  | fase 2 | Escopeta (bomba) | `Shotgun_1` | 8 bagos × 22 | 1,8 | 6 | 317 de perto, 254 a 15 m | fase 2: 1 tiro até 15 m | $1.000 |
  | fase 2 | Pistola reforçada nível 1 | (a mesma) | 38 | até 6,7 | 12 | 253 | — | $800 |
  | fase 3 (Grandão) | AK-47 | `AssaultRifle_2` (sugestão do Opus, a clássica de madeira) | 34 | 9,5 | 30 | 323 | fase 3: 4 tiros (0,42 s) | $2.000 |
  | fase 4 | Bullpup | `Bullpup_3` (pente curvo, o de cima na imagem) | 30 | 12 | 40 | 360 | fase 4: 5 tiros (0,42 s) | $3.000 |
  | fase 5 | Escopeta de combate (12) | `Shotgun_ShortStock` | 8 bagos × 22 | 2,4 | 8 | 422 de perto, 338 a 15 m | fase 5: 1 tiro até 15 m | $3.000 |
  | fase 6 (Rei dos Esporos) | Bullpup grande | `Bullpup_1` (o maior, com empunhadura, o de baixo na imagem) | 35 | 12 | 60 | 420 | fase 6: 5 tiros (0,42 s) | $4.500 |
  | fase 7 (resgate) | Pistola reforçada nível 2 | (a mesma) | 42 | até 6,7 | 12 | 280 | fase 7: 4 tiros em vez de 5 | $1.500 |

  - Cada loja tem uma coisa nova. A pistola nível 2 fica para a última fase, para a horda do resgate.
  - **Reserva máxima:** M4 e AK 300, bullpup 320, bullpup grande 360, escopeta 48 cartuchos, escopeta de combate 64. A pistola continua infinita.
  - **Munição total:** pente + reserva. Escopeta: 6 + 48 = 54. Escopeta de combate: 8 + 64 = 72. Toda pausa entre fases enche tudo de novo.
- **Escopetas equilibradas** (só existe uma arma principal):
  - cada tiro solta 8 bagos num leque estreito, e cada bago para no primeiro infectado que encontra
  - de perto, contra um infectado só, todos os bagos acertam e ele cai com 1 tiro
  - numa horda colada, os bagos se espalham pela primeira fila e derrubam ou machucam 2 ou 3 de uma vez
  - de longe ela perde força, mas nunca fica inútil: dano cheio até 10 m, caindo até 60% a 20 m ou mais
  - **o preço dela:** pente pequeno e recarga de uma munição por vez
  - comparada ao fuzil da mesma loja, ganha de perto e perde de longe
  - **cuidado para o plano 2:** os bagos que acertam o mesmo infectado no mesmo tiro somam e viram um golpe só. Senão, cada tiro tocaria 8 sons de acerto, 8 jatos de sangue e um empurrão 8 vezes maior.
- **Dinheiro ao passar de fase** (primeiro chute):
  - fase 1 = $1.000, fase 2 = $2.000, fase 3 (Grandão) = $3.000, fase 4 = $2.000, fase 5 = $2.500, fase 6 (Rei dos Esporos) = $4.000; total de $14.500
  - tudo da loja custa $15.800, então não dá para comprar tudo
  - **regra do Lucas (17/12): sempre sobra dinheiro para pelo menos uma melhoria da pistola.** As 5 armas principais custam $13.500; com a pistola nível 1 ($800), dá $14.300, menos que os $14.500 da campanha. Só não dá para levar também a nível 2.
  - quem vai pelos fuzis compra a pistola nível 1 já na primeira loja, a AK, o bullpup e o bullpup grande assim que aparecem, e ainda a pistola nível 2 no fim
  - **teste obrigatório no plano 3:** a soma do dinheiro de todas as fases é pelo menos o preço das 5 principais mais a pistola nível 1, e é menor que o preço de tudo; e o caminho dos fuzis acima cabe, loja por loja
- **Munição que cai dos infectados:**
  - continua a chance de hoje (16% por kill, quando a reserva da arma principal não está cheia)
  - dá munição para a arma principal que o jogador tem: 30 balas nos fuzis (como hoje), 8 cartuchos na escopeta e 10 na escopeta de combate
  - o aviso diz o nome da arma, por exemplo "+30 MUNIÇÃO AK-47" ou "+10 CARTUCHOS ESCOPETA DE COMBATE"
  - **conta da munição** (estimada, para conferir jogando):
    - cai uma caixa a cada 6 kills, mais ou menos
    - com a arma da sua época, as caixas dão conta da fase: na escopeta de combate, cada caixa rende uns 6 infectados; sozinha, a munição cheia dá para uns 40 a 60
    - na fase 7 fica apertado, igual à AK, e é para ser assim
    - quem continua com uma arma velha numa fase avançada vai ficar sem munição e cair na pistola, que é infinita
  - **caixa nova:** o Lucas vai procurar um modelo de caixa de munição militar (hoje é uma caixa verde com uma faixa amarela, feita no código)
- **Pegada e recarga de verdade** (pedido do Lucas, 17/12; vale para toda arma, e o plano 2 tem que cobrir):
  - **Segurar do jeito certo:**
    - Cada arma tem os seus pontos: a mão direita no cabo, e a mão esquerda no guarda-mão (fuzis) ou na bomba (escopeta).
    - Cada arma também tem a sua pose de mirar, correr, deslizar e jogar granada (hoje é a tabela `POSES` do `soldier_rig.gd`, só com pistola e M4).
    - O Lucas aprova por prints de cada arma, de frente, de lado e na câmera do jogo.
  - **Recarga de acordo com o tipo de arma:** hoje a recarga é só a arma inclinada balançando.
    - **Só o movimento** (decisão do Lucas, 17/12): nenhum pente cai nem aparece solto. A mão faz o gesto na arma.
    - **Fuzis (M4, AK e os dois bullpups; no bullpup, o pente fica atrás do gatilho):**
      - a mão esquerda vai ao pente e puxa para baixo
      - desce até o colete e volta encaixando
      - se o pente estava vazio, a mão ainda puxa o ferrolho
    - **Escopetas:**
      - uma munição por vez: a mão vai ao cinto e põe na arma, e cada uma soma 1 no contador
      - dá para atirar no meio e parar a recarga
      - no fim, a mão puxa a bomba
    - **Pistola:** a mão esquerda faz o mesmo gesto de troca de pente e, se estava vazia, puxa o ferrolho.
  - **Sugestão do Opus:** o movimento das mãos é feito no código, pelo mesmo sistema que hoje coloca as mãos na arma. O Mixamo não tem recarga de escopeta uma por uma, e misturar animação de corpo inteiro com a mira causaria bugs. Se o Lucas preferir, dá para testar a recarga de fuzil do Mixamo antes.
- **Divisão em duas partes**, para pegar bug cedo:
  - **Armas na mão (plano 2):** as 7 armas com pegada, tiro (incluindo os bagos da escopeta), recarga e sons. Por enquanto, elas são testadas pelo `Jogar fase.bat`, com uma tecla só de teste para trocar de arma.
  - **Loja e dinheiro (plano 3):** a tela da loja na pausa, o dinheiro por fase, a melhoria da pistola e o recomeço sem nada ao morrer.
- **Sons** (prontos em 17/12, em `C:\Zombie\saidas\sons\armas\`, tratados para fone de ouvido):
  - AK, escopetas e bullpup (Savage .300 Blackout) vêm da biblioteca de tiros CC0 que o Lucas já tinha; a escopeta ganhou grave e um "bum" para soar como calibre 12, e a recarga fica uns 10 dB abaixo dos tiros (a recarga nunca cobre o tiro)
  - pente e ferrolho foram recortados das 2 recargas que já existiam; os picos estourados da recarga da pistola foram consertados em Python
  - a bomba da escopeta vem do som que o Lucas baixou (jeseid77, licença Sampling+, exige crédito)
  - o bullpup grande usa o tiro do EvanBoyerman e o cartucho entrando vem do CombatSFX4You; os dois são "não comercial", e **o Lucas vai negociar a licença** com os autores (decisão dele, 17/12)
  - o tiro do Keatonmcq foi descartado: quase metade do tiro está no teto (trechos achatados de até 20 ms), e a tentativa de conserto não salvou
- **Precisa baixar (modelo):** a caixa de munição militar, de preferência CC0 e no estilo low poly do pack de armas.

## Loja na tela (plano 3; aparência e regras aprovadas pelo Lucas em 17/12; desenho aprovado: "Top")
**Para que serve:** é o momento de respirar entre as fases. O jogador vê o que ganhou, escolhe com o que vai encarar a próxima horda e decide se gasta agora ou guarda dinheiro para a arma que vem depois. Os números (preços, dinheiro, força das armas) estão na seção "Loja de armas" acima; aqui fica **como a loja funciona e aparece**.

**Desenho aprovado:** a "Vitrine", em `C:\Zombie\saidas\loja\.superpowers\brainstorm\1003-1797486458\content\loja-vitrine-v3.html` (abre no navegador; as fotos das armas ficam na mesma pasta). O Lucas escolheu entre 3 desenhos (vitrine, armeiro com lista e ficha militar) e pediu duas trocas de texto: **"EQUIPADA"** (não "NA MÃO") e **"SEM $ SUFICIENTES"** (não "FALTA $...").

### Quando a loja abre
1. Cai o último infectado da fase N (fase 1 a 6). O dinheiro da fase entra na hora e a faixa avisa `FASE N CONCLUÍDA  +$X`.
2. O jogo continua rodando um pouco antes da loja, para o jogador ver o último cair (cada fase chama exatamente o seu total, então nenhum infectado vivo sobra):
   - **pelo menos 1,5 s** depois do último infectado *(chamada do Opus, aprovada)*
   - **e até sumir a última metade rastejando** (pedido do Lucas, 17/12). O infectado morto por granada já conta como morto, mas a metade de cima dele ainda rasteja até o soldado por 3 s e afunda no chão em mais 1,5 s (`Zombie.CRAWL_TIME` e `CRAWL_SINK_TIME`). A loja espera essa cena acabar, para não abrir com uma metade congelada no meio do caminho.
   - **no máximo** `CRAWL_TIME + CRAWL_SINK_TIME + 0,5 s` (5 s hoje), calculado das constantes, para a loja nunca deixar de abrir
   - a metade rastejando não machuca o soldado (é assim hoje), então essa espera não tem perigo
3. A loja abre: o jogo **para** (a mesma pausa do Esc) e o mouse aparece. A munição de todas as armas já está cheia (o `refill_for_phase` do plano 1).
4. O jogador compra, equipa ou melhora quanto quiser e clica em **PRÓXIMA FASE**. A loja fecha, o mouse some e começa a contagem de 6 s que já existe (plano 1). Depois, a fase N+1.
- **Na fase 7 não tem loja:** ao acabar a fase 7, vem a vitória (e, no último plano, o resgate).
- **Com a loja aberta, o Esc não faz nada** (a loja já é uma pausa) e o "PAUSADO" nunca aparece por cima dela. Ninguém morre com a loja aberta, porque o jogo está parado.
- **Só o mouse fecha a loja** (o botão PRÓXIMA FASE). Enter e Espaço não, para ninguém pular a loja sem querer. *(chamada do Opus)*
- **Aviso de recorde:** se a fase também bateu o recorde, o `NOVO RECORDE` do plano 1 aparece quando a contagem começa, depois da loja. Assim ele não apaga o `FASE N CONCLUÍDA  +$X`, porque a faixa mostra um aviso por vez. *(chamada do Opus)*
- **Com a loja aberta, o HUD normal some** (fita de cima, cantos e mira): só a loja fica na tela, por cima do jogo escurecido. *(chamada do Opus)*

### O que a loja vende
- **A loja acumula:** cada item aparece na loja de antes de uma fase (a coluna "Loja antes da" da tabela) e continua à venda em todas as lojas seguintes. A primeira loja (antes da fase 2) tem a M4 e a escopeta; a última (antes da fase 7) tem as 6 armas principais.
- **A M4 já é do jogador** desde o começo.
- **Pistola:** o nível 1 aparece na loja antes da fase 2 e o nível 2 na loja antes da fase 7, **e só depois do nível 1**. Quem não comprou o nível 1 vê, na loja da fase 7, o nível 1 para comprar; comprando, o nível 2 aparece na hora, se ainda der.
- **Fica fora da loja:** vender arma, devolver compra, granada (continua caindo dos infectados), munição avulsa (a pausa já enche tudo), roupa do soldado.

### Dinheiro
- Ganha só ao passar de fase (o valor de cada fase está na "Loja de armas") e gasta só comprando. Nunca fica negativo.
- Aparece **só na loja** (canto de cima, à direita) e no aviso `FASE N CONCLUÍDA  +$X`. Durante a luta não aparece, porque a fita de cima já está cheia.
- Escrito com ponto nos milhares: `$800`, `$1.000`, `$14.500`, `$0`.

### Comprar, equipar e melhorar
- **COMPRAR (arma principal):** paga, a arma passa a ser do jogador até ele morrer e **vai direto para a mão**, com pente e reserva cheios (o `give_primary` do plano 2). A que estava na mão fica guardada.
- **EQUIPAR:** uma arma já comprada volta para a mão, de graça e cheia.
- **Só uma principal na mão** (regra do Lucas); as outras compradas ficam guardadas na loja.
- **MELHORAR (pistola):** paga e sobe um nível: dano 34 → 38 → 42. O modelo da pistola é o mesmo.
- Dá para fazer várias coisas na mesma loja, enquanto tiver dinheiro.

### Como a tela é (a Vitrine)
- **Fundo:** o jogo parado, escurecido.
- **Em cima, à esquerda:** a fita amarela `ARSENAL DO POSTO`, um pouco torta, no estilo da fita "INFECTADOS". Logo abaixo: `FASE N CONCLUÍDA · +$X · PRÓXIMA: FASE N+1`, com o `+$X` em verde-esporo.
- **Em cima, à direita:** `DINHEIRO` pequeno e o valor grande, na letra do HUD.
- **No meio, os cartões das armas principais à venda**, na ordem da tabela da loja (M4, escopeta, AK-47, bullpup, escopeta de combate, bullpup grande). Até 4 cartões numa fileira só; com 5 ou 6, duas fileiras de 3, com os cartões menores para caber junto com a faixa da pistola. Cada cartão tem:
  - a **foto da arma** de lado, sobre um fundo claro cor de areia (as armas são escuras e somem num fundo escuro)
  - o **nome** da arma (o `name` da `Weapons.TABLE`)
  - **FORÇA:** o número e uma barra. A força é o dano por segundo: dano × bagos ÷ tempo entre tiros, arredondado. É calculada da tabela, nunca escrita à mão. A barra cheia é a maior força entre as 7 armas. Os números saem um pouco diferentes da tabela da "Loja de armas", que arredondou os tiros por segundo: M4 289, escopeta 320, AK-47 324, bullpup 361, escopeta de combate 419, bullpup grande 422, pistola 227 / 253 / 280 (o Lucas foi avisado em 17/12).
  - **PENTE:** o número e uma barra. A barra cheia é o maior pente (60).
  - a etiqueta vermelha **NOVO**, um pouco torta, no canto da foto, só no item que chegou nesta loja
  - **um botão, que é sempre um destes:**

    | Situação | Texto | Aparência |
    |---|---|---|
    | é a arma principal atual (mesmo que o soldado esteja com a pistola na mão) | `EQUIPADA` + um sinal de visto | contorno verde-esporo; não clica |
    | é do jogador, mas está guardada | `EQUIPAR` | contorno creme |
    | não é do jogador e o dinheiro dá | `COMPRAR $X` | amarelo, letra escura |
    | não é do jogador e o dinheiro não dá | `SEM $ SUFICIENTES` | cinza; o cartão inteiro fica apagado (foto sem cor, textos fracos); não clica |

- **Embaixo, à esquerda, a faixa da pistola:** a foto da pistola, `PISTOLA` e, em letra menor, `sempre com você · dano 34` (sem melhoria) ou `sempre com você · nível N · dano D`. Do lado, 3 quadradinhos (cheios = nível + 1) e um destes:
  - `MELHORAR $X` (amarelo), se o próximo nível já está à venda e o dinheiro dá
  - `SEM $ SUFICIENTES` (cinza), se está à venda e o dinheiro não dá
  - `nível 2 chega na loja da fase 7` (texto, sem botão), se o próximo nível ainda não chegou
  - `NÍVEL MÁXIMO` (texto), no nível 2
- **Embaixo, à direita:** o botão grande amarelo `PRÓXIMA FASE` com um triângulo de "seguir".
- **O sinal de visto e o triângulo são desenhados** (linhas e um triângulo), não são letras: a letra do HUD (Black Ops One) não tem esses símbolos.
- **Passar o mouse** num botão que clica deixa ele um pouco mais claro.
- **Som:** comprar e melhorar tocam o `pickup`; equipar e PRÓXIMA FASE tocam o `click` (os dois já existem no jogo). Botão que não clica não toca nada.
- **Tamanho:** a tela escala como o resto do HUD (`HudStyle.scale_for`; as medidas são para 1600×900).

### Fotos das armas
- Cada arma tem uma foto de lado com fundo transparente, tirada do próprio modelo 3D por um script de ferramenta e guardada no projeto (uma imagem por arma). Assim a loja não precisa montar 7 modelos 3D a cada abertura.
- Já existe uma prova de que funciona: as fotos dos desenhos, em `C:\Zombie\saidas\loja\armas\`. O script do plano gera as fotos de novo a partir dos modelos da `Weapons.TABLE`, para elas baterem com o jogo.

### Morrer
- Morrer recarrega a cena, como hoje: volta para a fase 1 com $0, só a pistola sem melhoria e a M4. Nada da loja sobrevive à morte.

### Testar pelo `Jogar fase.bat`
- Com `--fase=N` e N de 2 a 7, o jogo começa com **a soma do dinheiro das fases 1 até N−1** (o que um jogador teria ganhado), só com pistola sem melhoria e M4, e **abre a loja de antes da fase N** antes da contagem. Assim dá para testar cada loja.
- Morrer e apertar Enter recomeça na mesma fase, com a loja de novo e o mesmo dinheiro (é de propósito, para testar).
- Com `--fase=1`, nada muda. A tecla T do plano 2 continua funcionando só no teste.

### Abordagens (como construir a tela)
1. **Desenhar a loja no código, como o resto do HUD** (o `Hud` desenha tudo com `draw_*` e não tem botões). A tela ficaria igual ao HUD, mas o clique, o "passar o mouse" e o botão apagado teriam que ser feitos à mão, com mais chance de bug.
2. **Montar a loja com botões e caixas prontos do Godot** (`Button`, `TextureRect`, contêineres), pintados com a letra e as cores do HUD. O Godot já cuida do clique, do "passar o mouse" e do botão desligado, e a loja funciona com o jogo parado.
3. **Uma loja dentro do mundo**, um caixote no posto avançado onde o soldado vai até lá. Descartada, porque o Lucas escolheu uma tela na pausa.
- **Escolha do Opus: a 2**, com as regras da loja (dinheiro, o que está à venda, comprar, equipar, melhorar) numa classe só de lógica, sem tela, testada sozinha. A tela só lê essa lógica e chama as ações dela. É o caminho com menos chance de bug, que é o que o Lucas pediu.

### Testes que o plano 3 precisa ter
- Os do dinheiro, da "Loja de armas": a soma de todas as fases é pelo menos o preço das 5 principais mais a pistola nível 1, e é menor que o preço de tudo; e o caminho dos fuzis cabe, loja por loja.
- Comprar sem dinheiro não muda nada; comprar um item que ainda não chegou não muda nada; comprar de novo uma arma que já é sua não cobra.
- O nível 2 da pistola não é vendido antes do nível 1.
- O botão de cada cartão bate com a tabela das 4 situações.
- Esc com a loja aberta não pausa nem despausa; PRÓXIMA FASE fecha a loja, esconde o mouse e começa a contagem.
- Morrer zera dinheiro, armas compradas e nível da pistola.
- `--fase=N` começa com o dinheiro certo e com a loja aberta.

### Fica para quem constrói
Medidas exatas, cores de "passar o mouse", nomes das funções internas e se os cartões aparecem com uma pequena animação. Os textos, as regras e as quatro situações do botão acima são fixos.

## Resgate de helicóptero e a cena final (plano 9, o último)

**Desenho conversado com o Lucas em 17/12.** Decisões dele, nas palavras dele quando dá:
- **sem helipad:** o lugar do pouso é sorteado entre os 4 cantos da arena, "para que não fique manjado para o player"
- **o atirador só mata os infectados que estão aparecendo na tela**, com dano um pouco menor que a M4 do jogador: "é só uma ajuda, não o trampo do jogador"
- o que o atirador mata **não conta nas MORTES**, mas **solta munição normalmente**
- **uma seta na tela** para achar o helicóptero
- o bombardeio é de **caças soltando bombas**
- a última bomba em **câmera lenta, com clarão**
- morrer depois do pouso: **"RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO"**
- já decidido antes (16 e 17/12): o atirador tem a skin do soldado e uma M4 e não morre; a cena final toca inteira e não pode ser pulada; os bosses do bombardeio são cópias; o único texto da cena final é "VOCÊ FOI RESGATADO" e "VOCÊ SOBREVIVEU" (veja "O fim")
- **os túneis nos muros entram antes** (plano 8, pedido do Lucas em 17/12: "adiciona elas também")
- **mais decisões dele (17/12, quando mandou os arquivos):**
  - **o atirador desce do helicóptero** quando ele pousa e fica de pé ao lado, com a porta livre, atirando nos infectados da tela. Na cena final, o soldado sobe enquanto o atirador ainda atira; o soldado se senta, o atirador sobe e os dois vão embora
  - **a fumaça do pouso é vermelha, de sinalizador** (era azul; o Lucas trocou em 18/12, vendo a prévia: "a fumaça pode ser vermelha de sinalizador")
  - **o helicóptero fica azul-noturno onde era branco, com as hélices pretas** (depois, ainda em 17/12, mudou para camuflado preto; em 18/12 o Lucas fechou: **helicóptero e caças no mesmo camuflado azul-noturno da caminhonete**, `uh1y_camo_azul.glb` e `f35_camo_azul.glb`)
  - **a subida e a decolagem são feitas pelo código** ("siga a premissa procedural"). A animação de subir do Mixamo veio sem "In Place", e o código acerta ela no helicóptero; o atirador sobe do mesmo jeito. *(Mudou em 17/12: a "Climbing" não serviu, e a subida e o sentar foram montados no Blender; o Lucas aprovou a prévia. Veja "O atirador", em "Como fica por dentro".)* Não existe animação do helicóptero subindo: o voo é todo do código
  - **no resgate, a corrida do Shift fica mais lenta**, "pra evitar dele ficar chegando rápido"
  - o som novo da granada HE (o do robinhood76) entra no plano 3, não aqui
  - **menu principal:** vai ter, mas "lá pra frente"; primeiro termina a campanha

**Por quê:** é o fim da campanha e da história do fungo. A abertura promete "O resgate está vindo", e aqui ele chega.

### O que quem joga vê

**1. O resgate começa** quando morre o último dos 250 da fase 7:
- a fita mostra 250/250 por 2 s, como no fim de toda fase, e depois vira **"RESGATE · 0:58"**, descendo até "0:00"
- a faixa de mensagens mostra **"RESGATE EM 60s"**
- não tem loja
- os postes e as luzes do meio apagam (já está amanhecendo; plano 4)
- **a lanterna do soldado apaga junto** (pergunta do Lucas, 18/12: "está incluso pra apagar a lanterna do player?"): já é de manhã. Ela volta a acender ao morrer ou recomeçar. Nas fases 1 a 7 ela continua sempre acesa; seguir o escuro nas outras fases continua uma pergunta para quando ele jogar
- **o que enche** *(decisão do Opus, igual à chegada dos bosses)*: a munição enche (pente e reserva), e as granadas sobem para 3 se o soldado tiver menos. A vida não enche.
- **a corrida fica mais lenta** (pedido do Lucas): do começo do resgate até a cena final, correr com o Shift leva o soldado a **6,0 m/s** em vez de 7,8
  - *(número do Opus)* ainda passa dos corredores mais rápidos da fase 7, que chegam a 4,9 m/s; andar continua 4,8 m/s
  - o deslize e o gasto de fôlego não mudam *(decisão do Opus)*
  - ao morrer ou recomeçar, a corrida volta ao normal
- **a horda volta com o +2, até o teto de 450** *(teto: decisão do Lucas, 17/12, para não pesar na placa de vídeo e no processador; a conta é do Opus)*:
  - começa com 12 chegando, que é o começo da fase 7
  - cada infectado que morre chama mais 2, com a força da fase 7, até terem saído **450 no resgate** (contando os 12 do começo); depois disso não vem mais ninguém
  - ao mesmo tempo no mapa continua o limite de vivos da fase 7 (90), como hoje
  - vale também para as mortes do atirador: é a regra dos esporos
- **o canto do pouso é sorteado** entre os 4, menos o canto mais perto do soldado nessa hora *(decisão do Opus: senão ele poderia já estar parado lá e não precisar correr)*. Ninguém sabe qual foi sorteado até o helicóptero aparecer.

**2. O helicóptero chega:**
- uns 20 s antes do pouso, ele aparece longe, fora do muro, voando para o canto sorteado. O som dele tem posição: cresce conforme ele chega perto.
- uns 15 s antes do pouso, **o atirador começa a atirar**, sentado na porta aberta (regras abaixo). Se o helicóptero ainda estiver fora da tela, os rastros dos tiros entram vindo de fora dela.
- **o pouso**, aos 0:00:
  - ele desce no canto sorteado
  - nos últimos segundos da descida, o vento da hélice levanta poeira e empurra os infectados para fora do lugar do pouso
  - quando encosta no chão, sobe a **fumaça colorida: vermelha, de sinalizador** (pedido do Lucas; era azul até 18/12)
  - pousado, o corpo dele vira um obstáculo, e a horda contorna
  - **o atirador desce** (pedido do Lucas): logo depois do pouso, ele desce pela porta, dá uns passos para o lado e fica de pé no chão, ao lado do helicóptero, deixando a porta livre. Dali continua atirando. Como desce (Lucas, 17/12: "já que ele tá de frente, é só ele cair pra frente mesmo"): sentado na porta, escorrega até a borda e cai de pé para a frente. Antes de subir, ele guarda a M4 nas costas e anda até a porta (a "volta"). As duas animações estão prontas em `saidas\resgate\descida\`, aprovadas pelo Lucas em 17/12 e depois deixadas mais rápidas a pedido dele ("tá muito lerdo, tem zumbis vindo"): 2,6 s cada
- a fita vira **"CORRA PARA O HELICÓPTERO"**, e a faixa mostra a mesma frase

**3. A seta** (pedido do Lucas):
- aparece no pouso e fica até a cena final começar
- com o helicóptero fora da tela, a seta fica na beira da tela, apontando para ele
- com o helicóptero na tela, ela fica em cima da porta, balançando *(decisão do Opus)*
- na cor amarela do HUD

**4. O helicóptero espera:** depois de pousar, ele fica lá, com a hélice girando e o atirador de pé ao lado, atirando, até o soldado chegar. Não tem tempo limite *(decisão do Opus)*.

**5. Chegar:** o soldado encosta na porta (a uns 1,5 m do lugar de entrar) e a cena final começa.

**O atirador:**
- o mesmo modelo do soldado, com a M4
- na chegada, atira sentado na porta aberta; pousado, desce e atira de pé no chão, ao lado da porta, sem tapar a passagem (pedido do Lucas)
- não morre e não pode ser atingido; os infectados não vão atrás dele, continuam indo atrás do soldado *(decisão do Opus)*
- **só atira nos infectados que estão aparecendo na tela de quem joga**, primeiro no mais perto do soldado (pedido do Lucas: é uma ajuda)
- **20 de dano por tiro** (a M4 do jogador tira 26), em rajadas de 4 tiros a 8 por segundo, com 0,6 s de pausa entre as rajadas *(primeiro chute do Opus)*
  - na conta, derruba um infectado da fase 7 a cada uns 2 s, e quem joga continua fazendo a maior parte
- os tiros têm o rastro, o clarão na boca da arma e o som da M4, mais baixo
- o que ele mata **não conta nas MORTES** de quem joga, mas **solta munição e granada** com as regras de sempre
- nunca machuca o soldado

**Morrer no resgate:**
- é como qualquer morte: volta uma fase, para a loja antes da fase 6, com o que se tinha lá *(decisão do Opus, 18/12: é a regra do `Checkpoint` que o Lucas pediu em 17/12 para toda morte; o "volta para a fase 1" que estava aqui é de antes dela)*
- **tela de morte:**
  - antes do pouso: **"RESGATE · FALTAVAM 23s"**, com os segundos que faltavam, arredondados para cima
  - depois do pouso: **"RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO"** (texto do Lucas). A frase é longa: a letra diminui para caber, se precisar.
- o recorde fica "FASE 7". Só quem termina a cena final ganha "RESGATADO".

**Pausa:** o Esc pausa normalmente durante os 60 s e a espera. Na cena final não pausa *(decisão do Opus: ela é curta e não pode ser pulada)*.

### A cena final (não pula, uns 30 s)
- o HUD some e entram as faixas pretas de cinema, as mesmas da abertura
- **sem legenda nenhuma** (pedido do Lucas, 18/12, vendo a prévia: "sem legenda, irmão, na cinematográfica"). O único texto é o do fim
- nada machuca o soldado, e a horda continua se mexendo nas tomadas da arena
- **a câmera não mostra o que não ficou 100%** (pedido do Lucas, 17/12: "na hora de montar a cinemática, foque em não mostrar muito os pontos fora do normal que não deram para ser 100% corrigidos"). Os pontos conhecidos e como cada tomada os evita *(decisões do Opus)*:
  - **os pés no chão:** a ponta da bota esquerda do idle do jogo entra 1 cm no chão (é do próprio idle) e, na subida, a ponta da bota afunda 1,4 cm no empurrão. Nas tomadas perto, a câmera não fica na altura do chão olhando os pés: enquadra da cintura para cima ou olha de cima. Na descida, a fumaça vermelha do pouso ajuda a cobrir os pés
  - **o atirador virando no lugar:** se ele virou para mirar, o código o vira de volta para fora antes da volta (uns 0,3 s, sem dar passo). Essa virada acontece num corte de tomada, ou com ele longe ou fora do quadro
  - **o piloto** é uma pose parada (não respira, não mexe) e os dedos entram um pouco no manche e na alavanca, porque a mão fecha em volta deles. Ele só aparece pelo vidro, de longe ou com o helicóptero se mexendo; nada de close na cabine
  - **lá dentro, a mão do soldado** passando do teto para o assento fica até 3 cm longe do apoio. A câmera de fora não dá close nessa hora
  - **o caça camuflado** perdeu as linhas dos painéis, e as caudas clareiam vistas de trás. Ele só aparece de cima e passando rápido, como já está nas tomadas
  - **a hélice girando** vira um disco borrado, que de perto pode parecer estranho. Nas tomadas baixas e perto, a câmera fica abaixo do disco ou corta antes de entrar nele
  - **o infectado andando escorrega o pé** (é do andar de hoje; o Lucas decidiu deixar assim, 17/12: "O pé tá de boa, não precisa"). No bombardeio a câmera fica bem alta, como já está nas tomadas; nada de tomada baixa seguindo infectado andando
  - a prévia da cena final, no Godot, é onde o Lucas confere isso antes do plano 9. Se aparecer mais algum ponto assim nela, ele entra nesta lista
- **as tomadas** *(tempos aproximados, decisão do Opus)*:
  1. **Subir** (uns 5 s): a câmera desce perto do helicóptero, de lado. O soldado vai até a porta e sobe "como uma pessoa faz", enquanto o atirador, de pé ao lado, continua atirando na horda que vem (pedido do Lucas).
     - antes de pôr as mãos no helicóptero, ele pendura a arma principal nas costas, pela alça *(decisão do Opus: é o que um soldado de verdade faz, e a subida usa as duas mãos)*
  2. **Sentar e o atirador subir** (uns 4 s): lá dentro, o soldado se senta no banco. O atirador dá a última rajada, pendura a M4 pela alça, sobe do mesmo jeito e se senta na porta, com as pernas para fora *(decisão do Opus: é assim que o atirador de porta voa de verdade)*. **Sentado na porta, ele tira a M4 das costas e volta a atirar enquanto o helicóptero ainda está no chão** (pedido do Lucas, 17/12).
  3. **A decolagem** (uns 5 s): o helicóptero sobe inclinando para a frente. **Quando ele começa a subir, o atirador para de atirar e só segura a M4**, com o cano para baixo (pedido do Lucas, 17/12: "se caso helicóptero no chão, deixa ele atirando, aí quando ir subindo, segura a M4"). A câmera acompanha de baixo.
  4. **Voando reto** (uns 3 s): ele se afasta voando reto, com o atirador segurando a M4, e o som some aos poucos.
  5. **O bombardeio** (uns 10 s): corta para a arena vista bem de cima, inteira, cheia de infectados e de cópias dos dois bosses andando.
     - os caças passam por cima em 3 passadas, 2 caças em cada, e cada caça solta uma fileira de 4 bombas que explodem pela arena (24 bombas, mais a última). As 6 fileiras caem em faixas diferentes, todas dentro do muro, e nenhuma cai perto do lugar da última bomba *(decisão do Opus, depois da prévia: com 5 bombas por caça, as explosões viravam um tapete só e a fumaça cobria a arena inteira)*
     - as explosões matam todo mundo, com as mortes de sempre (a metade rastejando e os bosses caindo), menos **alguns infectados que voam longe** com a explosão (veja abaixo)
     - a tela treme a cada explosão
  6. **O fim** (uns 5 s): a última bomba explode em câmera lenta, o clarão cobre a tela de branco, o branco abre sobre a arena e aparece **"VOCÊ FOI RESGATADO"**, e logo abaixo **"VOCÊ SOBREVIVEU"** (pedido do Lucas, 18/12: "é só VOCÊ FOI RESGATADO e VOCÊ SOBREVIVEU e já era"). O recorde vira "RESGATADO".
     - as duas frases usam as letras e as cores do HUD: a primeira menor, em creme; a segunda grande, em amarelo, uns 0,8 s depois
     - **sem** as linhas MORTES e TEMPO *(decisão do Opus, pelo "e já era")*. A dica do Enter só aparece uns 3 s depois das duas frases, pequena, para o jogador saber como recomeçar *(decisão do Opus: sem ela ninguém sabe sair da tela)*
     - as mortes do bombardeio não contam nas MORTES, como as do atirador
     - o Enter começa a fase 1 direto, como hoje; a abertura só aparece na primeira partida
- **os sons:** a hélice, os tiros do atirador, os caças passando e as bombas (`bomba_1` e `bomba_2` nas fileiras; a última, em câmera lenta, toca a `bomba_final`)
- **no jogo, a cena é a prévia aprovada** *(decisões do Opus, 18/12, no plano 9)*:
  - as faixas entram sobre a câmera do jogo; no corte para a primeira tomada, a horda de verdade, as caixas e as granadas somem e entra a horda da prévia, com o soldado a 6,8 m da porta. O corte esconde a troca
  - o soldado aparece com a M4 na cena, como na prévia, qualquer que fosse a arma dele
  - as câmeras ficam no espaço do helicóptero (a da tomada 5 também), então a cena é a mesma nos 4 cantos. Os 6 postes somem do corte da tomada 5 até o bombardeio
  - o texto do fim fica na tela, sobre a arena escurecida, até o Enter (no vídeo ele escurece porque o vídeo acaba). O Enter só funciona depois que a dica aparece
  - a cena dura uns 46 s, como a prévia aprovada (este desenho falava em uns 30 s)

**O bombardeio, em detalhe** *(decisões do Opus)*:
- uns 80 infectados da fase 7, mais as cópias: 2 Abominações e 1 Rei dos Esporos, com os jatos e a névoa dele
  - se o jogo ficar pesado na foto, o número de infectados diminui
- as cópias são só o visual andando e caindo: sem luta, sem barra de vida e sem mexer na campanha
- **as explosões são grandes, de bombardeio** (pedido do Lucas, 17/12: "As explosões são grandes de bombardeamento, né? Aprimore o máximo no Godot elas"). O Opus já montou e testou no Godot; as peças prontas estão em `C:\Zombie\saidas\resgate\bombardeio\` (com LEIA-ME). **A prévia do bombardeio foi aprovada pelo Lucas em 17/12 ("Aprovado")**, com as explosões e os infectados voando como estão no vídeo `video\bombardeio_previa.mp4`:
  - a bola de fogo é uma **simulação de fogo e fumaça de verdade feita no Blender** (Mantaflow), virada numa folha de 64 quadros (8×8). Ela passa de branco-amarelo para laranja e é engolida pela fumaça escura, como bomba de verdade. Uma de fileira tem uns 13 m; a última, 35% maior
  - em volta dela: o clarão e a luz que acende a arena, a onda de calor que entorta a imagem, o anel de poeira rente ao chão, jatos de terra, pedras voando, faíscas, a coluna de fumaça que sobe e fica, a marca queimada com a cratera no chão e foguinhos no chão
  - o **estrondo e o tremor chegam depois do clarão**, como na vida real (distância da câmera ÷ 336 m/s, contada no tempo do jogo). Na câmera lenta da última bomba, o clarão vem mudo e o estrondo chega logo depois
  - a névoa da arena fica bem mais fraca durante o bombardeio (0,0028), porque a névoa de jogo, vista lá de cima, deixa tudo cinza. A fumaça e o fogo fazem a névoa deles mesmos (a névoa normal do Godot pintava um quadrado cinza em volta de cada nuvem)
  - a câmera começa bem alta (52 m) e desce devagar até uns 31 m durante as passadas, para os corpos voando aparecerem
  - na primeira bomba o jogo travaria uns 0,3 s montando o efeito; o plano 9 chama `BombFx.prepare()` antes da cena (com a tela preta) para isso não acontecer
  - **Vulkan × DirectX 12 (achado do Opus, 17/12):** no PC do Lucas (GTX 1060), com o Vulkan (o que o Godot usa por padrão no Windows), quando várias explosões aparecem juntas a tela se borra por meio segundo: faixas amarelas ou azuis no alto da tela e buracos pretos. O defeito não é de nenhuma peça do efeito: ele aparece mesmo sem a onda de calor, sem o clarão e sem a luz, e some com o DirectX 12 (a mesma cena com 12 explosões juntas: com Vulkan, defeito sempre, nos mesmos quadros; com DirectX 12, limpa). A prévia foi gravada com DirectX 12. **Decidido pelo Lucas (17/12, "pode colocar"):** o jogo inteiro passa para DirectX 12 já no começo do plano 8 (Tarefa 0b do `2026-12-17-tuneis-plano.md`), com uma linha no project.godot: `rendering/rendering_device/driver.windows="d3d12"`. As duas trocas automáticas (para Vulkan e para o modo Compatibilidade) ficam ligadas. O plano 9 já começa com DirectX 12 e só confere, ao jogar a cena, que o borrão não aparece *(atualizar o driver da NVIDIA não resolveria no lugar da troca, porque o do Lucas já é recente: 582.78, de junho de 2026)*. Com DirectX 12 **o visual não muda**: comparei o mesmo quadro antes das bombas nas duas gravações e o brilho médio difere menos de 1%. As poucas diferenças ficam só na borda de detalhes miúdos e não se veem a olho. A documentação do Godot reforça a escolha: desde o Godot 4.6 os projetos novos já começam com DirectX 12 no Windows, e os antigos ficam no Vulkan só por compatibilidade (a recomendação deles é trocar). **DirectX 11 não serve** (pergunta do Lucas, 17/12): no Godot 4 ele só existe no modo "Compatibilidade", que é um modo mais simples, e o jogo inteiro perderia a sombra suave dos cantos (SSAO) e parte do brilho e das luzes. **PC fraco** (pergunta do Lucas, 17/12): o DirectX 12 não deixa ninguém de fora. Pela documentação do Godot, o mínimo para Vulkan e para DirectX 12 é o mesmo (vídeo integrado da época do Intel HD 510, de 2015), e o Godot troca sozinho: se o PC não tem DirectX 12, usa o Vulkan; se também não tem Vulkan, abre no modo "Compatibilidade", mais simples. As duas trocas automáticas (`rendering/rendering_device/fallback_to_vulkan` e `fallback_to_opengl3`) já vêm ligadas e ficam assim. O teste `test_render_driver.gd` da Tarefa 0b do plano 8 confere isso
  - **Desempenho (pergunta do Lucas, 17/12: o mais fácil é desenhar menos coisas?):** sim, para o PC ficar leve, o que mais pesa é ter muita coisa na tela ao mesmo tempo. Mas o borrão do Vulkan não é falta de força: menos explosões juntas só diminuem a chance dele, e o DirectX 12 resolve de vez. A prévia não mostra se trava, porque a gravação faz um quadro de cada vez, sem pressa. **Medida no PC do Lucas (17/12)**, com a cena de teste do bombardeio rodando ao vivo, 1600×900, sem limite de quadros, duas vezes cada:

| | Arena calma | Pior momento (bombas) | Média |
|---|---|---|---|
| Vulkan | ~97 quadros/s | 42–49 | 65–67 |
| DirectX 12 | ~81–86 | 46–48 | 57–62 |

O DirectX 12 corrige o defeito, o visual fica igual e o pior momento empata. Na arena calma ele roda uns 13% mais devagar, mas os dois passam de 60 quadros/s ali, e numa tela de 60 Hz a diferença não se sente. Ele **não** deixa o jogo mais rápido. **O plano 9 mede de novo, no jogo de verdade.** Se cair muito, a ordem para aliviar é: (1) menos pedras e faíscas por bomba; (2) menos foguinhos no chão; (3) menos bombas por passada. O tamanho da explosão, a bola de fogo e os infectados voando ficam como estão, porque são o que ele aprovou *(decisão do Opus)*
  - **as fileiras caem em volta e a horda junta no meio:** na tomada do bombardeio os infectados andam para o meio da arena, onde cai a última bomba, e nenhuma fileira cai a menos de 11 m dali. Assim sobra um bando grande para a bomba final, em câmera lenta, com corpos voando *(decisão do Opus: na primeira prévia a horda inteira morria nas duas primeiras passadas e a última bomba caía no chão vazio)*
  - os corpos ficam no chão até o fim da cena (no jogo, o morto afunda aos 6 s; aqui não)
- **só alguns infectados voam** (pedido do Lucas, 17/12: "o toss dos zombies, se caso tiver na cinemática, mas só alguns apenas"):
  - só quem está a menos de 6 m da bomba, com 30% de chance e **no máximo 2 por bomba**; os outros morrem do jeito de sempre
  - o corpo vira boneco de pano (os ossos com física, `RagdollToss`): sai voando inteiro, girando, com os braços e as pernas soltos, e cai no chão uns metros longe
  - o joelho e o cotovelo dobram só para o lado certo (dobradiça); o resto dos ossos é preso por pino. Com a física padrão do jogo, as juntas de "cone" explodiam o corpo no ar (testado); dobradiça + pino não explodiu nenhuma vez em 40 testes. **O jogo não precisa trocar o motor de física**
  - quem voa morre inteiro (não vira metade rastejando) e não afunda nem some depois: fica onde caiu até o fim da cena
  - nenhum corpo passa do muro: a força do arremesso diminui quando o muro está perto (fora da arena o chão é só desenho, e o corpo cairia para sempre)
  - a última bomba joga até 3 corpos, de até 8 m dela
  - os ossos com física batem só no chão, nos muros e nos obstáculos (camada 1), não entre si nem no soldado

### Os jeitos que o Opus pesou (o Lucas deixa o "como" com ele)
- **A. Tudo na própria arena (escolhido):**
  - o resgate é mais uma etapa da campanha
  - a cena final é um "diretor" que segue uma tabela de tomadas (quanto tempo dura, de onde a câmera olha, o que acontece) na mesma arena, com a luz e os infectados de verdade
  - a abertura já faz assim: a câmera passa por cima da arena com as faixas de cinema
  - o visual fica igual ao do jogo, e dá para testar sem abrir o editor
- **B. Uma cena separada só para o final:** recusado. Teria que repetir a arena, o visual poderia ficar diferente, e montar animação quadro a quadro sem o editor é ruim.
- **C. Um vídeo gravado:** recusado. O visual não bateria com o jogo, e o arquivo ficaria pesado.

### Como fica por dentro *(decisões do Opus)*
1. **Campanha:** depois do último da fase 7 vem a etapa "resgate". A vitória de hoje (o "won") só chega no fim da cena final.
2. **Horda do resgate:** no máximo 450 no total, +2 por morte e o limite de vivos da fase 7 (90).
3. **Os 4 cantos do pouso:** ficam numa tabela, medidos com o modelo do helicóptero. O corpo e a hélice precisam caber sem bater no muro, nos postes, nas luzes do meio, nos obstáculos ou na boca dos túneis.
4. **O helicóptero:**
   - o UH-1Y que o Lucas baixou (medidas mais abaixo), com a hélice principal e a de trás girando
   - girando rápido, as pás viram um disco borrado e meio transparente, para não esconder os infectados embaixo, já que a câmera olha de cima *(decisão do Opus)*
   - o voo de chegada e o de saída são feitos pelo código, numa curva: não tem animação (o Lucas pediu procedural). Na decolagem ele sobe devagar uns 3 m, abaixa o nariz, ganha velocidade para a frente e sobe em curva, balançando de leve
   - poeira e empurrão no pouso
   - vira obstáculo quando pousa
   - **o piloto** (pedido do Lucas, 17/12: "pode ser só uma foto mesmo estática do player"): o mesmo modelo do soldado, parado numa pose de sentado no banco do piloto, com as mãos nos comandos. É só uma pose, sem animação, feita no Blender como as outras. Ele senta no banco da direita, do lado da porta, porque é ali que o piloto senta de verdade *(decisão do Opus)*. Fica no helicóptero o tempo todo: na chegada, no pouso, na decolagem e na prévia da cena final
5. **O atirador:** o soldado com a M4. Na chegada e na decolagem fica preso à porta; pousado, fica de pé no chão ao lado dela. Ele mira só no que a câmera mostra. Atira enquanto o helicóptero está no chão (de pé ao lado ou já sentado na porta); quando o helicóptero sobe, para e só segura a M4.
   - **subir:** a animação "Climbing" que o Lucas baixou é uma subida de escada e não serviu: a porta é larga e o piso fica na altura do quadril. O Opus montou a subida osso por osso no Blender, nas medidas do helicóptero, e o jogo toca como animação (.res), igual às do Rei. Pé esquerdo no esqui, mão direita no batente da frente, mão esquerda no piso; o joelho direito sobe pela frente, um pouco aberto (reto para a frente ele bateria na borda do piso), com o pé logo embaixo dele; o pé passa por cima da borda e pisa lá dentro; o corpo sobe por cima desse pé, e só então a perna esquerda sai do esqui e entra. Ajuste do Lucas (17/12): o joelho tem que se mexer como o de uma pessoa normal
   - **sentar:** também montado no Blender, emendado depois da subida. Lá dentro a altura livre é de 1,49 m (o teto fica a 2,39 m do chão), e o soldado de 1,8 m não cabe em pé. Ele anda curvado, com os joelhos meio dobrados e a mão direita apoiada no teto, em passos curtos; vira de costas para o banco, apoia a mão esquerda no assento e senta. Ajuste do Lucas (17/12): nada de ir agachado, tem que parecer alguém entrando num helicóptero militar de verdade
   - **descer (o atirador):** ele cai de pé para a frente, da porta (pedido do Lucas, 17/12), e depois guarda a M4 nas costas e volta para a porta; feitas no Blender em `saidas\resgate\descida\`
   - o atirador sobe do mesmo jeito do soldado
   - **antes do plano 9, o Opus mostra a prévia da subida e do sentar** para o Lucas aprovar, como foi com o Rei
6. **HUD:** a fita do resgate, a seta e as frases de morte.
7. **A cena final:** o diretor das tomadas, as cópias dos bosses, os caças, as bombas, a câmera lenta e o clarão.
8. **Recomeço no meio:** começar outra fase apaga na hora o helicóptero, o atirador, a fumaça, a seta, os caças, as bombas e as cópias, e devolve a velocidade normal do jogo (por causa da câmera lenta) e a corrida normal do soldado.
9. **Para testar:** o `Jogar fase.bat` aceita **"7r"**, que começa direto no resgate (fase 7 terminada), com o bullpup grande e a pistola nível 2. Partida de teste não mexe no recorde.

### O que o Lucas mandou (17/12)
Os originais ficam em `C:\Zombie\downloads\resgate-helicoptero\`. O que o Opus já preparou fica em `C:\Zombie\saidas\resgate\`.

| O quê | O arquivo | Como ficou |
|---|---|---|
| **helicóptero** | UH-1Y Venom (Sketchfab, 42manako) | camuflado azul-noturno, os mesmos 4 tons da caminhonete, com as hélices pretas (pedido do Lucas, 18/12), com as hélices separadas do corpo: `saidas\resgate\helicoptero\uh1y_camo_azul.glb` (feito por `_como_foi_feito\camuflar_azul.py` e `separar_helices.py`). **As placas (letras, números, estrela, material `Material__3`) vinham no mesmo plano do casco e piscavam na tela; o `separar_helices.py` agora as afasta 5 mm para fora, e sobe um pouco mais as que ficam sobre casco curvo (conferido em 12 quadros seguidos: não pisca mais).** Os nós são `Corpo`, `HeliceGrande` (gira no eixo Y) e `HelicePequena` (gira no eixo X). Em metros, com o chão no zero e a origem embaixo do mastro da hélice |
| **som do helicóptero** | lorenzosu, "helicopterraw 30sec" | pronto em `saidas\sons\helicoptero\`: `helicoptero_loop.ogg` (12 s, repete sem emenda; só as batidas das pás, sem o fundo, e mais alto, a pedido do Lucas em 17/12) |
| **animação de subir** | `Climbing.fbx` do Mixamo, no esqueleto do soldado (confere com o `idle.fbx`) | não serviu (é subida de escada). A subida e o sentar foram montados no Blender e aprovados pelo Lucas em 17/12: `saidas\resgate\subida\` (`soldado.json`, `atirador.json`, vídeos em `fotos\`) |
| **caça** | F-35A Lightning II (Sketchfab, shangus930) | diminuído e camuflado igual ao helicóptero (pedido do Lucas, 17/12): `saidas\resgate\caca\f35_camo_azul.glb`, no camuflado azul-noturno da caminhonete (28 mil triângulos, 5 MB, 15,7 m de comprimento, nariz para -Z) |
| **som do caça** | tetenoise, "flying military jets" (55 s) | cortado em `saidas\sons\cacas\`: `jato_1`, `jato_2` e `jato_longe` (o LEIA-ME diz quantos segundos antes da passada cada um começa) |
| **som das bombas** | samsterbirdies, "astronomical explosion" (12 s) | pronto em `saidas\sons\bombas\`: `bomba_1` e `bomba_2` (3 s, uma mais grave) para as fileiras e `bomba_final` (quase o som inteiro, mais grave) para a última bomba, a da câmera lenta |

**Medidas do helicóptero** (o tamanho de verdade do UH-1Y):
- hélice grande: 14,9 m de uma ponta à outra, a 4,4 m do chão (passa por cima do muro, que tem 1,4 m)
- do nariz à cauda: 15 m; largura: 4,5 m; altura: 4,4 m
- piso da cabine a 0,9 m do chão; teto de dentro a 2,5 m
- portas abertas dos dois lados
- *(decisão do Opus)* fica no tamanho de verdade, mesmo sendo maior que os 11 m pedidos antes: menor, a porta ficaria baixa demais para o soldado. Para caber, o centro dele fica perto de 20 m do meio da arena em cada eixo, com a porta virada para o meio; os pontos exatos são medidos no plano 9

### Paradas para o Lucas
- **Antes do plano 9:** os arquivos chegaram em 17/12, e o Opus já conferiu tudo e mediu o helicóptero. As bombas já estão tratadas. A prévia da subida e do sentar foi aprovada em 17/12. Adiantado em 17/12 (Lucas: "pode adiantar"): o som da hélice repetindo sem emenda, os cortes do caça, o caça leve, as animações da subida para o Godot (`.res`, conferidas no `soldado.glb` do jogo), o piloto (`saidas\resgate\piloto\`), a descida e a volta do atirador (`saidas\resgate\descida\`). O Lucas aprovou o piloto, os sons, o caça, a descida e a volta em 17/12; depois pediu a hélice só com as batidas das pás e mais alta, o caça com o camuflado do helicóptero (`f35_preto.glb`; em 18/12 os dois passaram para o camuflado azul-noturno da caminhonete) e a descida e a volta mais rápidas (2,6 s).
- **A prévia da cena final** (pedido do Lucas, 17/12): um vídeo da cena inteira, com o piloto, para ele aprovar as tomadas e o ritmo antes de virar jogo. **Espera as etapas** (resposta dele: "Espera as etapas serem feitas"): é feita depois que os planos 5 a 8 estiverem no jogo, dentro do Godot, com a arena, a luz, os infectados, os bosses e os túneis de verdade. Só então o Opus escreve o plano 9. **Feita em 18/12 e aprovada pelo Lucas** ("ficou bom", "de resto tudo ótimo"; pediu para arrumar as placas que piscavam e os últimos tiros do atirador, que não acertavam ninguém na tela: os dois corrigidos). O vídeo e o script que monta a cena ficam em `saidas\resgate\cena_final\` (LEIA-ME); o plano 9 usa as tomadas, os tempos e as câmeras de lá.
- **No meio do plano:** fotos tiradas no jogo:
  - o helicóptero chegando
  - o pouso, com a fumaça e a seta
  - o atirador de perto, descendo e de pé ao lado da porta
  - a subida e o sentar
  - cada tomada da cena final
  - o clarão

### Ordem
O plano 9 é o último. Vem depois dos túneis (plano 8), num ramo que sai do ramo dos túneis: a horda do resgate já sai dos túneis, e o bombardeio mostra a arena pronta.

### Não é deste plano
- helipad (o Lucas tirou: o pouso é num canto sorteado)
- texto na cena final além de "VOCÊ FOI RESGATADO" e "VOCÊ SOBREVIVEU" (e da dica do Enter depois)
- rádio durante a partida (o Lucas não quer)
- menu principal (o Lucas quer, mas "lá pra frente", depois da campanha)
- o som novo da granada (vai no plano 3)

### O que fica para quem constrói
- nomes de arquivos, funções e constantes
- os tempos exatos de cada tomada e o caminho da câmera
- a curva de voo do helicóptero e dos caças
- os pontos exatos dos 4 cantos (medidos com o modelo)

Os números de dano, tempo e quantidade são o primeiro chute do Opus e se ajustam depois de o Lucas jogar.

## Zumbi realista (plano 5)
**Desenho aprovado pelo Lucas em 17/12** (com o feixe dos olhos pedido por ele).

**Por quê:** o Lucas achou o zumbi de hoje "semi-infantil" (16/12) e quer cara de zumbi de verdade. Dá certo se a horda tiver 4 zumbis realistas e diferentes entre si, com as mesmas animações e o mesmo comportamento de hoje, sem o jogo ficar mais lento.

### O que muda para quem joga
- **A horda tem 4 zumbis (escolha do Lucas, 17/12):** magro, homem, mulher e roupa de proteção (hazmat). Ficaram de fora o "simples" e o cachorro (o Mixamo só põe esqueleto em gente).
- **Corredor = o magro (decisão do Lucas, 17/12):** todo corredor é o magro, e quem anda sorteia por igual entre homem, mulher e roupa de proteção. O magro tem **olhos vermelhos brilhando**. O Lucas trocou o azul pelo vermelho, e é o mesmo vermelho dos olhos de quem anda hoje. Os outros 3 não brilham.
- **Tudo o mais fica igual:** sair do chão, andar, correr, soco, levar tiro, morrer, a granada com a metade rastejando (vale para os 4), sangue, sons, velocidade, vida e dano. A chance de nascer corredor continua vindo de `Phases.TABLE`.
- **O zumbi do CGTrader sai do jogo:** o modelo, as 3 peles e as 3 roupas. As 7 animações do Mixamo ficam.

### Não é deste plano
- Os bosses (planos 6 e 7, com modelos próprios) e o cachorro.
- Mudar velocidade, vida, dano, sorteio de corredor ou sons.
- **Conta como falha, mesmo se "funcionar":**
  - zumbi flutuando ou afundando
  - pé escorregando
  - animação torta
  - zumbi andando de costas
  - cabelo aparecendo como placa lisa
  - jogo abaixo de 90% da velocidade de hoje no teste de estresse
  - olhos do magro sem o vermelho (olhos ou feixe) aparecer nas fotos com a câmera do jogo

### Os jeitos que o Opus pesou
- **A. Um jeito só para os 4 (escolhido pelo Lucas, 17/12):** as 7 animações de hoje são encaixadas nos 4 corpos pelo próprio Godot ("retarget"), com um mapa de ossos só. Uma biblioteca de animações serve a todos, e o Lucas não baixa animação nenhuma.
- **B. Animações próprias por zumbi:** o Lucas baixaria as 7 animações no Mixamo para cada um, dando 28 arquivos. Não tem risco de animação torta, mas dá mais trabalho e deixa o jogo mais pesado. **Fica só de reserva:** se um zumbi ficar torto mesmo com o A, só ele passa para o B.
- **C. Juntar tudo no Blender num arquivo só:** descartado. Muda o jeito de trabalhar e não daria para trocar um zumbi depois.

### Como fica por dentro (decidido pelo Opus; o Lucas deixou o "como" com ele)
1. **Arquivos do Lucas (pré-requisito):**
   - Ele sobe `C:\Zombie\saidas\zumbi\para-mixamo\zumbi_{magro,homem,mulher,hazmat}.fbx` no Mixamo.
   - Baixa cada um em FBX Binary, T-pose, With Skin, sem animação, em `C:\Zombie\saidas\zumbi\para-mixamo\zumbi mixamo\`, com os mesmos nomes. **Feito em 17/12** e conferido pelo Opus (65 ossos `mixamorig`, materiais iguais aos da tabela).
   - Se faltar algum, o Sonnet para e pede.
2. **Pastas no jogo:**
   - `assets/models/zombies/<nome>/<nome>.fbx`, com as texturas de `C:\Zombie\saidas\zumbi\texturas-prontas\<nome>\`. O Opus já deixou essas texturas em 1024×1024, com nomes `<parte>_cor.png`, `<parte>_normal.png`, `<parte>_aspereza.png` e `pele_brilho.png` (só no magro).
   - As 7 animações vão de `assets/models/zombie2/anims/` para `assets/models/zombies/anims/`.
   - `assets/models/zombie2/` some.
3. **Partes de cada zumbi** (nome do material dentro do FBX → parte):

   | Zumbi | Material → parte |
   |---|---|
   | magro | `object_0` → pele (cor, normal, aspereza, brilho) · `object_1` → cabelo (fios pretos com transparência; aspereza fixa 0,6) |
   | homem e mulher | `Body` → pele · `Top` → camisa · `Bottom` → calca · `Hair` → cabelo |
   | hazmat | `HazMatSuit` → roupa (tem partes transparentes) · `ZombieHead` → cabeca |

   - Os nomes da tabela são os do arquivo que foi para o Mixamo, conferidos pelo Opus no Blender. Se o Mixamo devolver outros nomes, a primeira tarefa lê os nomes reais e muda só a tabela.
4. **Material:**
   - Um `StandardMaterial3D` por parte, criado uma vez e dividido por todos os zumbis (como hoje).
   - **Transparência com corte** (alpha scissor), sem mistura, porque com 85 zumbis a ordem de desenho daria erro:
     - cabelo do magro: corte 0,17
     - roupa de proteção: 0,18
     - cabelo do homem e da mulher: 0,5
   - Essas partes também são desenhadas dos dois lados.
   - Metálico 0 em tudo.
   - A camada de render 2 continua (a lanterna só ilumina essa camada).
5. **Altura:** os 4 com 1,85 m, para a área de acerto continuar igual.
6. **Animações (o jeito A):**
   - **Mapa de ossos:** os 4 modelos e os 7 arquivos de animação são importados com o mesmo mapa de ossos (`BoneMap` com `SkeletonProfileHumanoid`). Os ossos ganham os nomes do perfil (`Hips`, `LeftUpperLeg`...), o esqueleto vira `GeneralSkeleton`, e o "rest fixer" fica ligado para corrigir eixos e normalizar a altura do quadril. O `fix_silhouette` também fica ligado, com limite de 5°: o esqueleto do magro veio do Mixamo com os braços em A (44° abaixo do T), e o das animações está em T.
   - **Código do zumbi:** troca os nomes `mixamorig_*` pelos do perfil. Isso vale para o quadril travado no rastejar e para as coxas que somem na metade da granada.
   - **O soldado não muda.**
7. **Visual sorteado:**
   - Não mexe no sorteio de corredor, velocidade e vida (`Zombie.setup_phase`).
   - Corredor recebe o magro, e quem anda sorteia entre homem, mulher e roupa de proteção, com o sorteador próprio de hoje (`_pick_look`).
   - O sorteio de roupa sai.
8. **Olhos do magro:**
   - A textura `pele_brilho.png` entra como brilho do material.
   - A força começa em 4 (constante). O efeito de brilho do jogo começa em 1,2 (`arena_lighting.gd`).
   - **Feixe dos olhos (pedido do Lucas, 17/12):** o magro solta, de cada olho, um feixe vermelho pequeno, como uma lanterna bem pequena, com o leque um pouco aberto. Assim quem joga vê um pouco do brilho mesmo de cima, quando a testa esconde os olhos. A câmera olha de cima, a uns 61°.
     - **Desenho do feixe:**
       - um cone fino por olho, com **2 cm** de comprimento e uns 30° de abertura total. O Lucas viu a prévia de 45 cm ("parece um facho de luz") e pediu "fraco, com 8 cm só"; depois pediu "deixe o feixe em 2cm apenas" (17/12)
       - apontado para a frente do rosto e um pouco para baixo
       - preso ao osso da cabeça, então segue a cabeça nas animações
     - **Como é feito:** é uma malha, não uma luz de verdade. Ela não ilumina nada nem faz sombra, é desenhada somando cor (aditiva) e não escreve profundidade. A cor é o vermelho dos olhos, forte no olho e sumindo até a ponta e nas bordas. Malha e material são criados uma vez e divididos por todos os magros, então quase não pesa.
     - **Onde ficam os olhos** (medidos pelo Opus no modelo enviado ao Mixamo, de pés no chão, olhando para a frente, com 1,665 m): a 94,0% da altura, a ±2,04% da altura para os lados e 4,8% da altura à frente do centro do corpo. Com 1,85 m, isso dá uns 1,74 m de altura, ±3,8 cm para os lados e 8,9 cm à frente. O construtor converte esses pontos para o espaço do osso da cabeça (pose de descanso) e confere na foto de perto.
     - **Quando aparece:** liga quando o magro termina de sair do chão, para não sair luz vermelha do piso. Fica ligado correndo e rastejando, e apaga quando ele morre.
   - **A meta é o vermelho aparecer com a câmera do jogo.** Confere-se na fase 2 (pôr do sol), porque a fase 1 não tem corredores, e na fase 4 (noite). A força dos olhos e do feixe é ajustada nessas fotos.
   - Sem luz de verdade por zumbi. Os pontinhos da reserva antiga saíram: o feixe ficou no lugar deles.
9. **Frente:**
   - Cada modelo tem que olhar para onde anda, como hoje (o modelo é girado 180° em `zombie.gd`).
   - O teste confere com a mão esquerda do lado esquerdo do corpo. Se o Mixamo devolver algum virado, corrige-se no código desse modelo.
10. **Peso:**
    - O teste de estresse (`tools/stress_test.gd`, 85 vivos) roda antes e depois, e tem que dar pelo menos 90% da média de quadros por segundo de hoje.
    - Se não der, o Opus entrega versões mais leves do homem e da mulher (de 24 mil para uns 15 mil triângulos), e o Lucas sobe de novo no Mixamo.
    - A redução automática de detalhe com a distância (LOD) do Godot fica ligada, como já vem.
11. **Créditos:**
    - `assets/CREDITS.txt` ganha os 4, com autor, link, CC BY 4.0 e o que foi mudado: sem o esqueleto original, esqueleto do Mixamo, texturas reduzidas e olhos do magro pintados. Autores e links estão no LEIA-ME de `para-mixamo`.
    - A linha do CGTrader sai.
    - Um teste confere que todo arquivo em `assets/models/zombies` aparece nos créditos.
12. **Ferramentas e testes antigos do zumbi:**
    - `test_zombie_look`, `test_zombie_new`, `test_zombie_crawler`, `test_zombie_phase` e `zombie_shots` passam a falar de modelo em vez de pele e roupa.
    - `zombie_inspect` e `model_inspect` só serviam ao zumbi do CGTrader: são apagados ou atualizados.

### Paradas para o Lucas
- **Antes de começar:** o plano 4 (posto e o dia passando) aprovado, porque o plano 5 sai do ramo `posto-dia` e as fotos precisam do dia passando; e os 4 arquivos do Mixamo na pasta.
- **Fotos para aprovar:** cada zumbi parado, andando e caído rastejando, de perto e com a câmera do jogo, na fase 2 (pôr do sol) e na fase 4 (noite), incluindo os olhos do magro.

### O que fica para quem constrói
Nomes de funções e constantes, o formato da tabela de modelos no `ZombieLook`, como gravar o mapa de ossos nos `.import` sem abrir o editor, e o valor final da força dos olhos.

## Ordem dos planos
**Cada plano é uma parte.** O ciclo de cada parte é: o Sonnet termina → **o Opus revisa o ramo, procurando bugs** → o Lucas joga e aprova → começa a próxima parte. Todo plano termina com um passo em que o Sonnet lembra o Lucas de chamar o Opus para a revisão (pedido do Lucas, 17/12).

1. **Fases** (aprovado em 16/12, sem download): `2026-12-16-fases-plano.md`
2. **Armas na mão** (pegada, tiro, recarga real): `2026-12-17-armas-na-mao-plano.md` (aprovado em 17/12; modelos e sons prontos)
3. **Loja e dinheiro:** `2026-12-17-loja-dinheiro-plano.md` (aprovado em 17/12; sem download; a seção "Loja na tela" acima é o desenho dele)
4. **Posto avançado + o dia passando:** `2026-12-17-posto-dia-plano.md` (escrito e aprovado em 17/12; modelos do Sketchfab já baixados). O helipad saiu daqui e depois saiu de vez: o helicóptero pousa num canto sorteado
5. **Zumbi realista:** `2026-12-17-zumbi-realista-plano.md` (escrito e aprovado em 17/12; desenho aprovado na seção "Zumbi realista (plano 5)"); modelos e texturas prontos, falta o Lucas passar os 4 no Mixamo
6. **O Abominação (boss da fase 3, antes "Grandão"):** `2026-12-17-abominacao-plano.md` (escrito em 17/12; desenho fechado na seção "O Abominação, o boss da fase 3 (plano 6)"). Plano aprovado pelo Lucas em 17/12. Modelo, as 8 animações do Mixamo e os 15 sons prontos (sons aprovados no ouvido em 17/12)
7. **O Rei dos Esporos (boss da fase 6):** `2026-12-17-rei-dos-esporos-plano.md` (plano escrito e **aprovado pelo Lucas em 17/12**, já com as 3 fotos de referência e o olho verde; desenho aprovado em 17/12; desenho na seção "O Rei dos Esporos, o boss da fase 6 (plano 7)"). Modelo pronto e passado no Mixamo; 6 animações do Mixamo e 3 feitas pelo Opus (andar no lugar, dor e morte, em 17/12); 16 sons tratados pelo Opus e aprovados no ouvido em 17/12
8. **Os túneis nos muros:** desenho, modelo e gemido aprovados pelo Lucas em 17/12 (seção "Túneis nos muros (plano 8)"). **Plano escrito e aprovado pelo Lucas em 17/12:** `planos/2026-12-17-tuneis-plano.md`. Vem antes do resgate, porque a horda do resgate já sai dos túneis
9. **Resgate de helicóptero + cena final:** vem por último, porque o bombardeio mostra os bosses e a arena pronta. Desenho conversado em 17/12 (seção "Resgate de helicóptero e a cena final"); os arquivos chegaram em 17/12 e o helicóptero já foi medido. Prévia da cena final aprovada pelo Lucas em 18/12. **Plano escrito e revisado em 18/12:** `planos/2026-12-18-resgate-plano.md`.

Depois da campanha, lá pra frente: o menu principal.

O plano 5 vem depois do 4: as fotos de pôr do sol dos zumbis novos dependem do dia passando (decisão do Opus, 17/12).

## Fora do plano 1
- Nada de arte, som, luz, boss ou helicóptero novos.
- Nenhuma mudança em armas, dano, granada ou drops.
- Nada de rádio durante a partida (o Lucas não quer).

## Fica com quem implementa
- Os valores de força de cada fase (tabela no plano) são um primeiro chute. O ajuste fino é jogando com o Lucas.
- O jeito de desenhar a fita nova e a tela de vitória segue o estilo do HUD Quarentena.
