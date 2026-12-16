# Abertura em estilo rádio — desenho curto (15/12/2026)

Aprovado com o Lucas. Ele pediu "bem real". Implementa o Sonnet, pelo plano `2026-12-15-abertura-radio-plano.md`. Este desenho continua a abertura já pronta (`scripts/intro.gd`, commits 142af03 e e26498b).

## Intenção
O texto da abertura passa a ser uma **transmissão de rádio**, como se a base estivesse falando com o soldado. Só na abertura: o Lucas **não quer rádio durante a partida**.

## Abordagens
- **Gravação real recortada (escolhida):** todo o chiado vem de uma gravação de verdade, e o clique do botão vem de um pacote que o Lucas já tinha baixado. É o que soa mais real.
- **Chiado feito por código:** não precisa de download, mas soa artificial. Descartada.
- **Pacote "Frequency Static" (OpenGameArt):** arquivos de 42 MB, com som de "fantasma" e não de rádio. Descartada.

## Como fica (para cada um dos 3 blocos de texto)
1. **Clique** de apertar o botão de falar quando o bloco começa. A transmissão abre.
2. **Chiado de fundo** baixo enquanto as letras aparecem.
3. **Estalos** curtos de vez em quando. A cada estalo, o texto treme e pisca por um instante.
4. **"Kssh!" de soltar o botão** (rabo de squelch) quando o texto começa a sumir. O chiado corta seco.
5. **Silêncio** até o próximo bloco.

**Visual**, acima do texto, só enquanto a transmissão está aberta:
- `● TRANSMISSÃO — CANAL 7`, com a bolinha vermelha piscando;
- 5 barrinhas de sinal subindo e descendo.

**Pulo:** se o jogador pular no meio de uma transmissão, toca o "kssh" e o chiado para.

## Fora do escopo
- Sem voz falada.
- Sem rádio durante a partida.
- Texto, câmera e tempos da abertura continuam iguais.

## Sons (todos com licença livre, CC0)
- Chiado, estalos e "kssh": **"Radio Noise 1"**, de Kresiek The Furry. É ruído real gravado num rádio Uniden SDS100. Link: https://opengameart.org/content/radio-noise-1. O arquivo está em `C:\Zombie\downloads\radio-noise-1\radio_noise_loop.wav` (55 s, mono, 8 kHz: já tem a faixa de som de um rádio).
- Clique do botão: **Kenney Interface Sounds** (`switch_001.ogg` e `switch_002.ogg`). Já está em `C:\Zombie\downloads\kenney-interface-sounds\arquivos\Audio\`.

## Decisões do Opus (o Lucas pode mudar)
- Nome do canal: "CANAL 7".
- Volumes ajustados de ouvido pelo Lucas no fim.
