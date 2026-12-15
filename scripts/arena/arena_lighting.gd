class_name ArenaLighting
extends Node3D
## Luz da arena: ambiente noturno, lua com sombra e as 5 luzes laranja do meio.

const BACKGROUND := Color(0.02, 0.025, 0.035)
const AMBIENT_COLOR := Color(0.38, 0.44, 0.58)
const AMBIENT_ENERGY := 0.32
const GLOW_INTENSITY := 0.45
const GLOW_HDR_THRESHOLD := 1.2
const SSAO_RADIUS := 1.2
const SSAO_INTENSITY := 1.5
const MOON_COLOR := Color(0.62, 0.72, 0.95)
const MOON_ENERGY := 0.35
const MOON_ROTATION := Vector3(-58, -35, 0)
const MOON_SHADOW_DISTANCE := 45.0
const FOG_COLOR := Color(0.045, 0.060, 0.085) # azulado da noite
const FOG_DENSITY := 0.008
const LAMP_HEIGHT := 5.5
const LAMP_COLOR := Color(1.0, 0.62, 0.3)
const LAMP_ENERGY := 1.6
const LAMP_RANGE := 11.0
const LAMP_ATTENUATION := 1.2

func build() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKGROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT_COLOR
	env.ambient_light_energy = AMBIENT_ENERGY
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
	env.fog_light_color = FOG_COLOR
	env.fog_density = FOG_DENSITY
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = MOON_COLOR
	moon.light_energy = MOON_ENERGY
	moon.rotation_degrees = MOON_ROTATION
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = MOON_SHADOW_DISTANCE
	add_child(moon)

	for p in ArenaLayout.CENTER_LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = LAMP_COLOR
		l.light_energy = LAMP_ENERGY
		l.omni_range = LAMP_RANGE
		l.omni_attenuation = LAMP_ATTENUATION
		l.shadow_enabled = false
		l.position = p + Vector3(0, LAMP_HEIGHT, 0)
		add_child(l)
