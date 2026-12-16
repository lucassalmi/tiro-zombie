# Abertura "Fungo" — desenho curto (15/12/2026)

Aprovado com o Lucas na conversa (opção B). Quem implementa é o Sonnet, pelo plano `2026-12-15-abertura-fungo-plano.md`.

## Intenção
O jogo hoje começa direto na ação e não tem história. A abertura apresenta o mundo, um fungo que tomou a cidade, e o motivo da horda crescer. É o primeiro passo da história do fungo. Os esporos na morte do zumbi, o rádio e o resgate ficam para depois.

## Abordagens consideradas
- **A) Texto na tela preta:** mais simples, mas não mostra nada.
- **B) Cena dentro do jogo (escolhida):** a câmera voa sobre a arena, o texto aparece por cima e a câmera desce até o soldado. Usa o que o jogo já tem e não precisa baixar nada.
- **C) Vídeo gravado fora:** pesado, e fica velho quando a arena mudar. Descartada.

## Como fica
- Tela preta → a imagem clareia, com faixas pretas de cinema em cima e embaixo.
- **Bloco 1** (câmera alta, arena, névoa):
  - Dia 41. O fungo tomou a cidade, as pessoas já não são mais as mesmas.
  - Seu posto base da quarentena caiu, e você está sozinho.
- **Bloco 2** (câmera desliza):
  - Cada infectado que morre solta esporos.
  - E cada esporo solto no ar chama mais atenção ainda dos infectados por perto.
- **Bloco 3** (câmera desce até o soldado):
  - O resgate está vindo.
  - Se prepare, recarregue suas armas, esteja atento e sobreviva.
- As faixas saem, o HUD aparece com a lista de controles e a partida começa.

Duas correções de português no texto do Lucas: "tomou **a** cidade" (sem crase) e sem vírgula entre "ar" e "chama".

## Regras
- Dura uns 20 segundos.
- **Qualquer tecla ou clique pula.**
- Aparece só **na primeira partida** depois de abrir o jogo. O "Enter" depois de morrer vai direto para o jogo.
- Durante a abertura: nenhum zumbi nasce, o soldado não se mexe nem atira, o HUD fica escondido e o Esc pula em vez de pausar.
- Os testes automáticos (`tools/`) nunca veem a abertura.

## Fora do escopo
- Sem som novo (não há chiado de rádio CC0 no projeto; fica para o rádio).
- Sem zumbis andando na abertura.
- Não muda a frase "CADA ZUMBI MORTO = NASCEM +2" do HUD.

## Decisões do Opus (o Lucas pode mudar)
- Texto em letra creme, aparecendo letra por letra (máquina de escrever).
- Aviso pequeno "qualquer tecla para pular" no canto.
- Se a letra Black Ops One (do plano do HUD Quarentena) já estiver no projeto, a abertura usa ela.
