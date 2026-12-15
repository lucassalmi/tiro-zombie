class_name ArenaLayout
extends RefCounted
## Tabela da arena: tamanhos e posições. Os outros scripts só leem daqui.

const HALF_SIZE := 28.0 # metade do lado do mapa quadrado (56 x 56 m)
const WALL_HEIGHT := 1.4
const WALL_THICKNESS := 0.8
const SPAWN_WALL_MARGIN := 2.5 # zumbis nascem pelo menos isso longe do muro
## Pontos no chão das 5 luzes do meio (a altura fica em ArenaLighting).
const CENTER_LIGHTS: Array[Vector3] = [
	Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-14, 0, 14), Vector3(14, 0, 14), Vector3(0, 0, 0),
]
