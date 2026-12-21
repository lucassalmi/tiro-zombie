class_name Fx
extends Node3D

var terrain := false
## Efeitos visuais: traçante, clarão do cano, sangue, poças, explosão.

const MAX_DECALS := 160
## O rastro de quem rasteja usa a própria fila: a cada segundo nascem várias manchas,
## e sem isso elas expulsariam as poças de morte e as marcas das granadas.
const MAX_TRAIL_DECALS := 48
const TRACER_POOL := 24
const MAX_TRACER_LIGHTS := 6

## Emitido quando faíscas de impacto nascem (usado pelos testes).
signal impact_spawned(pos: Vector3)

var _decals: Array[Node3D] = []
var _trail_decals: Array[Node3D] = []
var _blood_tex: Array[Texture2D] = []
var _scorch_tex: Texture2D
var _flash_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _fire_mat: StandardMaterial3D
var _smoke_mat: StandardMaterial3D
var _spark_mat: StandardMaterial3D
var _streak_mat: StandardMaterial3D
var _streak_ramp: Gradient
var _dust_mat: StandardMaterial3D
var _dust_ramp: Gradient
var _dust_grow: Curve
var _chip_mat: StandardMaterial3D
var _mist_mat: StandardMaterial3D
var _mist_ramp: Gradient
var _mist_grow: Curve
var _drop: SphereMesh
var _soft_tex: Texture2D
var _tracers: Array[Tracer] = []
var _tracer_next := 0

func _ready() -> void:
	for i in TRACER_POOL:
		var t := Tracer.new()
		add_child(t)
		_tracers.append(t)
	for i in 4:
		_blood_tex.append(_make_splat_texture(Color(0.42, 0.0, 0.02), i * 17 + 3, 9))
	_scorch_tex = _make_splat_texture(Color(0.02, 0.02, 0.02), 99, 5)
	_flash_mat = _unshaded(Color(1.0, 0.75, 0.3), 3.0)
	_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# sangue: líquido escuro e brilhante (nada de cubinhos: as gotas são esticadas na direção do voo)
	_blood_mat = StandardMaterial3D.new()
	_blood_mat.albedo_color = Color(0.36, 0.005, 0.02)
	_blood_mat.roughness = 0.12
	_blood_mat.metallic = 0.25
	_blood_mat.metallic_specular = 0.85
	_fire_mat = _unshaded(Color(1.0, 0.55, 0.15), 2.2)
	_fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.albedo_color = Color(0.18, 0.18, 0.2, 0.7)
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_smoke_mat.vertex_color_use_as_albedo = true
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
	_smoke_mat.albedo_texture = gt
	_soft_tex = gt
	_flash_mat.albedo_texture = gt
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat = _unshaded(Color(1.0, 0.8, 0.4), 6.0)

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

func _auto_free(n: Node, t: float) -> void:
	get_tree().create_timer(t, false).timeout.connect(n.queue_free)

# ---------- tiro ----------

func tracer(from: Vector3, to: Vector3, style: String, wall_normal := Vector3.ZERO, surface := "metal") -> void:
	var t := _free_tracer()
	var lit := 0
	for o in _tracers:
		if o != t and o.is_active() and o.has_light():
			lit += 1
	var cb := Callable()
	if wall_normal != Vector3.ZERO:
		cb = impact_sparks.bind(to, wall_normal, surface)
	t.launch(from, to, style, lit < MAX_TRACER_LIGHTS, cb)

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
	_streak_mat.albedo_color = Color(3.2, 2.2, 1.0)
	_streak_ramp = Gradient.new()
	_streak_ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_streak_ramp.colors = PackedColorArray([Color(1, 1, 0.9, 1), Color(1, 0.55, 0.15, 0.9), Color(0.6, 0.12, 0.0, 0.0)])

## Faíscas quando a bala bate em metal/parede: leque de riscos finos laranja + ponto quente branco no impacto (estilo do print do usuário).
func impact_sparks(pos: Vector3, normal: Vector3, surface := "metal") -> void:
	impact_spawned.emit(pos)
	if surface == "stone":
		_impact_stone(pos, normal)
		return
	_ensure_streak_mat()
	var sp := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.26, 0.012) # risco fino, comprido no eixo Y (que acompanha a direção)
	sp.mesh = bm
	sp.material_override = _streak_mat
	sp.color_ramp = _streak_ramp
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 22
	sp.lifetime = 0.32
	sp.lifetime_randomness = 0.4
	sp.direction = (normal + Vector3(0, 0.15, 0)).normalized()
	sp.spread = 70.0
	sp.initial_velocity_min = 3.5
	sp.initial_velocity_max = 10.0
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.3
	sp.gravity = Vector3(0, -9, 0)
	sp.particle_flag_align_y = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(sp)
	sp.emitting = true
	_auto_free(sp, 0.7)
	# ponto quente no impacto (brilho redondo que apaga rápido)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.34, 0.34)
	q.mesh = qm
	q.material_override = _flash_mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position = pos + normal * 0.05
	q.rotation.z = randf() * TAU
	_auto_free(q, 0.07)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 2.5
	l.omni_range = 2.0
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos + normal * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.06)
	tw.tween_callback(l.queue_free)

## Batida na parede de pedra: clarão quente, faíscas curtas, nuvem de poeira cinza e lascas marrons (estilo do print do usuário).
func _impact_stone(pos: Vector3, normal: Vector3) -> void:
	_ensure_streak_mat()
	var dir := (normal + Vector3(0, 0.1, 0)).normalized()
	# 1) faíscas curtas e finas
	var sp := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.010, 0.16, 0.010)
	sp.mesh = bm
	sp.material_override = _streak_mat
	sp.color_ramp = _streak_ramp
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 14
	sp.lifetime = 0.26
	sp.lifetime_randomness = 0.4
	sp.direction = dir
	sp.spread = 75.0
	sp.initial_velocity_min = 2.5
	sp.initial_velocity_max = 7.0
	sp.gravity = Vector3(0, -9, 0)
	sp.particle_flag_align_y = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos
	add_child(sp)
	sp.emitting = true
	_auto_free(sp, 0.6)
	# 2) poeira cinza que incha e some
	if _dust_mat == null:
		_dust_mat = StandardMaterial3D.new()
		_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_dust_mat.vertex_color_use_as_albedo = true
		_dust_mat.albedo_texture = _soft_tex
		_dust_mat.albedo_color = Color(0.62, 0.6, 0.57)
		_dust_ramp = Gradient.new()
		_dust_ramp.offsets = PackedFloat32Array([0.0, 1.0])
		_dust_ramp.colors = PackedColorArray([Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.0)])
		_dust_grow = Curve.new()
		_dust_grow.add_point(Vector2(0, 0.4))
		_dust_grow.add_point(Vector2(1, 1.6))
	var dust := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	dust.mesh = qm
	dust.material_override = _dust_mat
	dust.color_ramp = _dust_ramp
	dust.scale_amount_curve = _dust_grow
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = 5
	dust.lifetime = 0.55
	dust.lifetime_randomness = 0.3
	dust.direction = normal
	dust.spread = 50.0
	dust.initial_velocity_min = 0.3
	dust.initial_velocity_max = 1.1
	dust.gravity = Vector3(0, 0.3, 0)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position = pos + normal * 0.05
	add_child(dust)
	dust.emitting = true
	_auto_free(dust, 1.0)
	# 3) lascas de pedra marrons
	if _chip_mat == null:
		_chip_mat = StandardMaterial3D.new()
		_chip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_chip_mat.albedo_color = Color(0.55, 0.34, 0.24)
	var chips := CPUParticles3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.045, 0.032, 0.04)
	chips.mesh = cm
	chips.material_override = _chip_mat
	chips.one_shot = true
	chips.explosiveness = 1.0
	chips.amount = 20
	chips.lifetime = 0.55
	chips.lifetime_randomness = 0.3
	chips.direction = dir
	chips.spread = 65.0
	chips.initial_velocity_min = 1.2
	chips.initial_velocity_max = 4.5
	chips.gravity = Vector3(0, -11, 0)
	chips.angular_velocity_min = -540.0
	chips.angular_velocity_max = 540.0
	chips.scale_amount_min = 0.6
	chips.scale_amount_max = 1.4
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chips.position = pos
	add_child(chips)
	chips.emitting = true
	_auto_free(chips, 0.9)
	# clarão quente e luz curta
	var q := MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(0.4, 0.4)
	q.mesh = fm
	q.material_override = _flash_mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position = pos + normal * 0.05
	q.rotation.z = randf() * TAU
	_auto_free(q, 0.07)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 2.2
	l.omni_range = 2.0
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos + normal * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.06)
	tw.tween_callback(l.queue_free)

func muzzle_flash(t: Transform3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 3.5
	l.omni_range = 5.0
	add_child(l)
	l.global_position = t.origin
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32)
	q.mesh = qm
	q.material_override = _flash_mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position = t.origin
	q.rotation.z = randf() * TAU
	_auto_free(l, 0.05)
	_auto_free(q, 0.04)

# ---------- sangue ----------

## Malha de uma gota: esfera esticada no eixo Y. Com particle_flag_align_y o Y
## acompanha a direção do voo, então a gota vira um risco de líquido, não um cubo.
func _drop_mesh() -> SphereMesh:
	if _drop == null:
		_drop = SphereMesh.new()
		_drop.radius = 0.018
		_drop.height = 0.10
		_drop.radial_segments = 6
		_drop.rings = 3
	return _drop

## Respingo de sangue: gotas esticadas + um sopro de névoa vermelha + pingos no chão.
func blood_hit(pos: Vector3, dir: Vector3, amount := 14) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _drop_mesh()
	p.material_override = _blood_mat
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.75
	p.lifetime_randomness = 0.35
	p.direction = (dir + Vector3(0, 0.6, 0)).normalized()
	p.spread = 38.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -15, 0)
	p.damping_min = 0.6
	p.damping_max = 2.2
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.2
	p.particle_flag_align_y = true # a gota aponta para onde voa
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(p)
	p.emitting = true
	_auto_free(p, 1.2)
	_blood_mist(pos, dir, maxi(amount / 4, 2))
	if randf() < 0.55:
		blood_decal(pos + dir * randf_range(0.6, 1.6) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), randf_range(0.6, 1.2))

## Névoa vermelha do impacto: manchas redondas e macias que abrem e somem (o que tira o "quadrado" do respingo).
func _blood_mist(pos: Vector3, dir: Vector3, amount: int) -> void:
	if _mist_mat == null:
		_mist_mat = StandardMaterial3D.new()
		_mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mist_mat.vertex_color_use_as_albedo = true
		_mist_mat.albedo_texture = _soft_tex
		_mist_mat.albedo_color = Color(0.32, 0.01, 0.02)
		_mist_ramp = Gradient.new()
		_mist_ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		_mist_ramp.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
		_mist_grow = Curve.new()
		_mist_grow.add_point(Vector2(0, 0.45))
		_mist_grow.add_point(Vector2(1, 1.5))
	var m := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.4, 0.4)
	m.mesh = qm
	m.material_override = _mist_mat
	m.color_ramp = _mist_ramp
	m.scale_amount_curve = _mist_grow
	m.one_shot = true
	m.explosiveness = 1.0
	m.amount = amount
	m.lifetime = 0.42
	m.lifetime_randomness = 0.3
	m.direction = (dir + Vector3(0, 0.35, 0)).normalized()
	m.spread = 55.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 2.4
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.gravity = Vector3(0, -1.5, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	add_child(m)
	m.emitting = true
	_auto_free(m, 0.8)

## Jato de sangue de um corte grande (pescoço de quem perdeu a cabeça): sobe forte e cai.
func blood_gush(pos: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _drop_mesh()
	p.material_override = _blood_mat
	p.amount = 90
	p.lifetime = 0.9
	p.lifetime_randomness = 0.4
	p.explosiveness = 0.0 # jorra enquanto o corpo cai, em vez de um estouro só
	p.direction = (Vector3.UP * 1.6 + dir).normalized()
	p.spread = 24.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -15, 0)
	p.damping_min = 0.4
	p.damping_max = 1.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.35
	p.particle_flag_align_y = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	add_child(p)
	p.emitting = true
	var stop := get_tree().create_timer(1.1, false)
	stop.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false)
	_auto_free(p, 2.4)
	_blood_mist(pos, dir, 10)
	blood_decal(pos + dir * 0.5, randf_range(1.2, 1.8), 0.95)

func _decal_position(pos: Vector3) -> Vector3:
	if not terrain:
		return Vector3(pos.x, 0.0, pos.z)
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.35, pos + Vector3.DOWN * 4.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).get("position", pos)

func blood_decal(pos: Vector3, size := 1.0, alpha := 1.0, trail := false) -> void:
	var d := Decal.new()
	d.texture_albedo = _blood_tex[randi() % _blood_tex.size()]
	d.size = Vector3(size, 1.0, size)
	d.cull_mask = 1
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.modulate = Color(1, 1, 1, alpha)
	add_child(d)
	d.global_position = _decal_position(pos)
	d.rotation.y = randf() * TAU
	if trail:
		_push_into(_trail_decals, d, MAX_TRAIL_DECALS)
	else:
		_push_decal(d)

## Rastro de sangue de quem rasteja: mancha pequena e apagada no chão, com pingos.
func blood_trail(pos: Vector3, dir: Vector3) -> void:
	blood_decal(pos + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), randf_range(0.42, 0.72), randf_range(0.45, 0.8), true)
	if randf() < 0.35:
		var p := CPUParticles3D.new()
		p.mesh = _drop_mesh()
		p.material_override = _blood_mat
		p.particle_flag_align_y = true
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = 4
		p.lifetime = 0.45
		p.direction = (Vector3.UP - dir * 0.5).normalized()
		p.spread = 40.0
		p.initial_velocity_min = 0.4
		p.initial_velocity_max = 1.4
		p.gravity = Vector3(0, -12, 0)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = pos + Vector3(0, 0.1, 0)
		add_child(p)
		p.emitting = true
		_auto_free(p, 0.8)

func scorch(pos: Vector3) -> void:
	var d := Decal.new()
	d.texture_albedo = _scorch_tex
	d.size = Vector3(4.5, 1.0, 4.5)
	d.cull_mask = 1
	d.modulate = Color(1, 1, 1, 0.85)
	add_child(d)
	d.global_position = _decal_position(pos)
	d.rotation.y = randf() * TAU
	_push_decal(d)

func _push_decal(d: Node3D) -> void:
	_push_into(_decals, d, MAX_DECALS)

func _push_into(fila: Array[Node3D], d: Node3D, teto: int) -> void:
	fila.append(d)
	while fila.size() > teto:
		var old: Node3D = fila.pop_front()
		if is_instance_valid(old):
			old.queue_free()

# ---------- poeira ao nascer ----------

func dirt_burst(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	p.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.11, 0.1)
	p.material_override = m
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = 18
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -12, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.position = pos # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(p)
	p.emitting = true
	_auto_free(p, 1.3)

# ---------- explosão ----------

func explosion(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 10.0
	l.omni_range = 12.0
	add_child(l)
	l.global_position = pos + Vector3(0, 1.0, 0)
	var tl := l.create_tween()
	tl.tween_property(l, "light_energy", 0.0, 0.45)
	tl.tween_callback(l.queue_free)

	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ball.mesh = sm
	var fm: StandardMaterial3D = _fire_mat.duplicate()
	ball.material_override = fm
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = pos + Vector3(0, 0.5, 0)
	ball.scale = Vector3.ONE * 0.3
	var tb := ball.create_tween().set_parallel(true)
	tb.tween_property(ball, "scale", Vector3.ONE * 2.2, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tb.tween_property(fm, "albedo_color:a", 0.0, 0.28)
	tb.chain().tween_callback(ball.queue_free)

	var smoke := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.4, 1.4)
	smoke.mesh = qm
	smoke.material_override = _smoke_mat
	smoke.one_shot = true
	smoke.explosiveness = 0.85
	smoke.amount = 26
	smoke.lifetime = 2.2
	smoke.direction = Vector3.UP
	smoke.spread = 80.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 4.0
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.damping_min = 1.5
	smoke.damping_max = 2.5
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.2
	var grad := Gradient.new()
	grad.set_color(0, Color(0.25, 0.22, 0.2, 0.8))
	grad.set_color(1, Color(0.15, 0.15, 0.17, 0.0))
	smoke.color_ramp = grad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = pos + Vector3(0, 0.6, 0) # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(smoke)
	smoke.emitting = true
	_auto_free(smoke, 2.6)

	var sp := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 0.22)
	sp.mesh = bm
	sp.material_override = _spark_mat
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 40
	sp.lifetime = 0.7
	sp.direction = Vector3.UP
	sp.spread = 90.0
	sp.initial_velocity_min = 6.0
	sp.initial_velocity_max = 14.0
	sp.gravity = Vector3(0, -16, 0)
	sp.particle_flag_align_y = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos + Vector3(0, 0.3, 0) # a posição vai ANTES de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(sp)
	sp.emitting = true
	_auto_free(sp, 1.0)
	scorch(pos)
