# HUD "Quarentena" — design (15/12/2026, revisado)

Design feito com o Lucas na conversa: mistura das ideias A (fita de quarentena) + C (tudo na mira), revisada para não poluir a tela e para combinar com a história do fungo. Quem implementa é o Sonnet, a partir do plano que sai deste documento.

## Intenção

O HUD de hoje (`scripts/hud.gd`) funciona, mas tem cara de provisório: letra padrão do Godot, barras lisas, informação espalhada em 4 cantos, lista de teclas ocupando a tela e a frase "CADA ZUMBI MORTO = NASCEM +2" fixa para sempre.

O Lucas pediu um HUD **chamativo, não poluído, interessante, estiloso e que combine com o cenário e o jogo**.

- **O cenário:** arena noturna de "rua tomada", com barricadas amarelo-e-preto e faixa amarela no muro.
- **A história** (aprovada em 15/12, ver `2026-12-15-abertura-fungo-design.md`): um fungo tomou a cidade, o **posto de quarentena** do soldado caiu e o resgate está vindo. Os esporos de cada infectado morto atraem mais infectados, e é isso que explica o +2.

Por isso:

- **Estilo da ideia A ("fita de quarentena"):** a fita é o próprio posto do soldado. Tem o amarelo de barricada, letra de estêncil e vida em gomos inclinados.
- **Organização da ideia C ("tudo na mira"):** munição em anel na mira, fôlego em arco embaixo do soldado e centro da tela limpo.
- **O número principal é "INFECTADOS"** (escolha do Lucas), a palavra da história.
- **Regra de ouro:** só fica na tela o que muda alguma coisa para o jogador. O resto aparece na hora certa e some.

## Objetivos

### 1. Fita no topo
- Um **pedaço** de fita amarela (`#E8B923`) **só no centro** (cerca de 42% da largura da tela), com as **pontas rasgadas** (polígono serrilhado) e levemente torta (cerca de -1,5°). Não vai de ponta a ponta: o topo da arena fica livre.
- Dentro dela:
  - **INFECTADOS:** número grande em estêncil, vermelho escuro (`#9C1C14`). É `main.alive_count() + main.pending`.
  - **MORTES:** número menor, ao lado.
  - Os rótulos "INFECTADOS" e "MORTES" ficam pequenos, em letra simples, cor `#1D1604`.

### 2. +N com esporos
- A cada morte, o número de INFECTADOS dá um pulo (escala ~1,25 voltando a 1 em ~0,2 s).
- Um **"+2"** vermelho (`#E0433A`) nasce logo abaixo da fita, sobe e some em ~0,8 s, junto com **4 a 6 pontinhos de esporo** (verde-amarelado `#B9C76A`) que se espalham e somem.
- **Mortes seguidas somam:** se outra morte acontece enquanto o +N ainda está na tela (sugestão: janela de ~0,6 s), o número soma (+4, +6...) em vez de criar outro. Uma granada que mata 3 mostra um único "+6".

### 3. Infectados demais pulsa
A partir de um limite (sugestão: 30), o número de INFECTADOS pulsa devagar. Ele pulsa mais rápido e mais vermelho conforme cresce (sugestão: ritmo máximo perto de 90).

### 4. Faixa de mensagens embaixo da fita
- Uma faixa no centro, logo abaixo da fita, onde aparece **uma mensagem por vez**.
- **Agora:** as mensagens de item ("+30 MUNIÇÃO M4", "+1 GRANADA", em estêncil amarelo) e os avisos de recorde (item 9) saem do meio da tela e vão para cá.
- **Depois:** é o lugar reservado para o rádio e para a contagem do resgate, ideias guardadas para o futuro. Não desenhar nada delas agora, mas deixar o código pronto para receber "uma mensagem com tempo de duração".
- Quando não há mensagem, a faixa fica vazia e invisível.

### 5. Anel de munição na mira
- O anel em volta da mira mostra `balas no pente / tamanho do pente`, cor creme (`#EFE9DC`), com o número de balas ao lado, em estêncil.
- Os 4 tracinhos da mira continuam dentro do anel e abrem com a dispersão, como hoje.
- **Acabando** (≤ 5 balas): anel e número ficam vermelhos, sem tremer.
- **Sem munição:** anel vazio, número **tremendo** e "SEM MUNIÇÃO" em vermelho embaixo.
- **Recarregando:** o anel enche em amarelo conforme `player.reload_progress()`, com "RECARREGANDO" embaixo.
- **Correndo ou deslizando:** mira e anel apagados, como hoje.
- O X vermelho de acerto (`flash_hit`) continua igual.

### 6. Arco de fôlego embaixo do soldado
- Meio-arco amarelo embaixo dos pés do soldado, na posição da tela calculada pela câmera (`main.cam.unproject_position(player.global_position)`).
- Fica laranja quando o fôlego trava (`player._sprint_lock`).
- Aparece só quando o fôlego não está cheio e some suavemente ~1 s depois de encher.

### 7. Vida no canto inferior esquerdo
- Rótulo pequeno "VIDA" em amarelo e **10 gomos inclinados** (cada um vale 10 de vida). O gomo pela metade aparece parcialmente cheio ou mais apagado.
- Gomos creme normalmente e vermelhos com vida < 35 (mesmo limite de hoje).
- A vinheta vermelha de dano nas bordas continua.

### 8. Arma no canto inferior direito
- **Só a arma em uso**: o nome em amarelo, em estêncil, e a reserva ao lado ("M4 180"; pistola com "∞").
- A outra arma não aparece. **Ao trocar de arma**, o nome pisca e cresce rapidinho (~0,6 s) para avisar a troca.
- Granadas como **ícones desenhados por código** (uma bolinha com alavanca), de 0 a 6.

### 9. Recorde só quando importa
- Fora da fita, o recorde não aparece durante o jogo.
- **Perto de bater** (sugestão: faltando 10 mortes ou menos, com `main.best > 0`): aparece na faixa de mensagens "RECORDE 112 · FALTAM 4".
- **Ao passar o recorde** (`main.kills > main.best`, uma vez por partida): a fita troca por ~2 s para **"NOVO RECORDE"** e depois volta ao normal.

### 10. Lista de teclas e frase do +2
- A lista de teclas **não fica mais na tela durante o jogo**. Ela aparece:
  - **uma vez, no fim da abertura** (o plano da abertura chama `hud.show_controls()`). Se a abertura ainda não existir quando este plano for feito, a lista aparece uma vez no começo da primeira partida depois de abrir o jogo;
  - **sempre na tela de pausa.**
- A frase fixa "CADA ZUMBI MORTO = NASCEM +2" sai. No mesmo momento em que a lista aparece, mostrar uma vez a versão da história: **"CADA INFECTADO MORTO SOLTA ESPOROS: +2"**.
- Nas partidas seguintes (Enter depois de morrer), nem a lista nem a frase aparecem.
- A lista ganha o estilo novo: teclas em estêncil amarelo e descrições em letra simples creme.

### 11. Telas de pausa e de morte no mesmo estilo
- **Pausa:** "PAUSADO" em estêncil, com a lista de teclas embaixo.
- **Morte:** "VOCÊ MORREU" em estêncil, com **máximo de infectados**, **mortes** e **recorde**. O máximo de infectados é um número novo: `main` guarda o maior valor de INFECTADOS na partida.
- Usar "infectados" no lugar de "zumbis" em todo texto do HUD.

### 12. Letra
- **Black Ops One** (Google Fonts) **só nos números grandes e nos títulos**: números da fita, munição, nome da arma, "NOVO RECORDE", "VOCÊ MORREU", "PAUSADO" e as teclas da lista.
- Rótulos pequenos ("VIDA", "INFECTADOS", "MORTES", descrições) ficam em letra simples (a padrão do Godot), em maiúsculas com um pouco de espaço entre as letras. O estêncil fica difícil de ler em tamanho pequeno.

### 13. Cores, cada uma com um significado só
| Cor | Significa | Onde |
|---|---|---|
| Creme `#EFE9DC` | normal | munição, vida, textos |
| Amarelo `#E8B923` | quarentena / algo acontecendo | a fita, rótulos, recarga, fôlego gastando, nome da arma, mensagens |
| Vermelho `#E0433A` | perigo | munição acabando, vida baixa, +N, dano |
| Verde-esporo `#B9C76A` | esporos | só os pontinhos do +N |

## Não-objetivos

- Não mexer em jogabilidade (dano, munição, horda, armas). O HUD só mostra.
- Não fazer agora o rádio, o resgate, a nuvem de esporos no chão nem combos. Só guardar o lugar da faixa de mensagens.
- Não usar imagens prontas (PNG) para a fita ou os ícones: tudo é desenhado por código.
- Não fazer um menu de verdade.

## Anti-objetivos (seria fracasso mesmo funcionando)

- **HUD poluído:** amarelo espalhado demais, coisas piscando o tempo todo, o centro da tela ocupado ou a fita tampando o topo da arena.
- Atrapalhar a leitura da mira ou do soldado no meio da horda.
- Enxurrada de "+2" com a M4 ou com granada (por isso eles somam).
- Número tremendo sem motivo (só munição zerada treme).
- Texto com acento quebrado (VOCÊ, MUNIÇÃO, INFECTADOS).

## Restrições

- Godot 4.7, HUD em `scripts/hud.gd` (Control dentro de um CanvasLayer criado em `main.gd`), desenhado em `_draw()`.
- O Lucas e o amigo não programam nem abrem o editor. Tudo é feito por código, e a aprovação é por print e jogando.
- **Licença da letra:** Black Ops One usa **OFL** (não é CC0). O Lucas aceitou essa exceção. Guardar `OFL.txt` junto da fonte e registrar em `assets/CREDITS.txt` (hoje o arquivo diz "todos CC0"; acrescentar uma seção "Fonte" deixando claro que é OFL).
- **Download:** quem baixa é o Lucas. Link: https://fonts.google.com/specimen/Black+Ops+One (botão "Get font"). Ele coloca o .zip em `C:\Zombie\downloads\black-ops-one\`. O `BlackOpsOne-Regular.ttf` e o `OFL.txt` vão para `assets/fonts/`. A abertura também usa esse arquivo, se ele existir.
- **Caracteres que faltam:** a Black Ops One pode não ter "∞" e outros símbolos. Pôr a fonte padrão do Godot como reserva (`FontFile.fallbacks`) e conferir os acentos no print.
- O HUD tem que ficar bom em 1600×900 (tamanho dos prints de teste) e não quebrar em outras resoluções. Usar posições relativas ao tamanho da tela.
- **Convivência com a abertura** (`2026-12-15-abertura-fungo-plano.md`): ela esconde o HUD durante a cena e chama `hud.show_controls()` no fim. Essa função continua existindo, com o comportamento do item 10. Os dois planos podem ser feitos em qualquer ordem; quem vier depois encaixa no `hud.gd` que existir.

## Abordagens consideradas

1. **Continuar desenhando tudo por código em `hud.gd`** *(escolhida)*. É o jeito que o projeto já usa, os testes automáticos já tiram print da tela, dá para ajustar cores e tamanhos mudando números, e não depende do editor nem de arte nova.
2. **Refazer o HUD como cena com nós (Label, TextureProgressBar)**: descartada. Traria arquivos de cena grandes, mais difíceis de ajustar só por código, e a fita rasgada, os anéis e os arcos continuariam precisando de desenho por código.
3. **Fita e ícones como imagens (PNG)**: descartada. Precisaria de arte nova para baixar ou fazer, e cada ajuste de cor ou tamanho viraria um arquivo novo.

O Lucas deixou o "como" comigo. A escolha 1 é minha. Ele escolheu o visual (A + C), a letra (Black Ops One) e o nome "INFECTADOS", e pediu a revisão que trouxe os itens 1, 2, 4, 8, 9, 10, 12 e 13.

## Ganchos que o jogo precisa dar ao HUD

- `main._on_zombie_killed` → avisar o HUD (ex.: `hud.on_kill()`) para o pulo, o +N e os esporos.
- `main` guarda o **máximo de infectados** da partida (atualizado no `_process`).
- **Troca de arma:** o HUD percebe sozinho comparando `player.weapon` com o valor do quadro anterior. Não precisa de gancho novo.
- O resto já existe: `player.health/max_health`, `stamina`, `_sprint_lock`, `state`, `ammo`, `reserve`, `grenades`, `weapon`, `is_reloading()`, `reload_progress()`, `spread_bonus`, `main.kills`, `main.best`, `main.cam`, `hud.notify()` (passa a usar a faixa de mensagens).

## O que fica com quem implementa

- Tamanhos exatos de letra, espaçamentos e duração das animações. Usar os desenhos aprovados como referência: número grande da fita ~30 px, gomos ~18×12 px, anel ~22 px de raio.
- Os números sugeridos: pulsar de 30 a 90, janela de soma de 0,6 s, "faltam 10" do recorde.
- Como desenhar a fita rasgada e torta: polígono com `draw_set_transform` ou pontos rodados.
- Testar com prints (pente cheio, acabando, zerado, recarregando, correndo, vida baixa, +6 de granada, novo recorde, troca de arma, morte, pausa) e mostrar ao Lucas para aprovação.

## Referência visual

Os desenhos mostrados na conversa de 15/12/2026:

- **"tiro_zombie_hud_quarentena_revisado"** (o que vale):
  - fita rasgada no centro com INFECTADOS e MORTES, +2 com esporos e faixa de mensagens embaixo;
  - anel na mira, arco embaixo do soldado, gomos à esquerda, arma e granadas à direita;
  - os estados "+6", "NOVO RECORDE" e troca de arma.
- **"tiro_zombie_hud_mistura_a_c"**: os quatro estados da mira (cheio, acabando, recarregando, correndo). Atenção: o "tremer" com 5 balas ou menos foi trocado por tremer só no zero.
