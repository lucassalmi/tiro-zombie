class_name GroundBreak
extends Node3D
## A terra se abrindo onde o boss nasce: racha, estoura em placas, vira uma cratera rasa e some no fim da
## fase. Tudo gerado na hora (diferente a cada vez), sem colisão, e do tamanho da altura do boss.

signal burst

const SLAB_RADIUS_PER_HEIGHT := 0.65
const CRACK_REACH_PER_HEIGHT := 1.3
const PIT_RADIUS_PER_SLAB := 0.65
const SLAB_COUNT_MIN := 7
const SLAB_COUNT_MAX := 9
const SLAB_THICKNESS := 0.12
const SLAB_TILT_MIN_DEG := 25.0
const SLAB_TILT_MAX_DEG := 55.0
const SETTLED_MAX_HEIGHT := 0.3
const CRACK_COUNT_MIN := 8
const CRACK_COUNT_MAX := 12
const CRACK_TEXTURE_SIZE := 512
const CRACK_TIME := 0.8
const BURST_TIME := 0.3
const CRATER_DELAY := 1.6
const CRATER_TIME := 0.8
const PIT_DEPTH_OPEN := 3.0
const PIT_DEPTH_CRATER := 0.3
const FADE_TIME := 2.0
const CHUNK_COUNT := 60
const DUST_COUNT := 90
const RUBBLE_COUNT := 46 # entulho que fica em volta do buraco
const SETTLE_KEEP := 0.6 # quanto do tombo a placa guarda na cratera

const REFERENCE_HEIGHT := 2.7 # os tamanhos das partículas foram afinados para o Abominação
const CRACKS_Y := 0.004 # camadas, de baixo para cima: rachaduras, buraco, placas
const PIT_Y := 0.006
const SLAB_TOP_Y := 0.012
const DUST_COLOR := Color(0.34, 0.40, 0.30, 0.65) # puxado para o verde: a luz da noite é arroxeada
const RUBBLE_COLOR := Color(0.19, 0.18, 0.16) # asfalto quebrado, mais claro que o de cima

var stage := "crack" # "crack" | "open" | "crater" | "fading"

var _main: Node
var _t := 0.0
var _size := 1.0 # altura / REFERENCE_HEIGHT
var _slab_radius := 0.0
var _depth := 0.0
var _slabs: Array[Dictionary] = []
var _rubble: Array[MeshInstance3D] = []
var _cracks: ShaderMaterial
var _pit: ShaderMaterial
var _pit_node: MeshInstance3D
var _seep: CPUParticles3D # poeira que sai das rachaduras antes do estouro
var _rng := RandomNumberGenerator.new()

## Ao abrir o jogo (fx.soft_texture é a bolinha da poeira).
static func prewarm(parent: Node3D, dust_texture: Texture2D) -> void:
	GroundBreakMaterials.prewarm(parent, dust_texture, DUST_COLOR)

## A parte pesada (as rachaduras, pixel por pixel), que pode ser feita antes numa thread para a tela não travar.
static func prepare(height: float, rng_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var reach := CRACK_REACH_PER_HEIGHT * height
	var paths := GroundBreakShapes.crack_paths(reach, SLAB_RADIUS_PER_HEIGHT * height * 0.7, rng.randi_range(CRACK_COUNT_MIN, CRACK_COUNT_MAX), rng)
	return {"paths": paths, "images": GroundBreakShapes.crack_images(paths, reach, CRACK_TEXTURE_SIZE)}

## Para a thread: guarda o resultado num dicionário de quem chamou.
static func prepare_into(out: Dictionary, height: float, rng_seed: int) -> void:
	out.merge(prepare(height, rng_seed))

func start(p_main: Node, center: Vector3, height: float, rng_seed: int, prepared := {}) -> void:
	_main = p_main
	_rng.seed = rng_seed
	_size = height / REFERENCE_HEIGHT
	_slab_radius = SLAB_RADIUS_PER_HEIGHT * height
	global_position = Vector3(center.x, 0.0, center.z)
	var reach := CRACK_REACH_PER_HEIGHT * height
	if prepared.is_empty():
		prepared = prepare(height, rng_seed)
	var paths: Array[PackedVector2Array] = prepared["paths"]
	_build_cracks(GroundBreakShapes.textures_of(prepared["images"]), reach)
	_build_pit()
	_build_slabs()
	_build_rubble()
	_seep = _crack_dust(paths)
	_main.arena.vegetation.hide_grass_near(global_position, _slab_radius + 0.2)
	_main.sfx.play_at("ground_rumble", global_position, 2.0, 0.05)
	_main.shake(0.2)

func clear() -> void:
	if stage == "fading":
		return
	stage = "fading"
	_t = 0.0
	_seep.emitting = false
	for s in _slabs:
		s["faded_from"] = (s["node"] as Node3D).position.y

func slab_nodes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for s in _slabs:
		out.append(s["node"])
	return out

func pit_depth() -> float:
	return _depth

# ---------------- linha do tempo ----------------

func _process(delta: float) -> void:
	if _cracks == null:
		return
	_t += delta
	match stage:
		"crack":
			_cracks.set_shader_parameter("grow", _t / CRACK_TIME * 1.05)
			if _t >= CRACK_TIME - 0.001:
				_burst()
		"open":
			var since := _t - CRACK_TIME
			_pose_slabs(_ease_out_back(clampf(since / BURST_TIME, 0.0, 1.0)), 0.0)
			if since >= CRATER_DELAY:
				stage = "crater"
		"crater":
			var k := clampf((_t - CRACK_TIME - CRATER_DELAY) / CRATER_TIME, 0.0, 1.0)
			_set_depth(lerpf(PIT_DEPTH_OPEN, PIT_DEPTH_CRATER, k))
			_pose_slabs(1.0, smoothstep(0.0, 1.0, k))
		"fading":
			_tick_fade()

func _burst() -> void:
	stage = "open"
	_cracks.set_shader_parameter("grow", 1.05)
	_seep.emitting = false
	_pit_node.visible = true
	_set_depth(PIT_DEPTH_OPEN)
	_main.fx.pools.erase_near(global_position, _slab_radius) # o chão que sobe leva o sangue junto
	for s in _slabs:
		(s["node"] as Node3D).visible = true
	for rock in _rubble:
		rock.visible = true
	_throw_chunks()
	_throw_dust()
	_main.sfx.play_at("ground_burst", global_position, 4.0, 0.05)
	_main.shake(0.7)
	burst.emit()

func _tick_fade() -> void:
	var k := clampf(_t / FADE_TIME, 0.0, 1.0)
	_cracks.set_shader_parameter("fade", 1.0 - k)
	_pit.set_shader_parameter("fade", 1.0 - k)
	for s in _slabs:
		(s["node"] as Node3D).position.y = float(s["faded_from"]) - k * 0.5
	for rock in _rubble:
		rock.scale = Vector3.ONE * maxf(0.01, 1.0 - k)
	if k >= 1.0:
		_main.arena.vegetation.restore_grass()
		queue_free()

func _set_depth(d: float) -> void:
	_depth = d
	_pit.set_shader_parameter("depth", d)

## `raise` = quanto do tombo do estouro já aconteceu; `settle` = quanto já assentou na cratera.
func _pose_slabs(raise: float, settle: float) -> void:
	for s in _slabs:
		var angle: float = lerpf(s["tilt"] * raise, s["settled"], settle)
		var basis := Basis(s["axis"], angle)
		var pivot: Vector3 = s["pivot"]
		var at: Vector3 = pivot + basis * ((s["rest"] as Vector3) - pivot) + (s["out"] as Vector3) * 0.08 * raise
		(s["node"] as Node3D).transform = Transform3D(basis, at)

static func _ease_out_back(x: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)

# ---------------- montagem ----------------

func _build_cracks(textures: Array[ImageTexture], reach: float) -> void:
	_cracks = GroundBreakMaterials.cracks_material(textures)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	var mi := _flat_mesh(plane, _cracks, CRACKS_Y)
	mi.name = "Cracks"

func _build_pit() -> void:
	var radius := PIT_RADIUS_PER_SLAB * _slab_radius
	_pit = GroundBreakMaterials.pit_material(radius, _rng.randi())
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	_pit_node = _flat_mesh(plane, _pit, PIT_Y)
	_pit_node.visible = false

func _flat_mesh(mesh: Mesh, material: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## As placas começam no lugar (escondidas) e usam o próprio material do chão.
func _build_slabs() -> void:
	var count := _rng.randi_range(SLAB_COUNT_MIN, SLAB_COUNT_MAX)
	var polys := GroundBreakShapes.slab_polygons(_slab_radius, count, _rng, PIT_RADIUS_PER_SLAB * _slab_radius)
	for poly in polys:
		var mi := MeshInstance3D.new()
		mi.mesh = GroundBreakShapes.slab_mesh(poly, global_position, SLAB_THICKNESS)
		mi.material_override = _main.arena.ground.material
		mi.set_instance_shader_parameter("rest_xz", true)
		var mid := GroundBreakShapes.middle(poly)
		var out := mid.normalized() if mid.length() > 0.1 else Vector2.from_angle(_rng.randf() * TAU)
		var edge := 0.0
		var inner := 0.0
		for p in poly:
			edge = maxf(edge, p.dot(out))
		for p in poly:
			inner = maxf(inner, edge - p.dot(out))
		var d := Vector3(out.x, 0.0, out.y)
		var rest := Vector3(mid.x, SLAB_TOP_Y - SLAB_THICKNESS / 2.0, mid.y)
		var tilt := deg_to_rad(_rng.randf_range(SLAB_TILT_MIN_DEG, SLAB_TILT_MAX_DEG))
		var settled := minf(tilt * SETTLE_KEEP, asin(clampf((SETTLED_MAX_HEIGHT - 0.08) / maxf(inner, 0.01), 0.0, 1.0)))
		mi.position = rest
		mi.visible = false
		add_child(mi)
		_slabs.append({"node": mi, "rest": rest, "pivot": Vector3(d.x * edge, SLAB_TOP_Y, d.z * edge),
			"axis": Vector3.UP.cross(d).normalized(), "out": d, "tilt": tilt, "settled": settled, "faded_from": rest.y})

## Pedras paradas na borda do buraco e espalhadas em volta (só enfeite, sem colisão).
func _build_rubble() -> void:
	var meshes: Array[ArrayMesh] = [_rock_mesh(0.06 * _size), _rock_mesh(0.1 * _size), _rock_mesh(0.17 * _size)]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = RUBBLE_COLOR
	mat.roughness = 0.95
	var pit := PIT_RADIUS_PER_SLAB * _slab_radius
	for i in RUBBLE_COUNT:
		var rock := MeshInstance3D.new()
		rock.mesh = meshes[i % meshes.size()]
		rock.material_override = mat
		var spot := Vector2.from_angle(_rng.randf() * TAU) * lerpf(pit * 1.02, _slab_radius * 1.45, pow(_rng.randf(), 1.6))
		rock.position = Vector3(spot.x, 0.02 * _size, spot.y)
		rock.rotation = Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())
		rock.visible = false
		add_child(rock)
		_rubble.append(rock)

# ---------------- partículas ----------------

## Uma pedrinha de poucas faces, toda torta.
func _rock_mesh(size: float) -> ArrayMesh:
	var tips := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]
	for i in tips.size():
		tips[i] *= size * _rng.randf_range(0.5, 1.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [0, 1]:
		for y in [2, 3]:
			for z in [4, 5]:
				var a: Vector3 = tips[x]
				var b: Vector3 = tips[y]
				var c: Vector3 = tips[z]
				var normal := (b - a).cross(c - a).normalized()
				if normal.dot(a + b + c) < 0.0:
					normal = -normal
				GroundBreakShapes._face(st, [a, b, c], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], normal)
	return st.commit()

func _particles(amount: int, lifetime: float, explosiveness: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = explosiveness
	p.one_shot = true
	p.emitting = false
	p.visible = false # parada, desenha a memória velha da placa (Godot 4.7 no Vulkan): só aparece ao soltar
	p.direction = Vector3.UP
	add_child(p)
	return p

func _release(p: CPUParticles3D) -> void:
	p.visible = true
	p.emitting = true

func _curve(points: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 4.0
	for v in points:
		c.add_point(v)
	return c

func _throw_chunks() -> void:
	var p := _particles(CHUNK_COUNT, 1.3, 0.95)
	p.mesh = _rock_mesh(0.09 * _size)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.085, 0.085, 0.095)
	mat.roughness = 0.95
	p.material_override = mat
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = _slab_radius * 0.75
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.05
	p.spread = 40.0
	p.initial_velocity_min = 3.0 * sqrt(_size)
	p.initial_velocity_max = 6.5 * sqrt(_size)
	p.gravity = Vector3(0, -14, 0)
	p.particle_flag_rotate_y = true
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.8
	p.scale_amount_curve = _curve([Vector2(0, 1), Vector2(0.7, 1), Vector2(1, 0)])
	_release(p)

## Nuvem de pó iluminada pela cena: cresce e some devagar.
func _dust(amount: int, lifetime: float, explosiveness: float, quad: float) -> CPUParticles3D:
	var p := _particles(amount, lifetime, explosiveness)
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * quad
	mesh.material = GroundBreakMaterials.dust_material(_main.fx.soft_texture(), DUST_COLOR)
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	p.gravity = Vector3(0, 0.15, 0)
	p.scale_amount_curve = _curve([Vector2(0, 0.5), Vector2(1, 1.8)])
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	return p

func _throw_dust() -> void:
	var p := _dust(DUST_COUNT, 2.6, 0.8, 1.1 * _size)
	p.position.y = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = _slab_radius * 0.8
	p.spread = 80.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.8
	p.damping_min = 0.6
	p.damping_max = 1.2
	_release(p)

func _crack_dust(paths: Array[PackedVector2Array]) -> CPUParticles3D:
	var p := _dust(26, 0.9, 0.0, 0.25 * _size)
	p.one_shot = false
	var points := PackedVector3Array()
	for path in paths:
		for v in path:
			if v.length() < _slab_radius * 1.3:
				points.append(Vector3(v.x, 0.03, v.y))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = points
	p.spread = 25.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	_release(p)
	return p

func _exit_tree() -> void:
	# tirado na hora (troca de fase no meio): o mato volta
	if _main != null and is_instance_valid(_main) and _main.arena != null and is_instance_valid(_main.arena.vegetation):
		_main.arena.vegetation.restore_grass()
