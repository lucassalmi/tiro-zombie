class_name ArenaLighting
extends Node3D
## Luz da arena: céu e sol (a lua, de noite) da hora do dia (DayCycle), as 5 luzes laranja do meio,
## postes (um deles falha) e partículas leves.

const GLOW_INTENSITY := 0.45
const GLOW_HDR_THRESHOLD := 1.2
const SSAO_RADIUS := 1.2
const SSAO_INTENSITY := 1.5
const LAMP_OFF := 0.01 # abaixo disto a luz do meio some de vez
const FIREFLY_MIN_LAMPS := 0.5 # os vaga-lumes só aparecem com as luzes mais acesas que apagadas
const LAMP_HEIGHT := 5.5
const LAMP_COLOR := Color(1.0, 0.62, 0.3)
const LAMP_ENERGY := 1.6
const LAMP_RANGE := 11.0
const LAMP_ATTENUATION := 1.2
const SPORE_FOG_LENGTH := 40.0 # alcance da névoa em volume do Rei dos Esporos; a câmera fica a uns 17 m do soldado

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

# partículas (os vaga-lumes são insetos à parte: Fireflies)
const DUST_AMOUNT := 70
const DUST_AREA := Vector3(26.0, 1.5, 26.0)
const DUST_COLOR := Color(0.75, 0.78, 0.85, 0.35)
const DUST_SIZE := 0.06
const LEAF_AMOUNT := 14
const LEAF_COLOR := Color(0.30, 0.22, 0.10)
const LEAF_SIZE := 0.16
const LEAF_WIND := Vector3(1.6, 0.0, 0.5) # sem componente vertical: as folhas flutuam e atravessam a arena

var env: Environment
var sun: DirectionalLight3D
var center_lights: Array[OmniLight3D] = []
var post_lights: Array[OmniLight3D] = []
var flicker_light: OmniLight3D
var wall_material: StandardMaterial3D # a Arena entrega antes do build
var lamps := 1.0 # o quanto as luzes estão acesas agora (0 a 1)
var current: Dictionary # a hora que está na tela
var fireflies: Fireflies
var _from: Dictionary
var _to: Dictionary
var _change_t := 0.0
var _change_duration := 0.0 # 0 = sem troca de hora em andamento
var _flicker: LampFlicker
var _clock := 0.0 # só para o zumbido leve da luz que falha

func build() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_intensity = GLOW_INTENSITY
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = GLOW_HDR_THRESHOLD
	env.ssao_radius = SSAO_RADIUS
	env.ssao_intensity = SSAO_INTENSITY
	env.fog_enabled = true
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	apply_quality(GraphicsSettings.settings())

	for i in ArenaLayout.CENTER_LIGHTS.size():
		var p: Vector3 = ArenaLayout.CENTER_LIGHTS[i]
		var l := OmniLight3D.new()
		l.light_color = LAMP_COLOR
		l.omni_range = LAMP_RANGE
		l.omni_attenuation = LAMP_ATTENUATION
		l.shadow_enabled = false
		l.position = p + Vector3(0, LAMP_HEIGHT, 0)
		l.name = "CenterLight%d" % i
		add_child(l)
		center_lights.append(l)
	_build_post_lights()
	_build_particles()
	_flicker = LampFlicker.new(FLICKER_GAP_MIN, FLICKER_GAP_MAX, FLICKER_BURST_MIN, FLICKER_BURST_MAX, FLICKER_LOW_MAX)
	set_hour(DayCycle.DEFAULT_PHASE)

func _build_post_lights() -> void:
	for i in ArenaLayout.POSTS.size():
		var row: Dictionary = ArenaLayout.POSTS[i]
		var base: Vector3 = row["pos"]
		var yaw := deg_to_rad(row["rot_y"])
		var l := OmniLight3D.new()
		l.name = "PostLight%d" % i
		l.light_color = POST_LIGHT_COLOR
		l.omni_range = POST_LIGHT_RANGE
		l.omni_attenuation = POST_LIGHT_ATTENUATION
		l.shadow_enabled = false
		l.position = base + Vector3(sin(yaw) * POST_LIGHT_ARM, POST_LIGHT_UP, cos(yaw) * POST_LIGHT_ARM)
		add_child(l)
		post_lights.append(l)
		if row["flicker"]:
			flicker_light = l

## Brilho, sombra de canto e sombra do sol da qualidade escolhida (GraphicsSettings).
func apply_quality(q: Dictionary) -> void:
	env.glow_enabled = q["glow"]
	env.ssao_enabled = q["ssao"]
	sun.directional_shadow_mode = q["sun_mode"]
	sun.directional_shadow_max_distance = q["sun_distance"]

## A névoa em volume da luta do Rei: liga e desliga sem mexer na névoa comum de distância nem na hora do dia.
## A densidade fica em 0: só os FogVolume do Rei (a aura e as nuvens) enchem de névoa; o resto da arena não.
func set_spore_fog(on: bool) -> void:
	env.volumetric_fog_enabled = on
	if on:
		env.volumetric_fog_density = 0.0
		env.volumetric_fog_length = SPORE_FOG_LENGTH

## As folhas que o vento leva: a cena final esconde (de perto viravam quadradinhos marrons no céu).
func set_leaves(on: bool) -> void:
	(get_node("Leaves") as CPUParticles3D).visible = on

func spore_fog_on() -> bool:
	return env.volumetric_fog_enabled

## Põe uma hora do dia na tela.
func apply(h: Dictionary) -> void:
	current = h
	lamps = h["lamps"]
	env.background_color = h["sky"]
	env.ambient_light_color = h["ambient"]
	env.ambient_light_energy = h["ambient_energy"]
	env.fog_light_color = h["fog"]
	env.fog_density = h["fog_density"]
	sun.light_color = h["sun_color"]
	sun.light_energy = h["sun_energy"]
	sun.rotation_degrees = h["sun_rot"]
	if wall_material != null:
		wall_material.albedo_color = h["wall_tint"]
	for l in center_lights:
		l.light_energy = LAMP_ENERGY * lamps
		l.visible = lamps > LAMP_OFF
	for l in post_lights:
		l.light_energy = POST_LIGHT_ENERGY * lamps
	fireflies.visible = lamps >= FIREFLY_MIN_LAMPS

## A hora da fase, na hora (cancela uma troca em andamento).
func set_hour(phase: int) -> void:
	_change_duration = 0.0
	apply(DayCycle.hour(phase))

## Troca aos poucos, do que está na tela até a hora da fase.
func go_to_hour(phase: int, duration: float) -> void:
	go_to(DayCycle.hour(phase), duration)

## Troca aos poucos, do que está na tela até a hora `h` (o resgate usa uma cópia da hora 7 com os postes apagados).
func go_to(h: Dictionary, duration: float) -> void:
	_from = current
	_to = h
	_change_t = 0.0
	_change_duration = duration

func is_changing() -> bool:
	return _change_duration > 0.0

func _process(delta: float) -> void:
	if is_changing():
		_advance_change(delta)
	if flicker_light != null:
		_update_flicker(delta)

func _advance_change(delta: float) -> void:
	_change_t += delta
	if _change_t >= _change_duration:
		_change_duration = 0.0
		apply(_to)
		return
	apply(DayCycle.blend(_from, _to, smoothstep(0.0, 1.0, _change_t / _change_duration)))

## O poste que falha; com as luzes apagadas, fica apagado.
func _update_flicker(delta: float) -> void:
	_clock += delta
	var buzz := 1.0 + sin(_clock * FLICKER_BUZZ_SPEED) * FLICKER_BUZZ
	flicker_light.light_energy = POST_LIGHT_ENERGY * lamps * _flicker.step(delta) * buzz

func _particle_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## Pontinho redondo e macio (sem ele a partícula é um quadrado).
func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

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
	fireflies = Fireflies.new()
	fireflies.name = "Fireflies"
	add_child(fireflies)
	fireflies.build()
	# poeira no ar, subindo devagar
	var d := _emitter("Dust", DUST_AMOUNT, 10.0, DUST_AREA, DUST_SIZE, DUST_COLOR, Vector3(0, DUST_AREA.y, 0))
	((d.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = _soft_dot()
	d.initial_velocity_min = 0.02
	d.initial_velocity_max = 0.12
	# folhas levadas pelo vento, atravessando a arena devagar
	var lf := _emitter("Leaves", LEAF_AMOUNT, 22.0, Vector3(1.0, 0.6, ArenaLayout.HALF_SIZE), LEAF_SIZE, LEAF_COLOR, Vector3(-ArenaLayout.HALF_SIZE - 2.0, 1.2, 0))
	lf.direction = LEAF_WIND.normalized()
	lf.spread = 20.0
	lf.initial_velocity_min = LEAF_WIND.length()
	lf.initial_velocity_max = LEAF_WIND.length() * 1.3
