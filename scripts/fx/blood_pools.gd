class_name BloodPools
extends MultiMeshInstance3D
## As manchas de sangue no chão: começam pequenas, se espalham, ficam molhadas e brilhando na luz e depois secam e
## escurecem. Todas são um MultiMesh só de quadrados deitados (uma chamada de desenho), com lugares fixos: cheio, a
## mais velha sai. O desenho vem de um atlas de altura feito aqui: o nível sobe com o tempo e a beirada avança.
## O quadrado é cortado (no máximo por duas retas) onde bateria em muro, obstáculo ou boca de túnel. Sem mancha,
## escondido; com todas secas, parado. O tempo lá fora não muda nada aqui.

const SHADER := preload("res://scripts/fx/blood_pools.gdshader")
const SLOTS := 160
const STRIDE := 20 # números por mancha no buffer: 12 do lugar, 4 do corte e 4 do estado
const LIFT := 0.008 # m acima do chão
const SPLASH_TIME := 0.35 # s para o respingo terminar de se espalhar
const START_LEVEL := 0.25 # o quanto já nasce espalhada
const WET_TIME := 12.0 # s molhada
const DRY_TIME := 25.0 # s até secar de todo
const EDGE := 0.2 # altura que ainda desenha com o nível cheio (abaixo disso é a beirada macia)
const PUSH := 0.03 # o meio da mancha fica pelo menos isto fora do que a corta
const TILES := 4 # desenhos de cada tipo: a fileira de cima é respingo, a de baixo é poça
const CELL := 192 # pontos por desenho
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))

var _stains: Array[Dictionary] = [] # da mais velha para a mais nova: a ordem em que são desenhadas
var _buffer := PackedFloat32Array()
var _clock := 0.0
var _until := 0.0
var _dirty := false
var _last_tile := [-1, -1]

static var _atlas: ImageTexture # feito uma vez só: sobrevive a recarregar a cena
static var _image: Image
static var _blockers: Array[Dictionary] = []

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("atlas", _atlas_texture())
	mat.set_shader_parameter("grid", Vector2(TILES, 2))
	mat.set_shader_parameter("edge", EDGE)
	mat.set_shader_parameter("wet_color", Color(0.31, 0.006, 0.014))
	mat.set_shader_parameter("thin_color", Color(0.45, 0.014, 0.022))
	mat.set_shader_parameter("dry_color", Color(0.23, 0.062, 0.042))
	mat.set_shader_parameter("wet_rough", 0.25)
	mat.set_shader_parameter("dry_rough", 0.9)
	mat.render_priority = -3 # rente ao chão: tudo o mais que é transparente passa por cima
	material_override = mat
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = SLOTS
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = BOUNDS
	clear()
	# ensaio debaixo do chão, para o primeiro tiro não engasgar
	add(Vector3.ZERO, 1.0, SPLASH_TIME, 0.0)
	_buffer[7] = WARM_AT.y
	_stains[0]["warm"] = true
	_until = WARM_TIME

## Uma mancha de lado `size` metros, que leva `seconds` para se espalhar: até 1 s é respingo, mais que isso é poça.
## `yaw` gira o desenho (o +X do respingo é para onde ele voou).
func add(pos: Vector3, size: float, seconds: float, yaw: float) -> void:
	if not _stains.is_empty() and _stains[0].has("warm"):
		clear()
	var kind := 1 if seconds > 1.0 else 0
	var tile := randi() % TILES
	if tile == _last_tile[kind]:
		tile = (tile + 1) % TILES # nenhuma igual à anterior
	_last_tile[kind] = tile
	tile += kind * TILES
	var fit := _fit(Vector3(pos.x, 0.0, pos.z), size, yaw)
	var at: Vector3 = fit["pos"]
	var cuts: Array = fit["cuts"]
	if _stains.size() >= SLOTS:
		_stains.pop_front()
		_buffer = _buffer.slice(STRIDE)
		_buffer.resize(SLOTS * STRIDE)
	var i := _stains.size()
	_stains.append({"pos": at, "size": size, "seconds": seconds, "yaw": yaw, "tile": tile, "cuts": cuts,
		"birth": _clock, "level": START_LEVEL, "dry": 0.0})
	var c := cos(yaw) * size
	var s := sin(yaw) * size
	var data := [c, 0.0, s, at.x, 0.0, 1.0, 0.0, LIFT, -s, 0.0, c, at.z,
		cuts[0].x, cuts[0].y, cuts[1].x, cuts[1].y, START_LEVEL, 0.0, float(tile), 0.0]
	for k in STRIDE:
		_buffer[i * STRIDE + k] = data[k]
	_until = _clock + DRY_TIME
	_dirty = true
	multimesh.visible_instance_count = _stains.size()
	visible = true
	set_process(true)

func clear() -> void:
	_stains.clear()
	_last_tile = [-1, -1]
	_buffer = PackedFloat32Array()
	_buffer.resize(SLOTS * STRIDE)
	multimesh.visible_instance_count = 0
	visible = false
	set_process(false)

func count() -> int:
	return _stains.size()

## {"pos", "size", "seconds", "yaw", "tile", "level", "dry", ...} da mancha i (0 = a mais velha).
func stain(i: int) -> Dictionary:
	return _stains[i]

## O que vai para a placa de vídeo (para os testes).
func data() -> PackedFloat32Array:
	return _buffer.duplicate()

## Que fração do quadrado a mancha i cobre agora (para os testes).
func area(i: int) -> float:
	var s := _stains[i]
	var cut := 1.0 - float(s["level"]) * (1.0 - EDGE)
	var corner := Vector2i(int(s["tile"]) % TILES, int(s["tile"]) / TILES) * CELL
	var hit := 0
	var total := 0
	for y in range(0, CELL, 2):
		for x in range(0, CELL, 2):
			hit += int(_image.get_pixel(corner.x + x, corner.y + y).r > cut)
			total += 1
	return float(hit) / total

## A mancha i ainda desenha neste ponto do chão? A mesma conta de corte do shader (para os testes).
func shows_at(i: int, world: Vector3) -> bool:
	var s := _stains[i]
	var v: Vector3 = (world - (s["pos"] as Vector3)).rotated(Vector3.UP, -float(s["yaw"])) / float(s["size"])
	var local := Vector2(v.x, v.z)
	if maxf(absf(local.x), absf(local.y)) > 0.5001:
		return false
	for cut: Vector2 in s["cuts"]:
		if cut != Vector2.ZERO and local.dot(cut) > cut.length_squared():
			return false
	return true

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_clock += delta
	if not _stains.is_empty() and _stains[0].has("warm"):
		if _clock >= _until:
			clear()
			return
	for i in _stains.size():
		var s := _stains[i]
		var age: float = _clock - s["birth"]
		var left := 1.0 - clampf(age / s["seconds"], 0.0, 1.0)
		var level := START_LEVEL + (1.0 - START_LEVEL) * (1.0 - left * left * left) # depressa no começo, devagar no fim
		var dry := smoothstep(WET_TIME, DRY_TIME, age)
		if level != s["level"] or dry != s["dry"]:
			s["level"] = level
			s["dry"] = dry
			_buffer[i * STRIDE + 16] = level
			_buffer[i * STRIDE + 17] = dry
			_dirty = true
	if _dirty:
		multimesh.buffer = _buffer
		_dirty = false
	elif _clock >= _until:
		set_process(false) # tudo seco: nada mais muda até a próxima

# ---------------- o corte ----------------

## Os muros, os obstáculos e as bocas de túnel, todos como caixas {"pos", "rot_y", "size"}.
static func _blocking() -> Array[Dictionary]:
	if not _blockers.is_empty():
		return _blockers
	var half := ArenaLayout.HALF_SIZE
	var thick := ArenaLayout.WALL_THICKNESS
	var out := half + thick / 2.0
	var long := (half + thick) * 2.0
	for wall in [[Vector3(0, 0, -out), Vector3(long, 0, thick)], [Vector3(0, 0, out), Vector3(long, 0, thick)],
			[Vector3(-out, 0, 0), Vector3(thick, 0, long)], [Vector3(out, 0, 0), Vector3(thick, 0, long)]]:
		_blockers.append({"pos": wall[0], "rot_y": 0.0, "size": wall[1]})
	for o in ArenaLayout.OBSTACLES:
		_blockers.append_array(ArenaLayout.boxes(o))
	for t in ArenaLayout.TUNNELS:
		_blockers.append(ArenaLayout.tunnel_footprint(t))
	return _blockers

## Tira o meio de dentro do que estiver ali e diz por onde cortar o quadrado: até duas retas, cada uma um vetor do
## meio da mancha até ela (no quadrado de lado 1, já girado; zero = sem corte).
static func _fit(pos: Vector3, size: float, yaw: float) -> Dictionary:
	var inside := ArenaLayout.HALF_SIZE - PUSH
	pos = Vector3(clampf(pos.x, -inside, inside), 0.0, clampf(pos.z, -inside, inside))
	for b in _blocking():
		var turn := deg_to_rad(b["rot_y"])
		var half := Vector2(b["size"].x, b["size"].z) / 2.0 + Vector2.ONE * PUSH
		var local := Vector2(pos.x - b["pos"].x, pos.z - b["pos"].z).rotated(turn)
		if absf(local.x) >= half.x or absf(local.y) >= half.y:
			continue
		if half.x - absf(local.x) < half.y - absf(local.y):
			local.x = half.x * (1.0 if local.x >= 0.0 else -1.0)
		else:
			local.y = half.y * (1.0 if local.y >= 0.0 else -1.0)
		var world := local.rotated(-turn)
		pos = Vector3(b["pos"].x + world.x, 0.0, b["pos"].z + world.y)
	var near: Array[Vector2] = []
	for b in _blocking():
		var turn := deg_to_rad(b["rot_y"])
		var half := Vector2(b["size"].x, b["size"].z) / 2.0
		var local := Vector2(pos.x - b["pos"].x, pos.z - b["pos"].z).rotated(turn)
		var to := (local.clamp(-half, half) - local).rotated(-turn) # do meio até o ponto mais perto da caixa
		if to.length() > 0.001 and to.length() < size * 0.71:
			near.append(to)
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	var cuts := [Vector2.ZERO, Vector2.ZERO]
	for i in mini(near.size(), 2):
		var v := Vector3(near[i].x, 0.0, near[i].y).rotated(Vector3.UP, -yaw) / size
		cuts[i] = Vector2(v.x, v.z)
	return {"pos": pos, "cuts": cuts}

# ---------------- os desenhos ----------------

static func _atlas_texture() -> ImageTexture:
	if _atlas != null:
		return _atlas
	var atlas := Image.create_empty(CELL * TILES, CELL * 2, false, Image.FORMAT_RGB8)
	for i in TILES * 2:
		atlas.blit_rect(_draw(i), Rect2i(0, 0, CELL, CELL), Vector2i(i % TILES, i / TILES) * CELL)
	_image = atlas.duplicate()
	atlas.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(atlas)
	return _atlas

## Um desenho: r = altura (o meio enche primeiro, as pontas por último), g e b = para que lado ela sobe.
static func _draw(index: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301 + index * 131
	var noise := FastNoiseLite.new()
	noise.seed = 40 + index
	noise.frequency = 1.0
	noise.fractal_octaves = 2
	var height := PackedFloat32Array()
	height.resize(CELL * CELL)
	# as contas são no quadrado de -1 a 1
	if index < TILES: # respingo: um miolo e gotas jogadas para +X, esticadas para longe
		_blob(height, noise, Vector2(-0.12, 0.0), Vector2(0.34, 0.29), 0.0, 1.0, 0.45)
		for i in 5:
			var at := Vector2(-0.12, 0.0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.18, 0.32)
			_blob(height, noise, at, Vector2.ONE * rng.randf_range(0.09, 0.17), 0.0, rng.randf_range(0.7, 0.9), 0.5)
		for i in 34:
			var angle := rng.randfn(0.0, 0.75) if i < 24 else rng.randf() * TAU
			var far := rng.randf_range(0.32, 0.9)
			var radius := 0.018 + 0.06 * pow(rng.randf(), 2.0) * (1.0 - far * 0.6)
			var at := Vector2(-0.12, 0.0) + Vector2.from_angle(angle) * far
			_blob(height, noise, at, Vector2(radius * rng.randf_range(1.2, 2.6), radius), angle, rng.randf_range(0.6, 0.95), 0.2)
	else: # poça: um miolo, línguas que avançam desiguais e poucos pingos em volta
		_blob(height, noise, Vector2.ZERO, Vector2(0.58, 0.5), rng.randf() * TAU, 1.0, 0.35)
		var turn := rng.randf() * TAU
		for i in 7:
			var angle := turn + i * TAU / 7.0 + rng.randf_range(-0.35, 0.35)
			var at := Vector2.from_angle(angle) * rng.randf_range(0.3, 0.52)
			_blob(height, noise, at, Vector2(rng.randf_range(0.22, 0.36), rng.randf_range(0.14, 0.24)), angle, rng.randf_range(0.55, 0.85), 0.35)
		for i in 9:
			var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.72, 0.9)
			_blob(height, noise, at, Vector2.ONE * rng.randf_range(0.02, 0.05), 0.0, rng.randf_range(0.45, 0.7), 0.2)
	for y in CELL:
		for x in CELL:
			var p := Vector2(x + 0.5, y + 0.5) / CELL * 2.0 - Vector2.ONE
			height[y * CELL + x] *= 1.0 - smoothstep(0.9, 0.98, maxf(absf(p.x), absf(p.y))) # nada encosta na borda
	var bytes := PackedByteArray()
	bytes.resize(CELL * CELL * 3)
	for y in CELL:
		for x in CELL:
			var i := y * CELL + x
			var slope := Vector2(
				height[y * CELL + mini(x + 3, CELL - 1)] - height[y * CELL + maxi(x - 3, 0)],
				height[mini(y + 3, CELL - 1) * CELL + x] - height[maxi(y - 3, 0) * CELL + x]).limit_length(0.08) / 0.08
			bytes[i * 3] = int(height[i] * 255.0)
			bytes[i * 3 + 1] = int((slope.x * 0.5 + 0.5) * 255.0)
			bytes[i * 3 + 2] = int((slope.y * 0.5 + 0.5) * 255.0)
	return Image.create_from_data(CELL, CELL, false, Image.FORMAT_RGB8, bytes)

## Uma mancha oval de beirada irregular: `peak` de altura no meio, EDGE na beirada e caindo a zero logo depois.
static func _blob(height: PackedFloat32Array, noise: FastNoiseLite, at: Vector2, radius: Vector2, angle: float, peak: float, rough: float) -> void:
	var reach := maxf(radius.x, radius.y) * (1.6 + rough)
	var lo := Vector2i(((at - Vector2.ONE * reach + Vector2.ONE) * CELL / 2.0).floor()).clampi(0, CELL - 1)
	var hi := Vector2i(((at + Vector2.ONE * reach + Vector2.ONE) * CELL / 2.0).ceil()).clampi(0, CELL - 1)
	var back := Vector2.from_angle(-angle)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x + 0.5, y + 0.5) / CELL * 2.0 - Vector2.ONE - at
			var d := Vector2(p.x * back.x - p.y * back.y, p.x * back.y + p.y * back.x) / radius
			var far := d.length() + (noise.get_noise_2d(x * 0.045, y * 0.045) * 0.7 + noise.get_noise_2d(x * 0.15, y * 0.15) * 0.25) * rough
			var value := minf(EDGE + (peak - EDGE) * (1.0 - far), peak)
			var i := y * CELL + x
			if value > height[i]:
				height[i] = value
