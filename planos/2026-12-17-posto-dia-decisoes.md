# Parte 4 (posto e o dia passando): decisões e pendências

Aprovada pelo Lucas e pelo Opus em 17/12, no ramo `posto-dia`. Não houve merge nem push.

O Sonnet decidiu o que está abaixo durante a execução. Cada linha diz o que fazer se a decisão estiver errada.

## O que dá para ver no jogo
| Decisão | Se não gostar |
|---|---|
| Caixotes: o tiro passa por cima dos 3 de baixo e só para nos 2 de cima (antes parava no ar) | tirar `tall_parts` da linha `caixotes` na `ArenaLayout` |
| Caminhonete sem mato em cima (ele ficava flutuando) | voltar `top` 8 na linha `carro` |
| Barreira em (9, −9) e caixotes em (−8, 9), para a caminhonete e o container voltarem | trocar a posição na `ArenaLayout` |
| Camuflagem preta também nos para-choques e calotas | repintar essas peças |
| Barreira de concreto em escala 122 (1,96 m), para fechar os 5 m sem fresta | `PostoKit` |
| Caixa de munição sem metal e mais clara (com metal virava um bloco preto de noite) | `PostoKit` |
| Pôr do sol e anoitecer mais claros que os valores de partida (saíam mais escuros que a noite) | tabela `DayCycle.HOURS` |
| Vaga-lumes somem de uma vez com as luzes apagadas (de dia apareciam parados na tela) | `arena_lighting.gd` |
| Vaga-lumes viraram insetos e a poeira ficou redonda | pedido do Lucas |
| A abertura agora é de tarde (é a hora da fase 1) | a abertura usar a hora 4 |
| Lanterna acesa também de dia (o plano manda não mexer) | **pergunta aberta para o Lucas** |
| Postes e vaga-lumes acesos no amanhecer (o apagar fica para o resgate) | zerar `lamps` na linha 7 |
| Sombras giram bastante nas trocas 2→3 e 6→7 | aproximar `sun_rot` das horas vizinhas |
| Modo imortal (tecla I) funciona no jogo normal | **temporário: lembrar de tirar** |

## Técnicas
- `concreto_painel` e as texturas do posto: mipmaps e compressão de vídeo, para não tremular de longe.
- `test_arena_navigation`: a horda contorna a barreira, os caixotes, os sacos e os barris, comparada com o campo aberto.
- `test_arena_base` põe a hora 4 antes de conferir as luzes.
- Desempenho medido em cerca de 99% do de antes (9 cópias de sacos e a caixa de munição que cai).
- O teste do `Jogar fase.bat` chama `start_at_shop` direto, e não o argumento `--fase`.
- `tools/shop_shots.gd.uid`, solto de um plano anterior, foi junto no commit do LEIA-ME.

## Pendências pequenas (não corrigidas)
- Sobrou código de colisão em cilindro que ninguém usa (`arena.gd` e `arena_layout.gd`).
- Pôr mato em cima de uma peça do posto (`overgrowth.top` maior que 0 numa linha com `piece`) quebra a montagem da arena.
- Dois testes usam uma função interna do soldado em vez de `PostoKit.box_of`.
- O comentário do clareamento da caixa de munição diz 2,2 vezes, mas o efeito real é de umas 6 vezes.
- Os vaga-lumes aparecem todos de uma vez no meio da troca da hora 2 para a 3.
- As asas dos vaga-lumes continuam batendo com o jogo pausado.
- Nenhum teste confere o desenho (shader) dos vaga-lumes.

## Avisos para as próximas partes
- **Plano 6:** com o soldado entre os sacos e o muro oeste, quase não há ponto de chegada para o boss. Varrer o anel inteiro e conferir o ponto reserva.
- **Plano 9:** o desenho ainda diz helicóptero azul em dois pontos. O certo é o camuflado preto, `uh1y_preto.glb`.
