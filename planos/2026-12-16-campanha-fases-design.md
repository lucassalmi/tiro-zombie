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
- **Final:** quando cai o último dos 250 da fase 7, aparece "RESGATE EM 60s" e **a horda volta sem limite** (o +2 infinito de antes). Um helicóptero **militar** chega com um **atirador**: um soldado com a mesma skin do jogador, armado com uma **M4**, que **não morre**. Ele começa a atirar quando o helicóptero se aproxima da arena e continua atirando depois do pouso no **helipad no canto inferior esquerdo do mapa** (visto pela câmera). **Não tem texto final:** o fim é uma cinemática (veja "Resgate de helicóptero").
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
| 6 | 200 | o último morre + **boss forte** (Hospedeiro) |
| 7 | 250 | o último morre; depois vem o **resgate** (helicóptero) |

- **O boss forte fica na fase 6** (decisão do Lucas, 17/12), a penúltima. A fase 7 é só horda normal: quando cai o último dos 250, começa o "RESGATE EM 60s" com infectados sem limite.

Total: 960 infectados, mais a horda sem limite do resgate.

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
- **Grandão (fase 3):** modelo próprio (decisão do Lucas, 17/12): o "Bloodthirsty Zombie Monster" do Sketchfab, um brutamontes curvado, com espinhos nos ombros e nos braços (ItsKrish7, CC BY 4.0). Bem maior e mais lento que os comuns. Aguenta muito tiro (a granada é a melhor arma contra ele) e dá um soco que empurra o soldado. Tem uma barra de vida perto da fita.
- **Hospedeiro (fase 6, o boss final):** modelo próprio (decisão do Lucas, 17/12): a criatura "Necromorph Horror Creature" do Sketchfab (adhamasalah, CC BY 4.0; o Lucas cuida da parte de ser inspirada em Dead Space), **mudada pelo Opus**: os tentáculos das costas viraram brotos curtos nos ombros e a pele ficou verde de fungo. É o **rei dos esporos**: uma **névoa verde sai dele o tempo todo** e fica em volta dele (pedido do Lucas). Além disso, solta nuvens de esporos e dessas nuvens nascem infectados em volta dele. É a regra dos esporos virando boss. Com metade da vida, fica furioso e mais rápido. Os infectados das nuvens são extras: não entram no total da fase.
- **Animações:** do Mixamo (o Lucas baixa).
- **Granada nos bosses:** a morte por granada com a metade do corpo rastejando **não vale para os bosses** (decisão do Lucas, 17/12). A granada só tira vida deles.
- **Modelos já preparados (17/12):** `C:\Zombie\saidas\zumbi\para-mixamo\boss_grandao.fbx` (30 mil triângulos; veio curvado, no meio de um passo e com os braços para baixo, então o Mixamo pode errar o esqueleto: se errar, o Opus arruma a pose no Blender) e `boss_hospedeiro.fbx` (24 mil triângulos, de braços abertos). Os originais pesavam 454 mil e 609 mil triângulos.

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
- **Helipad fica para mais à frente (17/12):** quando chegar a hora do helipad, o Lucas quer procurar um **posto pequeno já com o helipad dentro**, no estilo do jogo, para o Godot 4.7. O lugar planejado continua o canto inferior esquerdo (perto de x = −22, z = +22), respeitando as folgas da `ArenaLayout`: a luz do meio em (−14, 0, 14) e as manchas de grama.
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
  | fase 6 (Hospedeiro) | Bullpup grande | `Bullpup_1` (o maior, com empunhadura, o de baixo na imagem) | 35 | 12 | 60 | 420 | fase 6: 5 tiros (0,42 s) | $4.500 |
  | fase 7 (resgate) | Pistola reforçada nível 2 | (a mesma) | 42 | até 6,7 | 12 | 280 | fase 7: 4 tiros em vez de 5 | $1.500 |

  - Cada loja tem uma coisa nova. A pistola nível 2 fica para a última fase, para a horda sem fim do resgate.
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
  - fase 1 = $1.000, fase 2 = $2.000, fase 3 (Grandão) = $3.000, fase 4 = $2.000, fase 5 = $2.500, fase 6 (Hospedeiro) = $4.000; total de $14.500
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

## Resgate de helicóptero e cinemática final (último plano)
- **Sequência do jogo:**
  1. Cai o último dos 250 da fase 7.
  2. "RESGATE EM 60s" aparece na faixa e a horda volta **sem limite** (+2 infinito, com a força da fase 7).
  3. O helicóptero militar aparece longe. Ao se aproximar da arena, o atirador começa a atirar.
  4. Aos 0 s, o helicóptero pousa no helipad com fumaça colorida. O atirador continua atirando.
  5. Chegar ao helipad começa a cinemática.
- **Cinemática** (ideia do Lucas):
  1. A câmera mostra o helicóptero e o atirador atirando na horda.
  2. O soldado entra no helicóptero "como uma pessoa faz", com uma animação de subir do Mixamo.
  3. O helicóptero sobe com o atirador ainda atirando.
  4. Quando o helicóptero começa a voar reto, o atirador para.
  5. Corta para a arena vista de cima, cheia de infectados e de bosses, sendo **bombardeada**, com várias explosões matando todos.
  6. Aparece "VOCÊ SOBREVIVEU".
- **Atirador:** o mesmo modelo do soldado do jogador, com uma M4. Não morre e mira nos infectados mais perto do jogador.
- **A cinemática toca inteira e não pode ser pulada** (decisão do Lucas, 17/12).
- **Os bosses do bombardeio são cópias** do Grandão e do Hospedeiro, porque os de verdade já morreram nas fases 3 e 6 (aprovado pelo Lucas).
- **Sugestão do Opus, ainda sem resposta:** a última explosão em câmera lenta, com um clarão branco antes do "VOCÊ SOBREVIVEU".
- **Precisa baixar:** helicóptero militar, som do helicóptero, animação de subir (Mixamo) e som de bombardeio.

## Zumbi realista (plano 5, independente)
- **Exigências para o modelo:** esqueleto do Mixamo, ou um modelo que dê para subir no Mixamo e animar lá. A licença precisa permitir uso em jogo publicado (**Editorial não serve**). As animações atuais (`downloads/mixamo-zumbi`) podem continuar.
- **Corredor = o magro (decisão do Lucas, 17/12):** todo magro corre e os outros 3 andam. O magro ganha **olhos vermelhos brilhando** (o Lucas trocou o azul pelo vermelho; é o mesmo vermelho dos olhos de quem anda hoje). O Opus achou os olhos na textura dele e pintou as texturas prontas. Os outros 3 não brilham. Texturas em `C:\Zombie\saidas\zumbi\olhos-magro\` (com LEIA-ME). **Cuidado:** os olhos dele são fundos e, vistos de cima, a testa cobre. O jogo já tem o efeito de brilho (glow, limite 1,2 em `arena_lighting.gd`), então o plano sobe a força do brilho dos olhos até passar desse limite e fazer um halo vermelho, conferindo nas fotos do jogo de dia e de noite. O que mais identifica o corredor continua sendo o corpo magro.
- Vem antes dos bosses na ordem, mas **não depende mais deles**: desde 17/12 os dois bosses têm modelos próprios.
- **Modelos (17/12):** o Lucas baixou e o Opus preparou para o Mixamo, em `C:\Zombie\saidas\zumbi\para-mixamo\` (com LEIA-ME e créditos): magro, homem, mulher, roupa de proteção (hazmat) e simples. Ficou de fora o cachorro zumbi (o Mixamo só põe esqueleto em gente). **A horda tem 4 (escolha do Lucas, 17/12): magro, homem, mulher e roupa de proteção.** O simples ficou de fora.

## Ordem dos planos
**Cada plano é uma parte.** O ciclo de cada parte é: o Sonnet termina → **o Opus revisa o ramo, procurando bugs** → o Lucas joga e aprova → começa a próxima parte. Todo plano termina com um passo em que o Sonnet lembra o Lucas de chamar o Opus para a revisão (pedido do Lucas, 17/12).

1. **Fases** (aprovado em 16/12, sem download): `2026-12-16-fases-plano.md`
2. **Armas na mão** (pegada, tiro, recarga real): `2026-12-17-armas-na-mao-plano.md` (aprovado em 17/12; modelos e sons prontos)
3. **Loja e dinheiro:** `2026-12-17-loja-dinheiro-plano.md` (aprovado em 17/12; sem download; a seção "Loja na tela" acima é o desenho dele)
4. **Posto avançado + o dia passando:** `2026-12-17-posto-dia-plano.md` (escrito e aprovado em 17/12; modelos do Sketchfab já baixados). O helipad saiu daqui: vai junto com o helicóptero, num posto pequeno com helipad que o Lucas vai procurar
5. **Zumbi realista:** precisa do modelo novo
6. **Boss fraco (Grandão):** modelo pronto ("Bloodthirsty"); precisa passar no Mixamo
7. **Boss forte (Hospedeiro, rei dos esporos):** modelo pronto (criatura mudada, verde); precisa passar no Mixamo
8. **Resgate de helicóptero + cinemática final:** vem por último, porque o bombardeio mostra os bosses

Os planos 4 e 5 podem trocar de ordem conforme os downloads forem chegando.

## Fora do plano 1
- Nada de arte, som, luz, boss ou helicóptero novos.
- Nenhuma mudança em armas, dano, granada ou drops.
- Nada de rádio durante a partida (o Lucas não quer).

## Fica com quem implementa
- Os valores de força de cada fase (tabela no plano) são um primeiro chute. O ajuste fino é jogando com o Lucas.
- O jeito de desenhar a fita nova e a tela de vitória segue o estilo do HUD Quarentena.
