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

## Um obstáculo por linha. "size" é a pegada no chão: x/z para caixa; size.x é o diâmetro para cilindro.
## "model" vazio = caixa cinza provisória do tamanho da colisão.
const OBSTACLES: Array[Dictionary] = [
	{"id": "carro", "model": "", "pos": Vector3(5, 0, -18), "rot_y": 20.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(4.4, 0, 2.0)},
	{"id": "barris", "model": "", "pos": Vector3(18, 0, 5), "rot_y": 0.0, "scale": 1.0, "height": "low", "shape": "cylinder", "size": Vector3(1.8, 0, 0)},
	{"id": "concreto", "model": "", "pos": Vector3(-5, 0, 18), "rot_y": 0.0, "scale": 1.0, "height": "tall", "shape": "box", "size": Vector3(3.0, 0, 1.0)},
	{"id": "pneus", "model": "", "pos": Vector3(-18, 0, -5), "rot_y": 0.0, "scale": 1.0, "height": "low", "shape": "cylinder", "size": Vector3(1.6, 0, 0)},
]

static func collision_height(o: Dictionary) -> float:
	return TALL_HEIGHT if o["height"] == "tall" else LOW_HEIGHT

## Raio do círculo que cobre a pegada (conservador, usado nas folgas).
static func footprint_radius(o: Dictionary) -> float:
	var s: Vector3 = o["size"]
	if o["shape"] == "cylinder":
		return s.x / 2.0
	return Vector2(s.x / 2.0, s.z / 2.0).length()

## Verdadeiro se o ponto (no chão) está dentro da pegada de algum obstáculo aumentada de "margin".
static func is_blocked(pos: Vector3, margin: float) -> bool:
	for o in OBSTACLES:
		var c: Vector3 = o["pos"]
		var s: Vector3 = o["size"]
		if o["shape"] == "cylinder":
			if Vector2(pos.x - c.x, pos.z - c.z).length() <= s.x / 2.0 + margin:
				return true
		else:
			var d := Vector2(pos.x - c.x, pos.z - c.z).rotated(deg_to_rad(o["rot_y"]))
			if absf(d.x) <= s.x / 2.0 + margin and absf(d.y) <= s.z / 2.0 + margin:
				return true
	return false
