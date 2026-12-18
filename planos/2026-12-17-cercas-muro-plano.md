# Cerca de arame em cima dos muros — nota de desenho (pedido do Lucas, 17/12)

> **Quem pediu:** o Lucas, direto na conversa do plano 8. Ele pediu para tirar os adereços do topo do muro (sacos de areia, barreiras de concreto e os panos de cerca soltos), **menos os postes de luz**, e pôr a cerca de arame que ele baixou, com os postes da cerca e os panos bem posicionados, **todos em cima do muro**. O poste de luz vale como um poste da cerca: **um pedaço de cerca de cada lado dele**.
> Esta nota troca a linha do desenho "Em cima do muro: sacos de areia e barreiras de concreto, alternados, com a cerca de tela em alguns trechos" (planos/2026-12-16-campanha-fases-design.md). O resto do desenho não muda.

## O que muda
- **Sai:** a tabela `ArenaLayout.BARRICADE` (24 peças: sacos, concreto e 8 panos de cerca) e o laço que a montava no `Arena._build_decor`.
- **Entra:** `scripts/arena/arena_fence.gd` (`ArenaFence`), que calcula os vãos da cerca e os monta.
- **Fica igual:** o muro, os postes de luz (`POSTS`), os obstáculos de dentro, a colisão (a cerca não tem colisão; o tiro já bate no muro, que é mais alto) e as peças `concreto` e `cerca` do `PostoKit` (kit de peças; só deixam de ser usadas no jogo).

## Como a cerca é montada
- **O modelo:** `cerca-arame/scene.gltf`, o pedaço `Cylinder_007_4`: um poste e a tela até a ponta (8,2 unidades do modelo, 2,63 m na escala 0,32; 2,2 m de altura). Um vão tem **poste só no começo**; a tela termina solta na outra ponta, onde o vão seguinte põe o poste dele. Os outros pedaços do pacote têm poste nas duas pontas e dariam poste dobrado.
- **A linha:** o meio do topo do muro (`HALF_SIZE + WALL_THICKNESS / 2` = 28,4 m) à altura `WALL_HEIGHT`; o poste entra 2 cm no muro para não ficar flutuando.
- **O caminho:** os 4 lados em volta da arena, num sentido só, de modo que a inclinação do poste (que o modelo já tem, uns 6°) e a ponta do arame fiquem **para fora**. Cada lado é cortado nos postes de luz que estão nele; cada trecho vira `N = round(comprimento / 2,63 m)` vãos de tamanho igual (esticados ou encolhidos no máximo uns 10%).
- **O poste de luz:** é a âncora entre dois trechos. O trecho que chega termina com a ponta da tela encostada nele, e o que sai começa com o poste da cerca dentro do poste de luz (o de luz é mais grosso: 24 cm contra uns 2 cm). A âncora fica no centro do poste de luz na altura do meio da cerca, para acompanhar a inclinação dele (`tilt_deg`).
- **Os cantos:** o canto do muro é um poste de cerca (o primeiro vão do lado seguinte), e o lado anterior termina nele.
- **O desenho:** uma `MultiMeshInstance3D` só com todos os vãos (uma chamada de desenho), sem sombra (a tela é um recorte e a sombra dela só pesa). O material é o do pacote (recorte de transparência).

## Testes (`tools/tests/test_arena_fence.gd`)
Sem cena: os trechos fecham a volta (o fim de um vão é o começo do seguinte), cada poste de luz é âncora (um vão termina nele e outro começa nele), tudo na linha do muro e na altura do topo, o tamanho de cada vão fica entre 90% e 110% do natural, os postes ficam a pelo menos 2 m um do outro, o canto é um poste.
Com cena: um nó `Fence` no `Decor` com 1 instância de malha, tantas instâncias quantos vãos, sem sombra e sem colisão; a barricada antiga não existe mais.
