class_name Fx
extends Node3D
## Efeitos visuais: traçante, clarão do cano, sangue, poças, explosão.

const MAX_DECALS := 160 # manchas de sangue (BloodPools) e, à parte, queimaduras de granada
const TRACER_POOL := 24
const MAX_TRACER_LIGHTS := 6
const MUZZLE_TIME := 0.04 # s: um ou dois quadros
const SPARK_COLOR := Color(4.2, 2.8, 1.1) # acima de 1 para o brilho do jogo pegar
const HOT_SPOT_GLOW := 3.3 # o ponto quente do impacto
const HOT_SPOT_METAL := 0.38 # lado, em metros
const HOT_SPOT_STONE := 0.2
const STONE_LIGHT := Color(1.0, 0.95, 0.88) # no muro o clarão é quase branco, nada de laranja
# O que sai do muro: tons em volta da cor média dele (WallMaterial.MEAN), pintados com a hora do dia na batida
const CHIP_TONES: Array[float] = [0.6, 1.0, 1.35]
const GRAIN_TONES: Array[float] = [1.2, 1.4, 1.6]
const DUST_TONE := 1.5 # o pó de dentro do concreto é bem mais claro que a face suja: na cor do muro a nuvem sumia nele
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const WARM_TIME := 0.5
const POOL_MAX := 32 # de cada tipo de efeito guardado; acima disso o mais antigo é reaproveitado

## Emitido quando faíscas de impacto nascem (usado pelos testes).
signal impact_spawned(pos: Vector3)

var _decals: Array[Node3D] = []
var _scorch_tex: Texture2D
var blasts: BlastCloud # as explosões de granada
var fire: FireFx # o fogo do molotov
var burst: SporeBurstFx # o estouro do estourador
var casings: ShellCasings # os estojos vazios das armas
var smoke: GunSmoke # a fumacinha do cano
var marks: BulletMarks # as marcas de tiro no concreto e no metal
var pools: BloodPools # as manchas e poças de sangue no chão
var _muzzle_looks := {} # tipo de arma -> [malha, material]
var _flash_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _streak_mat: StandardMaterial3D
var _streak_ramp: Gradient
var _dust_mat: ShaderMaterial
var _dust_ramp: Gradient
var _dust_grow: Curve
var _chip_mat: ShaderMaterial
var _chip_ramp: Gradient
var _grain_ramp: Gradient
var _stone_flash_mat: StandardMaterial3D
var _soft_tex: Texture2D
static var _soft_shared: Texture2D
var _tracers: Array[Tracer] = []
var _tracer_next := 0
var _pools := {} # tipo -> Array de Kept
var _meshes := {} # tipo -> Mesh (uma para todos os efeitos daquele tipo)
var _dirt_mat: StandardMaterial3D

## Um efeito guardado: aceso enquanto left > 0, depois fica escondido até ser usado de novo.
class Kept:
	var node: Node3D
	var left := 0.0
	var life := 0.0
	var fade := 0.0 # luz que vai apagando: a energia do começo (0 = apaga de uma vez)
	var follow: Node3D # enquanto aceso, anda com este nó (só a posição)

func _ready() -> void:
	for i in TRACER_POOL:
		var t := Tracer.new()
		add_child(t)
		_tracers.append(t)
	_scorch_tex = _make_splat_texture(Color(0.02, 0.02, 0.02), 99, 5)
	_flash_mat = _unshaded(Color(1.0, 0.75, 0.3), HOT_SPOT_GLOW)
	_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_blood_mat = StandardMaterial3D.new()
	_blood_mat.albedo_color = Color(0.4, 0.008, 0.018)
	_blood_mat.roughness = 0.25
	_soft_tex = shared_soft_texture()
	_flash_mat.albedo_texture = _soft_tex
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stone_flash_mat = _flash_mat.duplicate()
	_stone_flash_mat.albedo_color = Color(1.0, 0.96, 0.9) * 1.6
	blasts = BlastCloud.new()
	blasts.name = "Blasts"
	add_child(blasts)
	fire = FireFx.new()
	fire.name = "Fire"
	add_child(fire)
	burst = SporeBurstFx.new()
	burst.name = "SporeBurst"
	add_child(burst)
	casings = ShellCasings.new()
	casings.name = "Casings"
	add_child(casings)
	smoke = GunSmoke.new()
	smoke.name = "GunSmoke"
	add_child(smoke)
	marks = BulletMarks.new()
	marks.name = "Marks"
	add_child(marks)
	pools = BloodPools.new()
	pools.name = "BloodPools"
	add_child(pools)
	for kind in MuzzleShapes.KINDS:
		_muzzle_looks[kind] = [MuzzleShapes.build(kind), MuzzleShapes.material(kind)]
		_take("muzzle_" + kind, _make_muzzle.bind(kind), WARM_AT, WARM_TIME) # ensaio debaixo do chão
	_stone_debris(WARM_AT, Vector3.UP) # o mesmo para o que sai do muro, para o primeiro tiro nele não engasgar

## A bolinha macia da fumaça (a poeira da terra que se abre usa a mesma).
func soft_texture() -> Texture2D:
	return _soft_tex

## A mesma bolinha, para quem não tem o Fx na mão (a névoa e os jatos do Rei dos Esporos). Uma só para o jogo todo.
static func shared_soft_texture() -> Texture2D:
	if _soft_shared == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_soft_shared = gt
	return _soft_shared

func _unshaded(c: Color, emission := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * emission
	m.albedo_color.a = c.a
	return m

func _make_splat_texture(c: Color, seed_v: int, blobs: int) -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(c.r, c.g, c.b, 0.0))
	var circles := []
	circles.append([Vector2(64, 64), rng.randf_range(22, 30)])
	for i in blobs:
		var a := rng.randf() * TAU
		var d := rng.randf_range(15, 48)
		circles.append([Vector2(64, 64) + Vector2(cos(a), sin(a)) * d, rng.randf_range(3, 12)])
	for y in size:
		for x in size:
			var p := Vector2(x, y)
			var best := 0.0
			for cc in circles:
				var dd: float = p.distance_to(cc[0]) / float(cc[1])
				best = max(best, clamp(1.6 - dd * 1.1, 0.0, 1.0))
			if best > 0.0:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, min(1.0, best) * 0.92))
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for kind: String in _pools:
		for k: Kept in _pools[kind]:
			if k.left <= 0.0:
				continue
			k.left -= delta
			if k.left <= 0.0:
				k.node.visible = false # parada e à vista, a partícula desenharia lixo no Vulkan
				continue
			if k.fade > 0.0:
				(k.node as OmniLight3D).light_energy = k.fade * k.left / k.life
	# duas vezes adiado: depois de o helicóptero andar e de a animação pôr a arma nas mãos do atirador
	_follow.call_deferred.call_deferred()

## O clarão e a luz vão para onde a boca está no quadro que vai ser desenhado.
func _follow() -> void:
	for kind: String in _pools:
		for k: Kept in _pools[kind]:
			if k.left > 0.0 and is_instance_valid(k.follow) and k.follow.is_inside_tree():
				k.node.position = k.follow.global_position

## Um efeito parado deste tipo (ou o mais antigo, ou um novo), já em pos, visível e marcado por life segundos.
func _take(kind: String, make: Callable, pos: Vector3, life: float) -> Kept:
	var pool: Array = _pools.get_or_add(kind, [])
	var pick: Kept = null
	for k: Kept in pool:
		if k.left <= 0.0:
			pick = k
			break
		if pool.size() >= POOL_MAX and (pick == null or k.left < pick.left):
			pick = k
	if pick == null:
		pick = Kept.new()
		pick.node = make.call()
		pick.node.position = pos # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
		add_child(pick.node)
		pool.append(pick)
	pick.node.position = pos
	pick.node.visible = true
	pick.left = life
	pick.life = life
	pick.follow = null
	return pick

func _light(kind: String, pos: Vector3, color: Color, energy: float, reach: float, life: float, fades: bool) -> Kept:
	var k := _take(kind, OmniLight3D.new, pos, life)
	var l := k.node as OmniLight3D
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	k.fade = energy if fades else 0.0
	return k

func _flash(kind: String, pos: Vector3, size: float, life: float, material: Material = null) -> void:
	var q := _take(kind, _make_flash.bind(size, material if material != null else _flash_mat), pos, life).node
	q.rotation.z = randf() * TAU

func _make_flash(size: float, material: Material) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	q.mesh = qm
	q.material_override = material
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return q

## Solta de novo um emissor guardado.
func _burst(kind: String, make: Callable, pos: Vector3, life: float, direction: Vector3) -> CPUParticles3D:
	var p := _take(kind, make, pos, life).node as CPUParticles3D
	p.direction = direction
	p.restart()
	p.emitting = true
	return p

## A base de todo emissor. A quantidade não muda depois: mudar mount refaz a memória e traz o defeito do Vulkan.
func _emitter(mesh_kind: String, size: Vector3, material: Material, amount: int, lifetime: float) -> CPUParticles3D:
	if not _meshes.has(mesh_kind):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[mesh_kind] = bm
	var p := CPUParticles3D.new()
	p.mesh = _meshes[mesh_kind]
	p.material_override = material
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p

# ---------- tiro ----------

## Com `muzzle` (o nó da boca), o começo do traço anda com ela no primeiro instante.
func tracer(from: Vector3, to: Vector3, style: String, wall_normal := Vector3.ZERO, surface := "metal", muzzle: Node3D = null) -> void:
	var t := _free_tracer()
	var lit := 0
	for o in _tracers:
		if o != t and o.is_active() and o.has_light():
			lit += 1
	var cb := Callable()
	if wall_normal != Vector3.ZERO:
		cb = impact_sparks.bind(to, wall_normal, surface, to - from)
	t.launch(from, to, style, lit < MAX_TRACER_LIGHTS, cb, muzzle)

## Pega um traço parado; se todos estiverem em uso, reaproveita o mais antigo.
func _free_tracer() -> Tracer:
	for i in _tracers.size():
		var t := _tracers[(_tracer_next + i) % _tracers.size()]
		if not t.is_active():
			_tracer_next = (_tracer_next + i + 1) % _tracers.size()
			return t
	var oldest := _tracers[_tracer_next]
	_tracer_next = (_tracer_next + 1) % _tracers.size()
	return oldest

func _ensure_streak_mat() -> void:
	if _streak_mat != null:
		return
	_streak_mat = StandardMaterial3D.new()
	_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_streak_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_streak_mat.vertex_color_use_as_albedo = true
	_streak_mat.albedo_color = SPARK_COLOR
	_streak_ramp = Gradient.new()
	_streak_ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_streak_ramp.colors = PackedColorArray([Color(1, 1, 0.9, 1), Color(1, 0.55, 0.15, 0.9), Color(0.6, 0.12, 0.0, 0.0)])

## Faíscas quando a bala bate em metal/parede: leque de riscos finos laranja + ponto quente branco no impacto (estilo do print do usuário).
func impact_sparks(pos: Vector3, normal: Vector3, surface := "metal", dir := Vector3.ZERO) -> void:
	impact_spawned.emit(pos)
	marks.ask(pos, normal, dir)
	if surface == "stone":
		_impact_stone(pos, normal)
		return
	_ensure_streak_mat()
	_burst("sparks_metal", _make_metal_sparks, pos, 0.7, (normal + Vector3(0, 0.15, 0)).normalized())
	# ponto quente no impacto (brilho redondo que apaga rápido)
	_flash("flash_metal", pos + normal * 0.05, HOT_SPOT_METAL, 0.07)
	_light("light_metal", pos + normal * 0.2, Color(1.0, 0.6, 0.25), 2.5, 2.0, 0.06, true)

func _make_metal_sparks() -> CPUParticles3D:
	var sp := _emitter("risco_metal", Vector3(0.012, 0.26, 0.012), _streak_mat, 22, 0.32) # risco fino, comprido no eixo Y (que acompanha a direção)
	sp.color_ramp = _streak_ramp
	sp.lifetime_randomness = 0.4
	sp.spread = 70.0
	sp.initial_velocity_min = 3.5
	sp.initial_velocity_max = 10.0
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.3
	sp.gravity = Vector3(0, -9, 0)
	sp.particle_flag_align_y = true
	return sp
## Batida no muro de concreto: ponto quente pequeno, grãos claros, nuvem de poeira e lascas, tudo da cor do muro.
func _impact_stone(pos: Vector3, normal: Vector3) -> void:
	_stone_debris(pos, normal)
	_flash("flash_stone", pos + normal * 0.05, HOT_SPOT_STONE, 0.05, _stone_flash_mat)
	_light("light_stone", pos + normal * 0.2, STONE_LIGHT, 1.0, 1.6, 0.05, true)

## Os três emissores da batida no muro (o `_ready` também os solta uma vez debaixo do chão).
func _stone_debris(pos: Vector3, normal: Vector3) -> void:
	var dir := (normal + Vector3(0, 0.1, 0)).normalized()
	var parts := [
		_burst("sparks_stone", _make_stone_grains, pos, 0.6, dir), # grãos finos e rápidos
		_burst("dust", _make_dust, pos + normal * 0.2, 1.4, dir), # poeira que incha e some
		_burst("chips", _make_chips, pos, 0.9, dir), # lascas
	]
	for p: CPUParticles3D in parts:
		p.set_instance_shader_parameter("wall_normal", normal) # recebem a luz como a face do muro
	for m: ShaderMaterial in [_chip_mat, _dust_mat]:
		m.set_shader_parameter("tint", WallMaterial.tint) # a mesma cor que multiplica o muro agora (de noite ele escurece)

func _make_stone_grains() -> CPUParticles3D:
	_ensure_chip_mat()
	var sp := _emitter("grao_pedra", Vector3(0.012, 0.07, 0.012), _chip_mat, 14, 0.26) # risco curto de pó grosso
	sp.color_initial_ramp = _grain_ramp
	sp.lifetime_randomness = 0.4
	sp.spread = 75.0
	sp.initial_velocity_min = 2.5
	sp.initial_velocity_max = 7.0
	sp.gravity = Vector3(0, -9, 0)
	sp.particle_flag_align_y = true
	return sp

## Lascas e grãos: recebem a luz da hora como o muro; a cor de cada um é sorteada entre os tons do concreto.
func _ensure_chip_mat() -> void:
	if _chip_mat != null:
		return
	_chip_mat = ShaderMaterial.new()
	_chip_mat.shader = preload("res://scripts/fx/wall_chips.gdshader")
	_chip_mat.set_shader_parameter("color", Color.WHITE)
	_chip_ramp = _tones(CHIP_TONES)
	_grain_ramp = _tones(GRAIN_TONES)

func _tones(shades: Array[float]) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray(shades.map(func(k: float) -> Color:
		var c := WallMaterial.MEAN
		return Color(c.r * k, c.g * k, c.b * k)))
	return g

func _make_dust() -> CPUParticles3D:
	if _dust_mat == null:
		_dust_mat = ShaderMaterial.new()
		_dust_mat.shader = preload("res://scripts/fx/wall_dust.gdshader")
		_dust_mat.set_shader_parameter("color", Color(WallMaterial.MEAN.r * DUST_TONE, WallMaterial.MEAN.g * DUST_TONE, WallMaterial.MEAN.b * DUST_TONE))
		_dust_mat.set_shader_parameter("soft_tex", _soft_tex)
		_dust_ramp = Gradient.new()
		_dust_ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_dust_ramp.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
		_dust_grow = Curve.new()
		_dust_grow.add_point(Vector2(0, 0.45))
		_dust_grow.add_point(Vector2(1, 1.7))
		var qm := QuadMesh.new()
		qm.size = Vector2(0.75, 0.75)
		_meshes["poeira"] = qm
	var dust := _emitter("poeira", Vector3.ONE, _dust_mat, 11, 0.95)
	dust.color_ramp = _dust_ramp
	dust.scale_amount_curve = _dust_grow
	dust.lifetime_randomness = 0.3
	dust.spread = 55.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 2.4
	dust.damping_min = 1.5
	dust.damping_max = 2.5
	dust.gravity = Vector3(0, 0.3, 0)
	return dust

func _make_chips() -> CPUParticles3D:
	_ensure_chip_mat()
	if not _meshes.has("lasca"):
		_meshes["lasca"] = _shard_mesh()
	var chips := _emitter("lasca", Vector3.ONE, _chip_mat, 28, 0.7)
	chips.set_instance_shader_parameter("shard", 1.0)
	chips.color_initial_ramp = _chip_ramp
	chips.lifetime_randomness = 0.3
	chips.spread = 65.0
	chips.initial_velocity_min = 1.2
	chips.initial_velocity_max = 4.5
	chips.gravity = Vector3(0, -11, 0)
	chips.scale_amount_min = 0.65
	chips.scale_amount_max = 1.35
	return chips

## Um caco de concreto: oito faces tortas e chatas, nenhuma paralela à outra (o wall_chips.gdshader ainda estica e
## gira cada um).
func _shard_mesh() -> ArrayMesh:
	var x: Array[Vector3] = [Vector3(0.038, 0.006, 0.004), Vector3(-0.026, 0.014, -0.006)]
	var y: Array[Vector3] = [Vector3(0.008, 0.044, -0.004), Vector3(-0.012, -0.032, 0.008)]
	var z: Array[Vector3] = [Vector3(0.002, -0.004, 0.024), Vector3(-0.008, 0.008, -0.014)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1) # faces chatas
	for i in 8:
		var face: Array[Vector3] = [x[i & 1], y[(i >> 1) & 1], z[(i >> 2) & 1]]
		if ((i & 1) + ((i >> 1) & 1) + ((i >> 2) & 1)) % 2 == 0:
			face = [face[0], face[2], face[1]] # a face de fora é a que se vê no sentido do relógio
		for v in face:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
## `t` é a boca do cano (-Z = para onde ele aponta); `kind` é o da arma ("pistol", "rifle" ou "shotgun").
## Com `muzzle`, o clarão e a luz andam com a boca enquanto acesos (o giro fica o do tiro) e a fumaça de depois
## da rajada sai dela e anda junto.
func muzzle_flash(t: Transform3D, kind: String, muzzle: Node3D = null) -> void:
	_light("light_muzzle", t.origin, Color(1.0, 0.7, 0.35), 3.5, 5.0, 0.05, false).follow = muzzle
	var k := _take("muzzle_" + kind, _make_muzzle.bind(kind), t.origin, MUZZLE_TIME)
	k.follow = muzzle
	var flash := k.node as Node3D
	var roll := Basis(Vector3.BACK, randf_range(-0.35, 0.35)) # cada tiro sai um pouco diferente
	flash.transform = Transform3D(t.basis.orthonormalized() * roll * Basis.from_scale(Vector3.ONE * randf_range(0.85, 1.15)), t.origin)
	smoke.shot(t, muzzle, kind)

func _make_muzzle(kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _muzzle_looks[kind][0]
	mi.material_override = _muzzle_looks[kind][1]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("muzzle", kind)
	return mi

# ---------- sangue ----------

func blood_hit(pos: Vector3, dir: Vector3, amount := 14) -> void:
	_burst("blood_%d" % amount, _make_blood.bind(amount), pos, 1.0, (dir + Vector3(0, 0.6, 0)).normalized())
	if randf() < 0.55:
		var at := pos + dir * randf_range(0.6, 1.6) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		pools.add(at, randf_range(0.6, 1.2), BloodPools.SPLASH_TIME, atan2(-dir.z, dir.x)) # o respingo aponta para onde voou

func _make_blood(amount: int) -> CPUParticles3D:
	if not _meshes.has("gota"):
		_meshes["gota"] = _drop_mesh()
	var p := _emitter("gota", Vector3.ONE, _blood_mat, amount, 0.6)
	p.explosiveness = 0.95
	p.spread = 35.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.particle_flag_align_y = true # a ponta fica para trás: a gota estica na direção do voo
	return p

## Uma gota de 12 cm: cabeça redonda na frente (+Y, que acompanha o voo) e cauda afinando atrás.
func _drop_mesh() -> ArrayMesh:
	var rings := [[0.035, 0.0], [0.028, 0.015], [0.008, 0.021], [-0.022, 0.012], [-0.085, 0.0]] # [altura, raio]
	var sides := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in rings:
		for k in sides:
			var a := k * TAU / sides
			st.add_vertex(Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[1]))
	for r in rings.size() - 1:
		for k in sides:
			var top := r * sides + k
			var next := r * sides + (k + 1) % sides
			for i in [top, next + sides, next, top, top + sides, next + sides]:
				st.add_index(i)
	st.generate_normals()
	return st.commit()

## Um respingo no chão.
func blood_decal(pos: Vector3, size := 1.0) -> void:
	pools.add(pos, size, BloodPools.SPLASH_TIME, randf() * TAU)

## A poça que cresce devagar debaixo do corpo, em `seconds` segundos.
func blood_pool(pos: Vector3, size: float, seconds: float) -> void:
	pools.add(pos, size, seconds, randf() * TAU)

func scorch(pos: Vector3, size := 4.5) -> void:
	var d: Decal
	# com o limite cheio, a mais velha muda de lugar em vez de ser apagada e criada de novo
	if _decals.size() >= MAX_DECALS:
		d = _decals.pop_front() as Decal
	else:
		d = Decal.new()
		d.cull_mask = 1
		add_child(d)
	d.texture_albedo = _scorch_tex
	d.size = Vector3(size, 1.0, size)
	d.modulate = Color(1, 1, 1, 0.85)
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.global_position = Vector3(pos.x, 0.0, pos.z)
	d.rotation.y = randf() * TAU
	_decals.append(d)
# ---------- poeira ao nascer ----------

func dirt_burst(pos: Vector3) -> void:
	_burst("dirt", _make_dirt, pos, 1.3, Vector3.UP)

func _make_dirt() -> CPUParticles3D:
	if _dirt_mat == null:
		_dirt_mat = StandardMaterial3D.new()
		_dirt_mat.albedo_color = Color(0.12, 0.11, 0.1)
	var p := _emitter("terra", Vector3(0.09, 0.09, 0.09), _dirt_mat, 18, 0.9)
	p.explosiveness = 0.7
	p.spread = 50.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -12, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	return p
# ---------- explosão ----------

## Fogo, fumaça, clarão e faíscas saem da nuvem das explosões; no chão fica a mancha.
func explosion(pos: Vector3) -> void:
	blasts.spawn(pos)
	scorch(pos)
