class_name FireFx
extends Node3D
## O fogo do molotov: até 3 poças e 16 corpos pegando fogo num desenho só (um MultiMesh), com uma luz sem sombra
## por poça. Sem fogo nada é desenhado; o relógio é do jogo, então congela na pausa.

const SHADER := preload("res://scripts/fx/fire_fx.gdshader")
const GROUND_SHADER := preload("res://scripts/fx/fire_ground.gdshader")

const MAX_POOLS := 3
const MAX_BODIES := 16
const SMOKE := 0 # os números são os `tipo` do shader; a ordem em POOL_PARTS é a de desenho
const FLAME := 1
const BODY := 2
const SHARD := 3
const EMBER := 4
const FLASH := 5
const POOL_PARTS := [[SMOKE, 16], [FLAME, 130], [SHARD, 14], [EMBER, 36], [FLASH, 1]]
const PER_POOL := 197 # a soma
const CLUSTERS := 24 # moitas de labaredas
const BODY_FLAMES := 9
const SPREAD_TIME := 0.35 # o fogo corre do meio para a beira
const FREE := -10000.0
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const WARM_TIME := 0.5
const LIGHT_ENERGY := 2.6
const LIGHT_COLOR := Color(1.0, 0.52, 0.16)
## Onde as labaredas grudam no corpo (no espaço dele).
const ON_BODY := [Vector3(0.14, 1.25, 0.12), Vector3(-0.15, 1.05, -0.10), Vector3(0.02, 1.45, -0.12), Vector3(-0.08, 1.60, 0.10),
	Vector3(0.20, 0.95, -0.08), Vector3(-0.20, 1.30, 0.05), Vector3(0.10, 0.65, 0.10), Vector3(-0.11, 0.45, -0.08), Vector3(0.0, 1.15, 0.20)]

var loop: AudioStream ## o fogo queimando (quando houver a gravação)

var slot_pos := PackedVector3Array()
var slot_birth := PackedFloat32Array()
var slot_end := PackedFloat32Array()
var ground_data: Array[Color] = [] ## o que cada quadrado do chão recebeu (sem janela o MultiMesh não devolve)

var _clock := 0.0
var _latest := -1
var _warm_slot := -1
var _spots: Array[PackedVector3Array] = []
var _bodies: Array = []
var _mm: MultiMesh
var _cloud: MultiMeshInstance3D
var _ground: MultiMeshInstance3D
var _ground_mat: ShaderMaterial
var _mat: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _players: Array[AudioStreamPlayer3D] = []

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("u_noise", BlastCloud._noise())
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.mesh = quad
	_mm.instance_count = MAX_POOLS * PER_POOL + MAX_BODIES * BODY_FLAMES
	for i in _mm.instance_count:
		_hide(i)
	_cloud = MultiMeshInstance3D.new()
	_cloud.name = "Cloud"
	_cloud.multimesh = _mm
	_cloud.material_override = _mat
	_cloud.layers = 2 # fora da camada 1: a marca de queimado no chão escurecia o meio das chamas
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_cloud.visible = false
	add_child(_cloud)
	_build_ground()
	for i in MAX_POOLS:
		var l := OmniLight3D.new()
		l.light_color = LIGHT_COLOR
		l.omni_range = 8.0
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)
		var s := AudioStreamPlayer3D.new()
		s.unit_size = 6.0
		s.max_distance = 28.0
		add_child(s)
		_players.append(s)
		_spots.append(PackedVector3Array())
	slot_pos.resize(MAX_POOLS)
	slot_birth.resize(MAX_POOLS)
	slot_birth.fill(FREE)
	slot_end.resize(MAX_POOLS)
	_bodies.resize(MAX_BODIES)
	# ensaio escondido debaixo do chão: sem ele o primeiro molotov travava a tela
	_warm_slot = _take_slot()
	_fill(_warm_slot, WARM_AT, 3.0, WARM_TIME)

## Uma textura de ruído sem emenda (macia, ou em células para as rachaduras).
static func _noise_texture(cells: bool) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 1234
	if cells:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.cellular_jitter = 1.0
	else:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 3
	n.frequency = 1.0 / (28.0 if cells else 32.0)
	var img := n.get_seamless_image(256, 256)
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## O chão queimado: um quadrado por vaga, que o shader recorta nas bocas de túnel e no muro.
func _build_ground() -> void:
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = GROUND_SHADER
	_ground_mat.render_priority = -1 # antes das chamas
	_ground_mat.set_shader_parameter("u_noise", _noise_texture(false))
	_ground_mat.set_shader_parameter("u_cell", _noise_texture(true))
	var holes: Array[Vector4] = []
	for t in ArenaLayout.TUNNELS:
		var rc := ArenaLayout.tunnel_hole_rect(t)
		holes.append(Vector4(rc.position.x, rc.position.y, rc.end.x, rc.end.y))
	_ground_mat.set_shader_parameter("u_holes", holes)
	_ground_mat.set_shader_parameter("u_edge", ArenaLayout.HALF_SIZE - 0.1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	mm.mesh = plane
	mm.instance_count = MAX_POOLS
	_ground = MultiMeshInstance3D.new()
	_ground.name = "Ground"
	_ground.multimesh = mm
	_ground.material_override = _ground_mat
	_ground.layers = 2
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_ground.visible = false
	add_child(_ground)
	ground_data.resize(MAX_POOLS)
	for slot in MAX_POOLS:
		_set_ground(slot, Vector3.ZERO, Color(FREE, FREE, 0.0, 0.0))

func _set_ground(slot: int, pos: Vector3, data: Color) -> void:
	var span := (data.a + 0.6) * 2.0
	ground_data[slot] = data
	_ground.multimesh.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3(span, 1.0, span)), pos + Vector3(0.0, 0.025, 0.0)))
	_ground.multimesh.set_instance_custom_data(slot, data)

## Abre o fogo no chão: `radius` metros por `life` segundos.
func add_pool(pos: Vector3, radius: float, life: float) -> void:
	var slot := _take_slot()
	if slot == _warm_slot:
		_warm_slot = -1
	_latest = slot
	_fill(slot, pos, radius, life)
	_lights[slot].position = pos + Vector3(0.0, 0.9, 0.0)
	_lights[slot].light_energy = LIGHT_ENERGY * 2.0
	_lights[slot].visible = true
	if loop != null:
		if loop is AudioStreamOggVorbis:
			loop.loop = true
		_players[slot].stream = loop
		_players[slot].position = pos
		_players[slot].play()

## Apaga tudo (troca de fase, loja e cena final).
func clear() -> void:
	for slot in MAX_POOLS:
		if slot_birth[slot] != FREE and slot != _warm_slot:
			_free_slot(slot)
	for i in MAX_BODIES:
		_free_body(i)
	_refresh()

func active_pools() -> int:
	var n := 0
	for slot in MAX_POOLS:
		n += int(slot_birth[slot] != FREE and slot != _warm_slot)
	return n

func burning_bodies() -> int:
	return _bodies.size() - _bodies.count(null)

func clock() -> float:
	return _clock

func latest_slot() -> int:
	return _latest

## Onde nasceram as labaredas da poça `slot`.
func flame_spots(slot: int) -> PackedVector3Array:
	return _spots[slot]

func bounds() -> AABB:
	return _cloud.custom_aabb

func _hide(i: int) -> void:
	_mm.set_instance_custom_data(i, Color(FREE, 0.0, 0.0, FREE))

func _put(i: int, at: Vector3, kind: int, birth: float, death: float) -> void:
	_mm.set_instance_transform(i, Transform3D(Basis(), at))
	_mm.set_instance_custom_data(i, Color(birth, randf(), kind, death))

## A vaga livre; sem nenhuma, a mais antiga.
func _take_slot() -> int:
	var best := 0
	for slot in MAX_POOLS:
		if slot_birth[slot] == FREE:
			return slot
		if slot_birth[slot] < slot_birth[best]:
			best = slot
	return best

## Um ponto livre do chão a até `radius` do meio; Vector3.INF se cair sempre em peça, poço ou muro.
static func _free_spot(center: Vector3, radius: float, r: float, angle: float) -> Vector3:
	var edge := ArenaLayout.HALF_SIZE - 0.15
	for attempt in 6:
		var p := center + Vector3(cos(angle), 0.0, sin(angle)) * r
		if absf(p.x) < edge and absf(p.z) < edge and not ArenaLayout.is_blocked(p, 0.0):
			return p
		r = radius * sqrt(randf())
		angle = randf() * TAU
	return Vector3.INF

## Os centros das moitas, espalhados pela poça e só em chão livre.
static func _clumps(pos: Vector3, radius: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in CLUSTERS:
		var r := (radius - 0.3) * sqrt((i + 0.5) / float(CLUSTERS))
		var at := _free_spot(pos, radius - 0.3, r, i * 2.39996 + randf_range(-0.4, 0.4))
		if at != Vector3.INF:
			out.append(at)
	if out.is_empty():
		out.append(pos)
	return out

func _fill(slot: int, pos: Vector3, radius: float, life: float) -> void:
	var end := _clock + life
	slot_pos[slot] = pos
	slot_birth[slot] = _clock
	slot_end[slot] = end
	_set_ground(slot, pos, Color(_clock, end, randf(), radius))
	var spots := PackedVector3Array()
	var k := slot * PER_POOL
	var smoke_first := -1
	var clumps := _clumps(pos, radius)
	for part in POOL_PARTS:
		var kind: int = part[0]
		for i in part[1]:
			var at := pos
			var born := _clock
			match kind:
				FLAME:
					var around: Vector3 = clumps[i % clumps.size()]
					at = _free_spot(around, 0.3, randf() * 0.3, randf() * TAU)
					if at != Vector3.INF and Vector2(at.x - pos.x, at.z - pos.z).length() > radius:
						at = around
					if at != Vector3.INF:
						spots.append(at)
						born += SPREAD_TIME * Vector2(at.x - pos.x, at.z - pos.z).length() / radius
				SMOKE, EMBER:
					if kind == SMOKE and smoke_first < 0:
						smoke_first = k
					at = spots[randi() % spots.size()] if not spots.is_empty() else (_free_spot(pos, radius, radius * 0.5, randf() * TAU))
					born += SPREAD_TIME
			if at == Vector3.INF:
				_hide(k)
			else:
				_put(k, at, kind, born, end)
			k += 1
	# a fumaça vem antes das labaredas no desenho, mas nasce em cima delas
	for i in POOL_PARTS[0][1]:
		if not spots.is_empty():
			_put(smoke_first + i, spots[randi() % spots.size()], SMOKE, _clock, end)
	_spots[slot] = spots
	_refresh()

func _free_slot(slot: int) -> void:
	slot_birth[slot] = FREE
	if slot == _warm_slot:
		_warm_slot = -1
	for i in PER_POOL:
		_hide(slot * PER_POOL + i)
	_spots[slot] = PackedVector3Array()
	_lights[slot].visible = false
	_players[slot].stop()
	_set_ground(slot, Vector3.ZERO, Color(FREE, FREE, 0.0, 0.0))

func _free_body(i: int) -> void:
	if _bodies[i] == null:
		return
	_bodies[i] = null
	for j in BODY_FLAMES:
		_hide(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j)

## Quem pega e quem deixa de pegar fogo, e as labaredas indo junto com o corpo.
func _track_bodies() -> void:
	for i in MAX_BODIES:
		var z = _bodies[i]
		if z != null and (not is_instance_valid(z) or not z.is_in_group("zombies") or not z.on_fire()):
			_free_body(i)
	for z in get_tree().get_nodes_in_group("zombies"):
		if not z.on_fire() or _bodies.has(z):
			continue
		var i := _bodies.find(null)
		if i < 0:
			break
		_bodies[i] = z
		for j in BODY_FLAMES:
			_put(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j, z.global_position, BODY, _clock + j * 0.03, 1.0e9)
	for i in MAX_BODIES:
		if _bodies[i] == null:
			continue
		var z: Node3D = _bodies[i]
		for j in BODY_FLAMES:
			var at: Vector3 = z.global_position + (ON_BODY[j] as Vector3).rotated(Vector3.UP, z.rotation.y)
			_mm.set_instance_transform(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j, Transform3D(Basis(), at))

## A caixa de visão acompanha o que está aceso; sem nada, nem é desenhado.
func _refresh() -> void:
	var box := AABB()
	var any := false
	for slot in MAX_POOLS:
		if slot_birth[slot] == FREE:
			continue
		var mine := AABB(slot_pos[slot] - Vector3(5.0, 1.0, 5.0), Vector3(10.0, 7.0, 10.0))
		box = box.merge(mine) if any else mine
		any = true
	for z in _bodies:
		if z == null or not is_instance_valid(z):
			continue
		var mine := AABB((z as Node3D).global_position - Vector3(1.2, 0.5, 1.2), Vector3(2.4, 3.5, 2.4))
		box = box.merge(mine) if any else mine
		any = true
	if any:
		_cloud.custom_aabb = box
	_cloud.visible = any
	_ground.visible = active_pools() > 0 or _warm_slot >= 0
	if _ground.visible:
		_ground.custom_aabb = _cloud.custom_aabb

func _process(delta: float) -> void:
	_track_bodies()
	if active_pools() == 0 and _warm_slot < 0 and burning_bodies() == 0:
		if _cloud.visible:
			_refresh()
		return
	_clock += delta
	for slot in MAX_POOLS:
		if slot_birth[slot] == FREE:
			continue
		if _clock > slot_end[slot]:
			_free_slot(slot)
		elif _lights[slot].visible:
			var flicker := 1.0 + 0.16 * sin(_clock * 17.0 + slot) + 0.10 * sin(_clock * 29.0 + slot * 2.0)
			var burst := exp(-(_clock - slot_birth[slot]) / 0.12)
			_lights[slot].light_energy = LIGHT_ENERGY * (flicker + burst) * clampf(slot_end[slot] - _clock, 0.0, 1.0)
	_refresh()
	_mat.set_shader_parameter("u_now", _clock)
	_ground_mat.set_shader_parameter("u_now", _clock)
	var env := get_world_3d().environment # a luz da fase: a fumaça de noite é mais escura
	if env != null:
		var c := env.ambient_light_color * env.ambient_light_energy
		_mat.set_shader_parameter("u_ambient", Vector3(c.r, c.g, c.b))
