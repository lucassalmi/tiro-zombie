class_name ArenaLayout
extends RefCounted
## Tabela da arena. As medidas do pátio (tamanho, muro, folgas) são iguais nos dois mapas;
## o que muda de um mapa para outro (peças, brechas, luzes, chão) vem do mapa escolhido.
## Os mapas ficam em map_base.gd e map_mercado.gd; aqui só se escolhe qual está valendo.

const HALF_SIZE := 28.0 # metade do lado do pátio quadrado (56 x 56 m)
const WALL_HEIGHT := 2.6
const WALL_THICKNESS := 0.8
const SPAWN_WALL_MARGIN := 2.5 # quem nasce fica pelo menos isso longe do muro
const GATE_DEPTH := 3.0 # quanto a brecha avança para dentro (limpa obstáculos e serve de corredor)

const TALL_HEIGHT := 2.2 # obstáculo alto: segura o tiro em pé (sai a 1,35 m)
const LOW_HEIGHT := 1.0 # obstáculo baixo: o tiro em pé passa por cima
const WALL_CLEARANCE := 3.0 # folga mínima entre obstáculo e muro / outro obstáculo
const LIGHT_CLEARANCE := 2.0 # folga mínima entre obstáculo e o chão de cada luz do alto
const SPAWN_OBSTACLE_MARGIN := 1.0 # ninguém nasce a menos disso de um obstáculo

## Vegetação (ArenaVegetation lê estes valores; só valem nos mapas com "vegetacao").
const GRASS_MAX_HEIGHT := 0.6 # mato dentro do pátio nunca passa disso (não esconde zumbi visto de cima)
const GRASS_INSTANCES := 2200 # quantos tufos de mato dentro do pátio
const GRASS_TUFT_MAX_HEIGHT := 0.45
const GRASS_COVER_TARGET := 0.18 # fração do chão coberta de mato (os testes aceitam uma faixa em volta)
const WALL_OVERGROWTH_SHARE := 0.5 # fração do comprimento de cada muro com plantas encostadas por dentro
const WALL_OVERGROWTH_PER_M := 2.0
const WALL_CLEARANCE_GRASS := 1.0
const GRASS_MODELS: Array[String] = [
	"res://assets/models/arena/Grass_Common_Short.gltf",
	"res://assets/models/arena/Grass_Wispy_Short.gltf",
	"res://assets/models/arena/Plant_1.gltf",
	"res://assets/models/arena/Plant_7.gltf",
	"res://assets/models/arena/Fern_1.gltf",
	"res://assets/models/arena/Clover_1.gltf",
]

## Mapas disponíveis, na ordem em que aparecem na tela de escolha.
const MAP_IDS: Array[String] = ["base", "mercado"]

static var _map: Dictionary = {}
## Só as peças com colisão, guardadas na troca de mapa: is_blocked() e o minimapa
## pedem essa lista milhares de vezes e filtrar tudo de novo a cada vez custa caro.
static var _obstacles: Array = []

## Escolhe o mapa que vai ser montado. Chamar antes de Arena.build().
static func use(id: String) -> void:
	if not MAP_IDS.has(id):
		push_warning("mapa desconhecido: %s (vai montar a base)" % id)
	_map = MapMercado.data() if id == "mercado" else MapBase.data()
	_obstacles = _map["pecas"].filter(func(p: Dictionary) -> bool: return p.get("colisao", "") != "")

static func map() -> Dictionary:
	if _map.is_empty():
		use("base")
	return _map

static func map_id() -> String:
	return map()["info"]["id"]

static func map_name() -> String:
	return map()["info"]["nome"]

## Nome curto, para caber no minimapa.
static func map_short() -> String:
	return map()["info"].get("curto", map_name())

## Dados de um mapa pelo id, sem trocar o mapa que está valendo (tela de escolha).
static func map_info(id: String) -> Dictionary:
	return (MapMercado.INFO if id == "mercado" else MapBase.INFO)

# ---------------- tabelas do mapa que está valendo ----------------

static func pieces() -> Array:
	return map()["pecas"]

static func scenery() -> Array:
	return map()["cenario"]

static func scenery_collision() -> Array:
	return map().get("colisao_cenario", [])

static func gates() -> Array:
	return map()["brechas"]

static func center_lights() -> Array:
	return map()["luzes"]

static func posts() -> Array:
	return map()["postes"]

static func grass_patches() -> Array:
	return map()["mato"]

static func ambience() -> Dictionary:
	return map()["ambiente"]

## Onde o soldado começa a partida.
static func spawn_point() -> Vector3:
	return map().get("nascimento", Vector3.ZERO)

static func ground_style() -> String:
	return map()["chao"]

static func has_vegetation() -> bool:
	return map()["vegetacao"]

## Só as peças que têm colisão (lista pronta, montada em use()).
static func obstacles() -> Array:
	if _map.is_empty():
		use("base")
	return _obstacles

# ---------------- contas ----------------

static func collision_height(o: Dictionary) -> float:
	return TALL_HEIGHT if o.get("colisao", "") == "alta" else LOW_HEIGHT

## Raio do círculo que cobre a pegada (conservador, usado nas folgas).
static func footprint_radius(o: Dictionary) -> float:
	var s: Vector3 = o.get("tamanho", Vector3.ZERO)
	if o.get("forma", "box") == "cilindro":
		return s.x / 2.0
	return Vector2(s.x / 2.0, s.z / 2.0).length()

## Verdadeiro se o ponto (no chão) está dentro da pegada de alguma peça com colisão.
static func is_blocked(pos: Vector3, margin: float) -> bool:
	for o in obstacles():
		if in_footprint(o, pos, margin):
			return true
	for r in scenery_collision():
		var c: Vector2 = r["pos"]
		var s: Vector2 = r["tamanho"]
		if absf(pos.x - c.x) <= s.x / 2.0 + margin and absf(pos.z - c.y) <= s.y / 2.0 + margin:
			return true
	return false

## Verdadeiro se o ponto está dentro da pegada desta peça aumentada de "margin".
static func in_footprint(o: Dictionary, pos: Vector3, margin: float) -> bool:
	var c: Vector3 = o["pos"]
	var s: Vector3 = o.get("tamanho", Vector3.ZERO)
	if o.get("forma", "box") == "cilindro":
		return Vector2(pos.x - c.x, pos.z - c.z).length() <= s.x / 2.0 + margin
	var d := Vector2(pos.x - c.x, pos.z - c.z).rotated(deg_to_rad(o["rot_y"]))
	return absf(d.x) <= s.x / 2.0 + margin and absf(d.y) <= s.z / 2.0 + margin

## Verdadeiro se o ponto (no chão) está dentro de alguma mancha de mato.
static func grass_cover(p: Vector3) -> bool:
	for g in grass_patches():
		if Vector2(p.x - g.x, p.z - g.y).length() <= g.z:
			return true
	return false

# ---------------- brechas do muro ----------------

## Direção para dentro do pátio, por lado do muro.
static func gate_inward(side: String) -> Vector3:
	match side:
		"norte":
			return Vector3(0, 0, 1)
		"sul":
			return Vector3(0, 0, -1)
		"oeste":
			return Vector3(1, 0, 0)
		_:
			return Vector3(-1, 0, 0)

## Ponto no chão, no meio da brecha (na linha do muro).
static func gate_point(g: Dictionary) -> Vector3:
	var onde: float = g["onde"]
	match g["lado"]:
		"norte":
			return Vector3(onde, 0, -HALF_SIZE)
		"sul":
			return Vector3(onde, 0, HALF_SIZE)
		"oeste":
			return Vector3(-HALF_SIZE, 0, onde)
		_:
			return Vector3(HALF_SIZE, 0, onde)

## Brechas em coordenadas do mundo: ponto, direção para dentro e largura.
static func gate_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g in gates():
		var dir := gate_inward(g["lado"])
		out.append({
			"pos": gate_point(g) + dir * (GATE_DEPTH * 0.4),
			"dir": dir,
			"largura": float(g["largura"]),
			"lado": g["lado"],
		})
	return out

## Verdadeiro se o retângulo (centro, tamanho em XZ) atrapalha a boca de alguma brecha.
## Serve para tirar da frente a colisão do cenário bem onde a horda entra.
static func blocks_gate(center: Vector2, size: Vector2) -> bool:
	for g in gates():
		var p := gate_point(g)
		var dir := gate_inward(g["lado"])
		var along := Vector2(dir.z, dir.x).abs() # eixo ao longo do muro
		var half_along := float(g["largura"]) * 0.5 + 1.0
		var half_deep := GATE_DEPTH + 1.0
		var gate_half := Vector2(
			half_along if along.x > 0.0 else half_deep,
			half_along if along.y > 0.0 else half_deep)
		var gate_center := Vector2(p.x, p.z) + Vector2(dir.x, dir.z) * (half_deep - 0.5)
		if absf(center.x - gate_center.x) <= gate_half.x + size.x / 2.0 \
				and absf(center.y - gate_center.y) <= gate_half.y + size.y / 2.0:
			return true
	return false
