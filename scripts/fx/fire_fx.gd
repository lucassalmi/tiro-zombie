class_name FireFx
extends Node3D
## O fogo do molotov: até 3 poças, cada uma com chão queimado, labaredas em partículas e uma luz sem sombra, e até
## 16 corpos pegando fogo. São 3 desenhos no total (chão, partículas e o MultiMesh de cacos, clarão e corpos). Sem fogo nada é desenhado; o relógio é do jogo, então congela na pausa.

const SHADER := preload("res://scripts/fx/fire_fx.gdshader")
const GROUND_SHADER := preload("res://scripts/fx/fire_ground.gdshader")
const PARTICLES_SHADER := preload("res://scripts/fx/fire_particles.gdshader")
const FLAMES_SHADER := preload("res://scripts/fx/fire_flames.gdshader")

const MAX_POOLS := 3
const MAX_BODIES := 16
const BODY := 2
const SHARD := 3
const FLASH := 5
const POOL_PARTS := [[SHARD, 14], [FLASH, 1]] # o que cada poça põe no MultiMesh (o resto são as partículas)
const PER_POOL := 15 # a soma
const SMOKES := 6 # partículas por poça
const FLAMES := 110
const EMBERS := 40
const SPOTS := 128 # pontos onde as labaredas nascem, por poça
const RIM_SPOTS := 32 # e os da beira
const BODY_FLAMES := 9
const BODY_FADE := 1.0 # quanto as labaredas duram depois que o corpo morre
const SPREAD_TIME := 0.35 # o fogo corre do meio para a beira
const FREE := -10000.0
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const WARM_TIME := 0.5
const LIGHT_ENERGY := 2.5
const LIGHT_COLOR := Color(1.0, 0.42, 0.11)
## Onde as labaredas grudam no corpo (no espaço dele).
const ON_BODY := [Vector3(0.14, 1.25, 0.12), Vector3(-0.15, 1.05, -0.10), Vector3(0.02, 1.45, -0.12), Vector3(-0.08, 1.60, 0.10),
	Vector3(0.20, 0.95, -0.08), Vector3(-0.20, 1.30, 0.05), Vector3(0.10, 0.65, 0.10), Vector3(-0.11, 0.45, -0.08), Vector3(0.0, 1.15, 0.20)]

const LOOP_DB := -4.0 # volume do fogo queimando

var loop: AudioStream ## o fogo queimando

var slot_pos := PackedVector3Array()
var slot_birth := PackedFloat32Array()
var slot_end := PackedFloat32Array()
var ground_data: Array[Color] = [] ## o que cada quadrado do chão recebeu (sem janela o MultiMesh não devolve)

var _clock := 0.0
var _latest := -1
var _pieces: Array[Dictionary] = [] # as caixas das peças ao alcance da poça que está nascendo
var _near_hole := false # há boca de túnel ou bloco provisório ao alcance
var _warm_slot := -1
var _spots: Array[PackedVector3Array] = []
var _bodies: Array = []
var _used: Array[bool] = [] # vaga ocupada (um nó já apagado parece null, então não dá para perguntar a ele)
var _born := PackedFloat32Array() # quando cada corpo pegou fogo
var _out := PackedFloat32Array() # quando as labaredas dele acabam (FREE = ainda queimando)
var _mm: MultiMesh
var _cloud: MultiMeshInstance3D
var _ground: MultiMeshInstance3D
var _ground_mat: ShaderMaterial
var _parts: GPUParticles3D
var _proc_mat: ShaderMaterial
var _draw_mat: ShaderMaterial
var _spot_img: Image
var _spot_tex: ImageTexture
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
	_build_particles()
	for i in MAX_POOLS:
		var l := OmniLight3D.new()
		l.light_color = LIGHT_COLOR
		l.omni_range = 6.0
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
	_used.resize(MAX_BODIES)
	_used.fill(false)
	_born.resize(MAX_BODIES)
	_out.resize(MAX_BODIES)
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

## Labaredas, fagulhas e fumaça das 3 poças num emissor só.
func _build_particles() -> void:
	_spot_img = Image.create(SPOTS + RIM_SPOTS, MAX_POOLS, false, Image.FORMAT_RGBAF)
	_spot_tex = ImageTexture.create_from_image(_spot_img)
	_proc_mat = ShaderMaterial.new()
	_proc_mat.shader = PARTICLES_SHADER
	for value in [["u_spots", _spot_tex], ["u_smoke", SMOKES], ["u_flame", FLAMES], ["u_ember", EMBERS],
			["u_clump_spots", SPOTS], ["u_rim_spots", RIM_SPOTS]]:
		_proc_mat.set_shader_parameter(value[0], value[1])
	_draw_mat = ShaderMaterial.new()
	_draw_mat.shader = FLAMES_SHADER
	_draw_mat.set_shader_parameter("u_noise", _noise_texture(false))
	_parts = GPUParticles3D.new()
	_parts.name = "Particles"
	_parts.amount = (SMOKES + FLAMES + EMBERS) * MAX_POOLS
	_parts.lifetime = 3600.0 # cada partícula se renova sozinha no shader
	_parts.explosiveness = 1.0
	_parts.fixed_fps = 0
	_parts.local_coords = true
	_parts.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	_parts.process_material = _proc_mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_parts.draw_pass_1 = quad
	_parts.material_override = _draw_mat
	_parts.layers = 2
	_parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # com sombra, emissor parado desenha borrão
	_parts.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_parts.visible = false
	add_child(_parts)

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
		_players[slot].volume_db = LOOP_DB
		_players[slot].play(randf() * loop.get_length()) # de um ponto qualquer: duas poças não estalam iguais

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
	return _used.count(true)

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
func _free_spot(center: Vector3, radius: float, r: float, angle: float) -> Vector3:
	var edge := ArenaLayout.HALF_SIZE - 0.15
	for attempt in 6:
		var p := center + Vector3(cos(angle), 0.0, sin(angle)) * r
		if absf(p.x) < edge and absf(p.z) < edge and not _covered(p):
			return p
		r = radius * sqrt(randf())
		angle = randf() * TAU
	return Vector3.INF

## Separa só o que pode cobrir um ponto desta poça: conferir a arena inteira a cada ponto dava um tranco.
func _look_around(pos: Vector3, reach: float) -> void:
	_pieces.clear()
	for o in ArenaLayout.OBSTACLES:
		for part in ArenaLayout.boxes(o):
			if ArenaLayout.in_footprint(part, pos, reach):
				_pieces.append(part)
	_near_hole = ArenaLayout.in_any_tunnel(pos, reach) or ArenaLayout.in_temp_block(pos, reach)

func _covered(at: Vector3) -> bool:
	for part in _pieces:
		if ArenaLayout.in_footprint(part, at, 0.0):
			return true
	return _near_hole and (ArenaLayout.in_any_tunnel(at, 0.0) or ArenaLayout.in_temp_block(at, 0.0))

## Onde as labaredas nascem: moitas grandes no meio, menores para fora, e foguinhos soltos perto da beira.
## O resto da poça fica no carvão. Nenhum ponto cai em peça, muro ou boca de túnel.
func _fill_spots(slot: int, pos: Vector3, radius: float) -> void:
	var clumps: Array = [] # [centro, tamanho, raio da moita, peso]
	_look_around(pos, radius + 0.5)
	var front := pos + Vector3(0.0, 0.0, radius * 0.12) # a labareda sobe na tela: a base vai um pouco para a câmera
	for i in 7:
		var r := radius * 0.7 * sqrt((i + 0.5) / 7.0)
		var at := _free_spot(front, radius * 0.7, r, i * 2.39996 + randf_range(-0.5, 0.5))
		if at != Vector3.INF:
			clumps.append([at, lerpf(0.65, 1.2, 1.0 - r / radius) * randf_range(0.75, 1.25), radius * 0.27, 8])
	for i in 4:
		var r := radius * randf_range(0.66, 0.86)
		var at := _free_spot(pos, radius * 0.86, r, i * TAU / 4.0 + randf_range(-0.35, 0.35))
		if at != Vector3.INF:
			clumps.append([at, randf_range(0.45, 0.75), radius * 0.07, 4])
	if clumps.is_empty():
		clumps.append([pos, 1.0, radius * 0.07, 1])
	var bag: Array[int] = []
	for i in clumps.size():
		for j in clumps[i][3]:
			bag.append(i)
	var spots := PackedVector3Array()
	for i in SPOTS:
		var cl: Array = clumps[bag[i % bag.size()]]
		var centre: Vector3 = cl[0]
		var at := _free_spot(centre, cl[2], cl[2] * sqrt(randf()), randf() * TAU)
		if at == Vector3.INF or Vector2(at.x - pos.x, at.z - pos.z).length() > radius:
			at = centre
		var off := Vector2(at.x - centre.x, at.z - centre.z).length() / maxf(cl[2], 0.01)
		_spot_img.set_pixel(i, slot, Color(at.x, at.z, cl[1] * lerpf(1.15, 0.7, clampf(off, 0.0, 1.0)), 1.0))
		spots.append(at)
	for i in RIM_SPOTS:
		var at := _free_spot(pos, radius, radius * randf_range(0.86, 1.0), (i + randf()) * TAU / RIM_SPOTS)
		if at == Vector3.INF:
			at = clumps[0][0]
		_spot_img.set_pixel(SPOTS + i, slot, Color(at.x, at.z, 0.5, 1.0))
	_spots[slot] = spots
	_spot_tex.update(_spot_img)

func _fill(slot: int, pos: Vector3, radius: float, life: float) -> void:
	var end := _clock + life
	slot_pos[slot] = pos
	slot_birth[slot] = _clock
	slot_end[slot] = end
	_set_ground(slot, pos, Color(_clock, end, randf(), radius))
	_fill_spots(slot, pos, radius)
	var k := slot * PER_POOL
	for part in POOL_PARTS:
		for i in part[1]:
			_put(k, pos, part[0], _clock, end)
			k += 1
	_push_pools()
	_refresh()

## Conta para o emissor onde está cada poça e até quando.
func _push_pools() -> void:
	var data: Array[Vector4] = []
	var radius: Array[float] = []
	var height: Array[float] = []
	for slot in MAX_POOLS:
		var used := slot_birth[slot] != FREE
		data.append(Vector4(slot_pos[slot].x, slot_pos[slot].z, slot_birth[slot] if used else 1.0e9, slot_end[slot] if used else 0.0))
		radius.append(ground_data[slot].a)
		height.append(slot_pos[slot].y)
	_proc_mat.set_shader_parameter("u_pool", data)
	_proc_mat.set_shader_parameter("u_radius", radius)
	_proc_mat.set_shader_parameter("u_pool_y", height)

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
	_push_pools()

func _free_body(i: int) -> void:
	if not _used[i]:
		return
	_used[i] = false
	_bodies[i] = null
	for j in BODY_FLAMES:
		_hide(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j)

## (Re)põe as labaredas de um corpo: nascem quando ele pegou fogo e somem em `_out`.
func _light_body(i: int, at: Vector3) -> void:
	var death := 1.0e9 if _out[i] == FREE else _out[i]
	for j in BODY_FLAMES:
		_put(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j, at, BODY, _born[i] + j * 0.03, death)

## Uma vaga para quem acabou de pegar fogo: livre, ou a de um corpo que já está apagando.
func _body_slot() -> int:
	var i := _used.find(false)
	if i >= 0:
		return i
	for k in MAX_BODIES:
		if _out[k] != FREE:
			return k
	return -1

## Quem pega e quem deixa de pegar fogo, e as labaredas indo junto com o corpo. Quem morre ou se apaga
## queima mais um instante; quem some do mundo leva o fogo junto.
func _track_bodies() -> void:
	for i in MAX_BODIES:
		if not _used[i]:
			continue
		if not is_instance_valid(_bodies[i]) or (_out[i] != FREE and _clock >= _out[i]):
			_free_body(i)
			continue
		var z: Node3D = _bodies[i]
		var burning: bool = z.is_in_group("zombies") and z.on_fire()
		if burning != (_out[i] == FREE):
			_out[i] = FREE if burning else _clock + BODY_FADE
			_light_body(i, z.global_position)
	for z in get_tree().get_nodes_in_group("zombies"):
		if not z.on_fire() or _bodies.has(z):
			continue
		var i := _body_slot()
		if i < 0:
			break
		_used[i] = true
		_bodies[i] = z
		_born[i] = _clock
		_out[i] = FREE
		_light_body(i, z.global_position)
	for i in MAX_BODIES:
		if not _used[i]:
			continue
		var z: Node3D = _bodies[i]
		# apagando, o corpo está caindo: as labaredas descem com ele
		var height := 1.0 if _out[i] == FREE else clampf((_out[i] - _clock) / BODY_FADE, 0.3, 1.0)
		for j in BODY_FLAMES:
			var on: Vector3 = (ON_BODY[j] as Vector3).rotated(Vector3.UP, z.rotation.y)
			on.y *= height
			_mm.set_instance_transform(MAX_POOLS * PER_POOL + i * BODY_FLAMES + j, Transform3D(Basis(), z.global_position + on))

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
	for i in MAX_BODIES:
		var z = _bodies[i]
		if not _used[i] or not is_instance_valid(z):
			continue
		var mine := AABB((z as Node3D).global_position - Vector3(1.2, 0.5, 1.2), Vector3(2.4, 3.5, 2.4))
		box = box.merge(mine) if any else mine
		any = true
	if any:
		_cloud.custom_aabb = box
	_cloud.visible = any
	_ground.visible = active_pools() > 0 or _warm_slot >= 0
	_parts.visible = _ground.visible
	if _ground.visible:
		_ground.custom_aabb = _cloud.custom_aabb
		_parts.visibility_aabb = _cloud.custom_aabb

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
			var left := clampf(slot_end[slot] - _clock, 0.0, 1.0) # no último segundo a luz e o som morrem juntos
			_players[slot].volume_db = LOOP_DB + linear_to_db(maxf(left, 0.001))
			var flicker := 1.0 + 0.16 * sin(_clock * 17.0 + slot) + 0.10 * sin(_clock * 29.0 + slot * 2.0)
			var burst := exp(-(_clock - slot_birth[slot]) / 0.12)
			_lights[slot].light_energy = LIGHT_ENERGY * (flicker + burst) * left
	_refresh()
	_mat.set_shader_parameter("u_now", _clock)
	_ground_mat.set_shader_parameter("u_now", _clock)
	_proc_mat.set_shader_parameter("u_now", _clock)
	_draw_mat.set_shader_parameter("u_now", _clock)
	var env := get_world_3d().environment # a luz da fase: a fumaça de noite é mais escura
	if env != null:
		var c := env.ambient_light_color * env.ambient_light_energy
		_mat.set_shader_parameter("u_ambient", Vector3(c.r, c.g, c.b))
		_draw_mat.set_shader_parameter("u_ambient", Vector3(c.r, c.g, c.b))
