class_name ArenaLighting
extends Node3D
## Luz da arena: noite fechada, lua com sombra, as luzes do meio, postes (um deles falha) e partículas leves.
## As cores e as energias vêm do mapa (ArenaLayout.ambience()); as constantes abaixo são o padrão.

const BACKGROUND := Color(0.02, 0.025, 0.035)
const AMBIENT_COLOR := Color(0.38, 0.44, 0.58)
const AMBIENT_ENERGY := 0.46
const GLOW_INTENSITY := 0.45
const GLOW_HDR_THRESHOLD := 1.2
const SSAO_RADIUS := 1.2
const SSAO_INTENSITY := 1.5
const MOON_COLOR := Color(0.62, 0.72, 0.95)
const MOON_ENERGY := 0.5
const MOON_ROTATION := Vector3(-58, -35, 0)
const MOON_SHADOW_DISTANCE := 45.0
const FOG_COLOR := Color(0.045, 0.060, 0.085) # azulado da noite
const FOG_DENSITY := 0.008
const LAMP_HEIGHT := 5.5
const LAMP_COLOR := Color(1.0, 0.62, 0.3)
const LAMP_ENERGY := 2.6
const LAMP_RANGE := 15.0
const LAMP_ATTENUATION := 1.2

# postes de luz (na linha do muro; o braço aponta para dentro)
const POST_LIGHT_COLOR := Color(1.0, 0.74, 0.42)
const POST_LIGHT_ENERGY := 4.5
const POST_LIGHT_RANGE := 16.0
const POST_LIGHT_ATTENUATION := 1.0
const POST_LIGHT_UP := 6.2 # altura da lâmpada no braço do poste
const POST_LIGHT_ARM := 2.5 # quanto a lâmpada fica à frente do poste (para dentro)
# luz que falha: fica normal por um tempo, então tem uma falha curta, de intensidade irregular
const FLICKER_GAP_MIN := 0.3
const FLICKER_GAP_MAX := 1.4
const FLICKER_BURST_MIN := 0.08
const FLICKER_BURST_MAX := 0.35
const FLICKER_LOW_MAX := 0.35 # na falha a energia cai para entre 0 e isto (fração da normal)
const FLICKER_BUZZ := 0.06 # zumbido leve de sempre (fração da energia)
const FLICKER_BUZZ_SPEED := 37.0

# partículas
const FIREFLY_PER_LIGHT := 8
const FIREFLY_AREA := Vector3(6.0, 1.0, 6.0) # meia-largura da caixa em volta de cada luz do meio
const FIREFLY_HEIGHT := 1.2
const FIREFLY_COLOR := Color(0.85, 1.0, 0.45)
const FIREFLY_SIZE := 0.09
const DUST_AMOUNT := 70
const DUST_AREA := Vector3(26.0, 1.5, 26.0)
const DUST_COLOR := Color(0.75, 0.78, 0.85, 0.35)
const DUST_SIZE := 0.05
const LEAF_AMOUNT := 14
const LEAF_COLOR := Color(0.30, 0.22, 0.10)
const LEAF_SIZE := 0.16
const LEAF_WIND := Vector3(1.6, 0.0, 0.5) # sem componente vertical: as folhas flutuam e atravessam a arena

var post_lights: Array[OmniLight3D] = []
var flicker_light: OmniLight3D
## Piscada dos postes quando um chefão chega perto (ver scripts/boss_lights.gd).
var boss_lights: BossLights
var _flicker_next := 0.0
var _flicker_end := 0.0
var _flicker_low := 1.0
var _clock := 0.0

## Lê um valor do mapa, caindo no padrão quando o mapa não diz nada.
func _amb(chave: String, padrao: Variant) -> Variant:
	return ArenaLayout.ambience().get(chave, padrao)

func build() -> void:
	var amb := ArenaLayout.ambience()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = amb.get("ceu", BACKGROUND)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb.get("ambiente_cor", AMBIENT_COLOR)
	env.ambient_light_energy = amb.get("ambiente_energia", AMBIENT_ENERGY)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = GLOW_INTENSITY
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = GLOW_HDR_THRESHOLD
	env.ssao_enabled = true
	env.ssao_radius = SSAO_RADIUS
	env.ssao_intensity = SSAO_INTENSITY
	env.fog_enabled = true
	env.fog_light_color = amb.get("nevoa_cor", FOG_COLOR)
	env.fog_density = amb.get("nevoa_densidade", FOG_DENSITY)
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = MOON_COLOR
	moon.light_energy = amb.get("lua_energia", MOON_ENERGY)
	moon.rotation_degrees = MOON_ROTATION
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = MOON_SHADOW_DISTANCE
	add_child(moon)

	var luzes := ArenaLayout.center_lights()
	for i in luzes.size():
		var p: Vector3 = luzes[i]
		var l := OmniLight3D.new()
		l.light_color = amb.get("lampada_cor", LAMP_COLOR)
		l.light_energy = amb.get("lampada_energia", LAMP_ENERGY)
		l.omni_range = amb.get("lampada_alcance", LAMP_RANGE)
		l.omni_attenuation = LAMP_ATTENUATION
		l.shadow_enabled = false
		l.position = p + Vector3(0, LAMP_HEIGHT, 0)
		l.name = "CenterLight%d" % i
		add_child(l)
	_build_post_lights()
	_build_particles()
	add_child(boss_lights)
	_flicker_next = randf_range(FLICKER_GAP_MIN, FLICKER_GAP_MAX)

func _build_post_lights() -> void:
	boss_lights = BossLights.new()
	boss_lights.name = "LuzesDoChefao"
	var postes := ArenaLayout.posts()
	for i in postes.size():
		var row: Dictionary = postes[i]
		var base: Vector3 = row["pos"]
		var yaw := deg_to_rad(row["rot_y"])
		var l := OmniLight3D.new()
		l.name = "PostLight%d" % i
		l.light_color = POST_LIGHT_COLOR
		l.light_energy = POST_LIGHT_ENERGY
		l.omni_range = POST_LIGHT_RANGE
		l.omni_attenuation = POST_LIGHT_ATTENUATION
		l.shadow_enabled = false
		l.position = base + Vector3(sin(yaw) * POST_LIGHT_ARM, POST_LIGHT_UP, cos(yaw) * POST_LIGHT_ARM)
		add_child(l)
		post_lights.append(l)
		if row.get("pisca", false):
			flicker_light = l # este poste já é ruim de fábrica: pisca sempre
		else:
			boss_lights.watch(l)

func _process(delta: float) -> void:
	if flicker_light == null:
		return
	_clock += delta
	var buzz := 1.0 + sin(_clock * FLICKER_BUZZ_SPEED) * FLICKER_BUZZ
	if _clock >= _flicker_next and _clock >= _flicker_end:
		_flicker_end = _clock + randf_range(FLICKER_BURST_MIN, FLICKER_BURST_MAX)
		_flicker_next = _flicker_end + randf_range(FLICKER_GAP_MIN, FLICKER_GAP_MAX)
		_flicker_low = randf_range(0.0, FLICKER_LOW_MAX)
	var factor := _flicker_low if _clock < _flicker_end else 1.0
	flicker_light.light_energy = POST_LIGHT_ENERGY * factor * buzz

func _particle_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _emitter(label: String, amount: int, lifetime: float, box: Vector3, size: float, color: Color, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = label
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _particle_material(color)
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.position = pos # antes de entrar na cena: senão as partículas nascem no centro do mapa
	add_child(p)
	return p

func _build_particles() -> void:
	# vaga-lumes em volta de cada luz do meio
	var luzes := ArenaLayout.center_lights()
	for i in luzes.size():
		var c: Vector3 = luzes[i]
		var f := _emitter("Fireflies%d" % i, FIREFLY_PER_LIGHT, 7.0, FIREFLY_AREA, FIREFLY_SIZE, FIREFLY_COLOR, c + Vector3(0, FIREFLY_HEIGHT, 0))
		f.initial_velocity_min = 0.1
		f.initial_velocity_max = 0.35
	# poeira no ar, subindo devagar
	var d := _emitter("Dust", DUST_AMOUNT, 10.0, DUST_AREA, DUST_SIZE, DUST_COLOR, Vector3(0, DUST_AREA.y, 0))
	d.initial_velocity_min = 0.02
	d.initial_velocity_max = 0.12
	if not ArenaLayout.has_vegetation():
		return # sem mato no mapa, sem folhas no vento
	# folhas levadas pelo vento, atravessando a arena devagar
	var lf := _emitter("Leaves", LEAF_AMOUNT, 22.0, Vector3(1.0, 0.6, ArenaLayout.HALF_SIZE), LEAF_SIZE, LEAF_COLOR, Vector3(-ArenaLayout.HALF_SIZE - 2.0, 1.2, 0))
	lf.direction = LEAF_WIND.normalized()
	lf.spread = 20.0
	lf.initial_velocity_min = LEAF_WIND.length()
	lf.initial_velocity_max = LEAF_WIND.length() * 1.3
