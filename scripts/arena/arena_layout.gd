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

const TALL_HEIGHT := 2.0 # obstáculo alto: segura o tiro (sai a 1,35 m)
const LOW_HEIGHT := 1.0 # obstáculo baixo: o tiro passa por cima
const WALL_CLEARANCE := 4.0 # folga mínima entre obstáculo e muro / outro obstáculo
const LIGHT_CLEARANCE := 3.0 # folga mínima entre obstáculo e o chão de cada luz do meio
const SPAWN_OBSTACLE_MARGIN := 1.0 # zumbi não nasce a menos disso de um obstáculo

## Obstáculos fixos (com colisão). O que se vê é uma peça do posto ("piece", ver PostoKit) ou um modelo ("model").
## "size" é a pegada no chão: x/z para caixa; size.x é o diâmetro para cilindro.
## "at" é o lugar da primeira cópia e "extras" o das outras (formam um grupo; a colisão cobre o grupo todo);
## "piece_rot" gira cada cópia dentro da pegada.
## "mark": leva marca de tiro ("concrete" ou "metal"); "mark_only": só nestes materiais. "surface" "stone": solta poeira.
## "tall_parts": peça alta só em parte (a pilha de caixotes): a pegada é uma base baixa e, onde há caixote em
## cima, uma caixa alta do tamanho dele. Assim o tiro passa onde se vê passagem.
## "boxes": peça que não é uma caixa só (o L da trincheira, o bloqueio): a colisão e a pegada são estas caixas, no
## espaço da peça, e "size" é só o retângulo que envolve todas. "looks": o que se vê nela, cada item uma peça ou modelo
## com as suas cópias [lugar, giro]; com "merge" as cópias viram uma malha só (um desenho), com esse nome.
const OBSTACLES: Array[Dictionary] = [
	{"id": "carro", "mark": "metal", "model": "res://assets/models/arena/Vehicle_Pickup.glb", "pos": Vector3(5, 0, -18), "rot_y": 20.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(2.3, 0, 5.2), "extras": [], "overgrowth": {"ring": 22, "top": 0}},
	{"id": "barris", "mark": "metal", "mark_only": ["Barrel"], "piece": "barris_rede", "pos": Vector3(18, 0, 5), "rot_y": 0.0, "scale": 1.0, "height": "low", "shape": "box", "size": Vector3(2.3, 0, 2.2), "extras": [], "overgrowth": {"ring": 14, "top": 0}},
	{"id": "container", "mark": "metal", "model": "res://assets/models/arena/Container_Green.gltf", "pos": Vector3(-5, 0, 18), "rot_y": 0.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(5.7, 0, 2.56), "extras": [], "overgrowth": {"ring": 24, "top": 10}},
	{"id": "sacos", "piece": "sacos", "pos": Vector3(-18, 0, -5), "rot_y": 90.0, "scale": 1.0, "height": "low", "shape": "box", "size": Vector3(4.6, 0, 0.8), "extras": [], "overgrowth": {"ring": 14, "top": 0}},
	{"id": "barreira", "mark": "concrete", "mark_only": ["lambert1", "lambert3", "pasted__pasted__lambert12"], "surface": "stone", "piece": "concreto_painel", "pos": Vector3(9, 0, -9), "rot_y": -30.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(0.5, 0, 5.1), "at": Vector3(0, 0, -1.22), "extras": [Vector3(0, 0, 1.22)], "piece_rot": 90.0, "overgrowth": {"ring": 14, "top": 0}},
	{"id": "caixotes", "piece": "pilha_caixotes", "pos": Vector3(-8, 0, 9), "rot_y": 25.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(2.3, 0, 2.4), "extras": [], "overgrowth": {"ring": 14, "top": 0}, "tall_parts": [
		{"pos": Vector3(-0.53, 0, 0.04), "size": Vector3(0.96, 0, 0.96), "rot_y": 12.0},
		{"pos": Vector3(0.54, 0, 0.27), "size": Vector3(0.96, 0, 0.96), "rot_y": -8.0},
	]},
	{"id": "caminhao", "mark": "metal", "model": "res://assets/models/arena/caminhao_militar.glb", "pos": Vector3(-5, 0, -9), "rot_y": 28.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(3.0, 0, 5.6), "at": Vector3(0, 0, 0.27), "extras": [], "overgrowth": {"ring": 22, "top": 0}},
	{"id": "trincheira", "pos": Vector3(6, 0, 8.3), "rot_y": 12.0, "height": "low", "shape": "box", "size": Vector3(5.4, 0, 4.6), "overgrowth": {"ring": 14, "top": 0}, "boxes": [
		{"pos": Vector3(-0.37, 0, 1.9), "size": Vector3(4.6, 0, 0.8), "rot_y": 0.0},
		{"pos": Vector3(2.3, 0, 0), "size": Vector3(4.6, 0, 0.8), "rot_y": 90.0},
	], "looks": [
		{"piece": "sacos", "copies": [[Vector3(-0.37, 0, 1.9), 0.0], [Vector3(2.3, 0, 0), 90.0]]},
	]},
	{"id": "bloqueio", "mark": "concrete", "mark_only": ["lambert1", "pasted__lambert12"], "surface": "stone", "pos": Vector3(18, 0, -5.5), "rot_y": 90.0, "height": "low", "shape": "box", "size": Vector3(5.5, 0, 0.9), "overgrowth": {"ring": 10, "top": 0}, "boxes": [
		{"pos": Vector3(-1.75, 0, 0), "size": Vector3(2.0, 0, 0.36), "rot_y": -10.0},
		{"pos": Vector3(0, 0, 0.17), "size": Vector3(1.58, 0, 0.52), "rot_y": 0.0},
		{"pos": Vector3(1.75, 0, 0), "size": Vector3(2.0, 0, 0.36), "rot_y": 10.0},
	], "looks": [
		{"piece": "concreto", "copies": [[Vector3(-1.75, 0, 0), -10.0], [Vector3(1.75, 0, 0), 10.0]]},
		{"model": "res://assets/models/arena/TrafficCone_1.gltf", "merge": "Cones", "copies": [[Vector3(-0.52, 0, 0.17), 0.0], [Vector3(0, 0, 0.17), 0.0], [Vector3(0.52, 0, 0.17), 0.0]]},
	]},
	{"id": "pneus", "pos": Vector3(-16, 0, 6.3), "rot_y": 67.4, "height": "low", "shape": "box", "size": Vector3(5.35, 0, 0.8), "overgrowth": {"ring": 14, "top": 0}, "looks": [
		{"model": "res://assets/models/arena/Wheels_Stack.gltf", "merge": "Pneus", "scale": 1.25, "copies": [
			[Vector3(-2.28, 0, 0), 0.0],
			[Vector3(-1.52, 0, 0), 50.0],
			[Vector3(-0.76, 0, 0), 100.0],
			[Vector3(0.00, 0, 0), 150.0],
			[Vector3(0.76, 0, 0), 200.0],
			[Vector3(1.52, 0, 0), 250.0],
			[Vector3(2.28, 0, 0), 300.0],
		]},
	]},
]

## Postes de luz na linha do muro. O braço aponta para dentro; "tilt_deg" inclina um pouco; "flicker" = luz que falha.
const POSTS: Array[Dictionary] = [
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-14, 0, -28.4), "rot_y": 0, "tilt_deg": 0, "flicker": true},
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(14, 0, -28.4), "rot_y": 0, "tilt_deg": 5, "flicker": false},
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-14, 0, 28.4), "rot_y": 180, "tilt_deg": 0, "flicker": false},
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(14, 0, 28.4), "rot_y": 180, "tilt_deg": -4, "flicker": false},
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(28.4, 0, 0), "rot_y": -90, "tilt_deg": 0, "flicker": false},
	{"model": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-28.4, 0, 0), "rot_y": 90, "tilt_deg": 6, "flicker": false},
]

## Túneis nos muros: a boca (painel colado no muro e poço aberto com escada) do modelo `boca_tunel.glb`. "pos" é o meio da boca,
## no chão, na face de dentro do muro; "rot_y" vira o +Z do modelo para dentro da arena. A boca é bloqueada como um obstáculo.
const TUNNEL_MODEL := "res://assets/models/tuneis/boca_tunel.glb"
const TUNNELS: Array[Dictionary] = [
	{"id": "tunel_norte", "pos": Vector3(0, 0, -28), "rot_y": 0},
	{"id": "tunel_sul", "pos": Vector3(0, 0, 28), "rot_y": 180},
	{"id": "tunel_oeste", "pos": Vector3(-28, 0, 3.5), "rot_y": 90},
	{"id": "tunel_leste", "pos": Vector3(28, 0, 3.5), "rot_y": -90},
]
## Os 4 cantos onde o helicóptero pode pousar: "mast" é o mastro da hélice (no chão) e "yaw_deg" o giro que deixa a porta
## (o +X do helicóptero) virada para o meio. Foram aprovados na prévia da cena final: não mudam de lugar.
const HELI_CORNERS: Array[Dictionary] = [
	{"mast": Vector3(18.94, 0, 18.94), "yaw_deg": 135.0},
	{"mast": Vector3(18.94, 0, -18.94), "yaw_deg": -135.0},
	{"mast": Vector3(-18.94, 0, -18.94), "yaw_deg": -45.0},
	{"mast": Vector3(-18.94, 0, 18.94), "yaw_deg": 45.0},
]

## Onde o helicóptero fica pousado no canto `corner`.
static func heli_rest(corner: int) -> Transform3D:
	var c: Dictionary = HELI_CORNERS[corner]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(c["yaw_deg"])), c["mast"])

const TUNNEL_WIDTH := 3.12 # a pegada da boca no chão (painel e poço): largura, ao longo do muro
const TUNNEL_DEPTH := 3.45 # e profundidade, para dentro da arena
const TUNNEL_PANEL_DEPTH := 0.38 # o painel colado no muro (até 1,44 m de altura)
const TUNNEL_PIT_HEIGHT := 0.7 # altura das muretas em volta do poço
## O poço aberto no espaço da boca (x ao longo do muro, y = z do modelo), com 2 cm a mais de cada lado: ficam embaixo das muretas e do painel.
const TUNNEL_HOLE := Rect2(-1.12, 0.28, 2.24, 3.04)

## Decoração do lado de fora do muro (sem colisão).
const OUTSIDE: Array[Dictionary] = [
	{"model": "res://assets/models/arena/Vehicle_Truck.gltf", "pos": Vector3(-38, 0, 12), "rot_y": 70, "scale": 1.0},
	{"model": "res://assets/models/arena/Container_Red.gltf", "pos": Vector3(37, 0, -14), "rot_y": 10, "scale": 1.0},
	{"model": "res://assets/models/arena/WaterTower.gltf", "pos": Vector3(-42, 0, -38), "rot_y": 0, "scale": 1.0},
	{"model": "res://assets/models/arena/Vehicle_Sports.gltf", "pos": Vector3(14, 0, 38), "rot_y": 160, "scale": 1.0},
	{"model": "res://assets/models/arena/Couch.gltf", "pos": Vector3(-34, 0, -20), "rot_y": 30, "scale": 1.0},
	{"model": "res://assets/models/arena/TownSign.gltf", "pos": Vector3(0, 0, -36), "rot_y": 0, "scale": 1.0},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(1.4, 0, -44.1), "rot_y": 104, "scale": 1.07},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(40.7, 0, 5.7), "rot_y": 270, "scale": 1.05},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(43.3, 0, -25.1), "rot_y": 290, "scale": 1.06},
	{"model": "res://assets/models/arena/DeadTree_3.gltf", "pos": Vector3(33.1, 0, 48.1), "rot_y": 224, "scale": 0.89},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(-28.2, 0, 40.1), "rot_y": 257, "scale": 1.12},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(47.8, 0, 49.8), "rot_y": 111, "scale": 1.12},
	{"model": "res://assets/models/arena/CommonTree_1.gltf", "pos": Vector3(-2.2, 0, 40), "rot_y": 3, "scale": 1.18},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(-36.4, 0, 39.7), "rot_y": 130, "scale": 1.22},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(17, 0, -48.5), "rot_y": 35, "scale": 1.22},
	{"model": "res://assets/models/arena/Rock_Medium_2.gltf", "pos": Vector3(35.6, 0, -2.2), "rot_y": 133, "scale": 1.52},
	{"model": "res://assets/models/arena/Pine_1.gltf", "pos": Vector3(-42.4, 0, -5.1), "rot_y": 72, "scale": 1.09},
	{"model": "res://assets/models/arena/CommonTree_1.gltf", "pos": Vector3(-39.4, 0, -47.4), "rot_y": 229, "scale": 1.12},
	{"model": "res://assets/models/arena/Pine_3.gltf", "pos": Vector3(46.8, 0, -0.8), "rot_y": 170, "scale": 1.07},
	{"model": "res://assets/models/arena/Rock_Medium_2.gltf", "pos": Vector3(-8.6, 0, -35.3), "rot_y": 141, "scale": 1.21},
	{"model": "res://assets/models/arena/Pine_1.gltf", "pos": Vector3(-36.6, 0, 31.9), "rot_y": 26, "scale": 1.01},
	{"model": "res://assets/models/arena/Pine_1.gltf", "pos": Vector3(34.7, 0, 15.2), "rot_y": 171, "scale": 0.86},
	{"model": "res://assets/models/arena/Rock_Medium_1.gltf", "pos": Vector3(-48.4, 0, 15.3), "rot_y": 272, "scale": 1.16},
	{"model": "res://assets/models/arena/Pine_3.gltf", "pos": Vector3(-32.4, 0, 21.9), "rot_y": 79, "scale": 1.11},
	{"model": "res://assets/models/arena/Rock_Medium_1.gltf", "pos": Vector3(39.8, 0, 41), "rot_y": 153, "scale": 1.11},
	{"model": "res://assets/models/arena/CommonTree_1.gltf", "pos": Vector3(-8.9, 0, -43.8), "rot_y": 167, "scale": 0.92},
	{"model": "res://assets/models/arena/Pine_3.gltf", "pos": Vector3(51.9, 0, 32.8), "rot_y": 174, "scale": 0.98},
	{"model": "res://assets/models/arena/Pine_3.gltf", "pos": Vector3(30.9, 0, 32.9), "rot_y": 34, "scale": 0.85},
	{"model": "res://assets/models/arena/Pine_3.gltf", "pos": Vector3(4.7, 0, 34.7), "rot_y": 127, "scale": 1.23},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(-35.7, 0, 6.4), "rot_y": 223, "scale": 0.94},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(15.2, 0, -40.9), "rot_y": 105, "scale": 1.18},
	{"model": "res://assets/models/arena/Pine_1.gltf", "pos": Vector3(41.4, 0, 28.8), "rot_y": 85, "scale": 0.87},
	{"model": "res://assets/models/arena/CommonTree_1.gltf", "pos": Vector3(-19.8, 0, -42.2), "rot_y": 164, "scale": 0.98},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(-48, 0, -10), "rot_y": 352, "scale": 1.04},
	{"model": "res://assets/models/arena/DeadTree_3.gltf", "pos": Vector3(39.4, 0, 19.4), "rot_y": 91, "scale": 1.24},
	{"model": "res://assets/models/arena/Rock_Medium_2.gltf", "pos": Vector3(-21.6, 0, 32.9), "rot_y": 101, "scale": 1.50},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(28, 0, 43.2), "rot_y": 325, "scale": 0.98},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(16.8, 0, 45.2), "rot_y": 283, "scale": 1.21},
	{"model": "res://assets/models/arena/CommonTree_3.gltf", "pos": Vector3(-28.3, 0, -50.3), "rot_y": 113, "scale": 0.96},
	{"model": "res://assets/models/arena/DeadTree_1.gltf", "pos": Vector3(46.2, 0, 9.7), "rot_y": 312, "scale": 0.87},
]

## Props soltos baixos dentro da arena (sem colisão, no máximo 0,3 m).
const INSIDE_DECOR: Array[Dictionary] = [
	{"model": "res://assets/models/arena/Pebble_Round_2.gltf", "pos": Vector3(16.2, 0, 16), "rot_y": 228, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(12.7, 0, -9.1), "rot_y": 237, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-24.4, 0, 23.9), "rot_y": 169, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(23.5, 0, 9), "rot_y": 310, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(21.4, 0, 20.3), "rot_y": 144, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Square_1.gltf", "pos": Vector3(23.8, 0, 22.5), "rot_y": 202, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(-11.2, 0, 18.1), "rot_y": 135, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-2, 0, -2.1), "rot_y": 292, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(19.9, 0, 8.7), "rot_y": 112, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(-0.8, 0, -21.6), "rot_y": 128, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Round_2.gltf", "pos": Vector3(22.8, 0, 1.2), "rot_y": 286, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(-6.4, 0, 11.6), "rot_y": 50, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(12, 0, 24.9), "rot_y": 7, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(-14.1, 0, 17.4), "rot_y": 210, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(3.6, 0, 22.8), "rot_y": 137, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Square_3.gltf", "pos": Vector3(23.2, 0, 0.8), "rot_y": 238, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(23.3, 0, -19.8), "rot_y": 51, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-5.5, 0, 2.4), "rot_y": 112, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(11.9, 0, 8.1), "rot_y": 68, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(19.9, 0, -10.2), "rot_y": 103, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Square_3.gltf", "pos": Vector3(23.8, 0, 6.5), "rot_y": 233, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(22, 0, -7.2), "rot_y": 278, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(13.8, 0, 18.8), "rot_y": 193, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(11.1, 0, -23.5), "rot_y": 113, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(-17.8, 0, -23.6), "rot_y": 42, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Square_1.gltf", "pos": Vector3(9.6, 0, 10.9), "rot_y": 303, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(-21.8, 0, -9.9), "rot_y": 192, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(5, 0, -12.6), "rot_y": 38, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(-8.7, 0, -19.6), "rot_y": 301, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(-21.3, 0, -11.9), "rot_y": 109, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Round_2.gltf", "pos": Vector3(-19.1, 0, -1.3), "rot_y": 44, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(0.9, 0, 16.4), "rot_y": 246, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-2.2, 0, 4.3), "rot_y": 30, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(14, 0, -20.6), "rot_y": 178, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(-9.4, 0, 12.7), "rot_y": 81, "scale": 1.00},
	{"model": "res://assets/models/arena/Pebble_Round_2.gltf", "pos": Vector3(-8.7, 0, 0.3), "rot_y": 116, "scale": 1.00},
	{"model": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(19.9, 0, 7.9), "rot_y": 178, "scale": 1.00},
	{"model": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-9.3, 0, -15.2), "rot_y": 167, "scale": 1.00},
	{"model": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(18.3, 0, 21), "rot_y": 273, "scale": 0.50},
	{"model": "res://assets/models/arena/RockPath_Square_Wide.gltf", "pos": Vector3(-2.9, 0, 3.3), "rot_y": 265, "scale": 1.00},
]

## Manchas de grama no chão ("rua tomada"): cada item é (x, z, raio). Escritas à mão; as primeiras 4 encostam nos
## obstáculos, as 4 seguintes tocam a barricada. O chão (shader) e o mato (ArenaVegetation) leem esta mesma lista.
const GRASS_PATCHES: Array[Vector3] = [
	Vector3(5.5, -15.5, 3.5), Vector3(16, 3, 3.2), Vector3(-4, 16, 3.5), Vector3(-16.5, -3.5, 3.2),
	Vector3(-12, -27, 4.5), Vector3(16, 26, 5.0), Vector3(27, -8, 4.5), Vector3(-27, 10, 4.5),
	Vector3(18.1, -26.0, 6.3), Vector3(-22.4, -14.1, 5.4), Vector3(3.3, -0.5, 5.7), Vector3(-14.7, 25.9, 6.2),
	Vector3(24.9, 16.5, 4.4), Vector3(7.9, 15.8, 6.4), Vector3(-3.9, -10.8, 3.3), Vector3(12.0, -8.9, 3.3),
	Vector3(-10.2, 4.9, 5.5), Vector3(-12.7, -17.7, 3.2), Vector3(1.0, -23.1, 5.6), Vector3(-10.0, -7.3, 4.5),
	Vector3(17.4, 11.7, 4.3), Vector3(0.6, 25.7, 5.7), Vector3(24.5, 24.8, 4.9), Vector3(24.5, 1.3, 3.1),
	Vector3(-24.8, 22.6, 5.1), Vector3(-22.0, 1.4, 4.6),
]
const GRASS_COVER_TARGET := 0.5 # fração do chão de dentro que é grama (os testes aceitam de 0,40 a 0,60)

## Verdadeiro se o ponto (no chão) está dentro de alguma mancha de grama.
static func grass_cover(p: Vector3) -> bool:
	for g in GRASS_PATCHES:
		if Vector2(p.x - g.x, p.z - g.y).length() <= g.z:
			return true
	return false

## Vegetação (ArenaVegetation lê estes valores).
const GRASS_MAX_HEIGHT := 0.6 # mato dentro da arena nunca passa disso (não esconde zumbi visto de cima)
const GRASS_INSTANCES := 5000 # quantos tufos de mato dentro da arena
const GRASS_TUFT_MAX_HEIGHT := 0.45 # nenhum tufo passa disso: em proporção com o chão e com o soldado (1,8 m)
const WALL_OVERGROWTH_SHARE := 0.5 # fração do comprimento de cada muro com plantas grandes encostadas por dentro
const WALL_OVERGROWTH_PER_M := 2.0 # plantas por metro de trecho
const WALL_CLEARANCE_GRASS := 1.0 # distância mínima do mato até o muro, por dentro
const TREES_OUTSIDE := 48 # árvores extras do lado de fora (além das da tabela OUTSIDE)
const GRASS_MODELS: Array[String] = [
	"res://assets/models/arena/Grass_Common_Short.gltf",
	"res://assets/models/arena/Grass_Wispy_Short.gltf",
	"res://assets/models/arena/Plant_1.gltf",
	"res://assets/models/arena/Plant_7.gltf",
	"res://assets/models/arena/Fern_1.gltf",
	"res://assets/models/arena/Clover_1.gltf",
]
const TREE_MODELS: Array[String] = [
	"res://assets/models/arena/Pine_1.gltf",
	"res://assets/models/arena/Pine_3.gltf",
	"res://assets/models/arena/CommonTree_1.gltf",
	"res://assets/models/arena/CommonTree_3.gltf",
	"res://assets/models/arena/DeadTree_1.gltf",
	"res://assets/models/arena/DeadTree_3.gltf",
]

static func collision_height(o: Dictionary) -> float:
	return TALL_HEIGHT if o["height"] == "tall" and not o.has("tall_parts") else LOW_HEIGHT

## Raio do círculo que cobre a pegada (conservador, usado nas folgas).
static func footprint_radius(o: Dictionary) -> float:
	if o.has("boxes"):
		var far := 0.0
		for b in o["boxes"]:
			var half := Vector3(b["size"].x, 0, b["size"].z) / 2.0
			for corner in [half, -half, half * Vector3(-1, 0, 1), half * Vector3(1, 0, -1)]:
				far = maxf(far, ((b["pos"] as Vector3) + corner.rotated(Vector3.UP, deg_to_rad(b["rot_y"]))).length())
		return far
	var s: Vector3 = o["size"]
	if o["shape"] == "cylinder":
		return s.x / 2.0
	return Vector2(s.x / 2.0, s.z / 2.0).length()

## A pegada do helicóptero no espaço dele: o x do Rect2 é o x do helicóptero e o y do Rect2 é o z dele (do nariz à cauda).
const HELI_FOOTPRINT := Rect2(-2.24, -5.13, 4.48, 15.01)

## Pegadas que valem só enquanto o helicóptero está pousado: {"xf": Transform3D, "rect": Rect2}. São static: sobrevivem a
## recarregar a cena, por isso o Arena.build() zera antes de tudo.
static var _temp_blocks: Array[Dictionary] = []

static func add_temp_block(xf: Transform3D, rect: Rect2) -> void:
	_temp_blocks.append({"xf": xf, "rect": rect})

static func clear_temp_blocks() -> void:
	_temp_blocks.clear()

## Os 4 cantos da pegada do helicóptero no mundo (para o obstáculo do caminho).
static func heli_outline(corner_xf: Transform3D) -> PackedVector3Array:
	var r := HELI_FOOTPRINT
	return PackedVector3Array([
		corner_xf * Vector3(r.position.x, 0.0, r.position.y), corner_xf * Vector3(r.end.x, 0.0, r.position.y),
		corner_xf * Vector3(r.end.x, 0.0, r.end.y), corner_xf * Vector3(r.position.x, 0.0, r.end.y),
	])

## Verdadeiro se o ponto (no chão) está dentro de uma pegada temporária aumentada de "margin".
static func in_temp_block(pos: Vector3, margin: float) -> bool:
	for b in _temp_blocks:
		var local: Vector3 = (b["xf"] as Transform3D).affine_inverse() * pos
		if (b["rect"] as Rect2).grow(margin).has_point(Vector2(local.x, local.z)):
			return true
	return false

## Verdadeiro se o ponto (no chão) está dentro da pegada de algum obstáculo, de alguma boca de túnel ou do helicóptero
## pousado, aumentada de "margin".
static func is_blocked(pos: Vector3, margin: float) -> bool:
	for o in OBSTACLES:
		if in_footprint(o, pos, margin):
			return true
	return in_any_tunnel(pos, margin) or in_temp_block(pos, margin)

## As caixas (ou o cilindro) que formam a pegada de uma linha, no mundo: a própria linha, menos nas de "boxes".
static func boxes(o: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not o.has("boxes"):
		out.append(o)
		return out
	var turn := Basis(Vector3.UP, deg_to_rad(o["rot_y"]))
	for b in o["boxes"]:
		out.append({"pos": (o["pos"] as Vector3) + turn * (b["pos"] as Vector3), "rot_y": o["rot_y"] + b["rot_y"], "shape": "box", "size": b["size"]})
	return out

## Verdadeiro se o ponto está dentro da pegada deste obstáculo aumentada de "margin".
static func in_footprint(o: Dictionary, pos: Vector3, margin: float) -> bool:
	if o.has("boxes"):
		for part in boxes(o):
			if in_footprint(part, pos, margin):
				return true
		return false
	var c: Vector3 = o["pos"]
	var s: Vector3 = o["size"]
	if o["shape"] == "cylinder":
		return Vector2(pos.x - c.x, pos.z - c.z).length() <= s.x / 2.0 + margin
	var d := Vector2(pos.x - c.x, pos.z - c.z).rotated(deg_to_rad(o["rot_y"]))
	return absf(d.x) <= s.x / 2.0 + margin and absf(d.y) <= s.z / 2.0 + margin

const PUSH_EPSILON := 0.02 # quanto o ponto passa da beira ao ser empurrado para fora

## Empurra o ponto para fora da pegada da boca aumentada de `margin`, pelo caminho mais curto (para a frente ou para um lado).
## O que é desenhado no chão (a poça e o anel do cuspe) não pode ficar no ar em cima do poço aberto.
static func push_out_of_tunnels(pos: Vector3, margin: float) -> Vector3:
	var p := pos
	for t in TUNNELS:
		var fp := tunnel_footprint(t)
		if not in_footprint(fp, p, margin):
			continue
		var dir := tunnel_dir(t)
		var side := Vector3(dir.z, 0.0, -dir.x)
		var size: Vector3 = fp["size"]
		var center: Vector3 = fp["pos"]
		var along := (p - center).dot(dir)
		var across := (p - center).dot(side)
		var half_depth := size.z / 2.0 + margin + PUSH_EPSILON
		var half_width := size.x / 2.0 + margin + PUSH_EPSILON
		# as saídas: para a frente da boca ou para um dos lados (para trás é o muro)
		var exits: Array[Vector3] = [dir * (half_depth - along), side * (half_width - across), -side * (half_width + across)]
		var best := exits[0]
		for e in exits:
			if e.length() < best.length():
				best = e
		p += best
	return p

## A direção para dentro da arena, a partir do muro.
static func tunnel_dir(t: Dictionary) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(t["rot_y"])) * Vector3.BACK

## O meio da beira da frente da boca.
static func tunnel_mouth(t: Dictionary) -> Vector3:
	return (t["pos"] as Vector3) + tunnel_dir(t) * TUNNEL_DEPTH

## A pegada da boca no mesmo formato das linhas de OBSTACLES (para o in_footprint).
static func tunnel_footprint(t: Dictionary) -> Dictionary:
	return {
		"pos": (t["pos"] as Vector3) + tunnel_dir(t) * TUNNEL_DEPTH / 2.0,
		"rot_y": t["rot_y"],
		"shape": "box",
		"size": Vector3(TUNNEL_WIDTH, 0, TUNNEL_DEPTH),
	}

## O buraco no chão levado para o x/z do mundo. Os giros são múltiplos de 90°: o retângulo que contém os 4 cantos é o buraco.
static func tunnel_hole_rect(t: Dictionary) -> Rect2:
	var turn := Basis(Vector3.UP, deg_to_rad(t["rot_y"]))
	var origin: Vector3 = t["pos"]
	var local: Array[Vector2] = [
		TUNNEL_HOLE.position, TUNNEL_HOLE.end,
		Vector2(TUNNEL_HOLE.position.x, TUNNEL_HOLE.end.y), Vector2(TUNNEL_HOLE.end.x, TUNNEL_HOLE.position.y),
	]
	var rect := Rect2()
	for i in local.size():
		var w := origin + turn * Vector3(local[i].x, 0, local[i].y)
		rect = Rect2(w.x, w.z, 0, 0) if i == 0 else rect.expand(Vector2(w.x, w.z))
	return rect

## Verdadeiro se o ponto (no chão) está dentro da pegada de alguma boca de túnel aumentada de "margin".
static func in_any_tunnel(pos: Vector3, margin: float) -> bool:
	for t in TUNNELS:
		if in_footprint(tunnel_footprint(t), pos, margin):
			return true
	return false
