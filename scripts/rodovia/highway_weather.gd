class_name HighwayWeather
extends Node3D
## Chuva, névoa e luzes nos postes e na loja do modelo.
const LAMPS := [
	Vector3(-7.81, 7.0, -55.61), Vector3(-11.7, 7.0, -67.16),
	Vector3(8.1, 6.94, -71.0), Vector3(7.73, 6.96, 69.04),
	Vector3(11.24, 6.97, 82.09), Vector3(-8.195, 7.0, 85.71),
	Vector3(-19.0, 3.6, 107.0), Vector3(-19.0, 3.6, 99.0),
]
const COLD_WHITE := Color("#d5d9ff")
const ICE := Color("#74d7ff")
var _rain: GPUParticles3D
var _check_roof := 0.0
## Piscada das luminárias quando um chefão chega perto (ver scripts/boss_lights.gd).
var boss_lights: BossLights

func build(route: Node3D) -> ShaderMaterial:
	_build_sky()
	_build_lights()
	_build_rain()
	_build_lens()
	return _wet_materials(route)

func _build_sky() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://scripts/rodovia/night_sky.gdshader")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 0.88
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6674ac")
	env.ambient_light_energy = 0.27
	env.ambient_light_sky_contribution = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.94
	env.glow_bloom = 0.015
	env.glow_hdr_threshold = 0.68
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.fog_enabled = true
	env.fog_density = 0.007
	env.fog_light_color = Color("#121935")
	env.fog_light_energy = 0.48
	env.fog_sky_affect = 0.0
	env.ssr_enabled = true
	world.environment = env
	add_child(world)

func _build_lights() -> void:
	boss_lights = BossLights.new()
	boss_lights.name = "LuzesDoChefao"
	add_child(boss_lights)
	var moon := DirectionalLight3D.new()
	moon.name = "Luar"
	moon.rotation_degrees = Vector3(-11.2, -36.5, 0)
	moon.light_color = Color("#c5cbff")
	moon.light_energy = 0.46
	moon.light_specular = 0.54
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 90
	add_child(moon)
	# Recorte frio nos personagens mesmo com o asfalto na sombra da ponte.
	var rim := DirectionalLight3D.new()
	rim.name = "Contorno"
	rim.light_cull_mask = Player.PLAYER_RENDER_LAYER | ZombieLook.RENDER_LAYER
	rim.rotation_degrees = Vector3(-35, 120, 0)
	rim.light_color = Color("#b6ccff")
	rim.light_energy = 0.52
	rim.light_specular = 0.28
	add_child(rim)
	# As seis luminárias encaixam nas pontas dos braços dos postes do GLB.
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.14, 0.035, 0.14)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.emission_enabled = true
	bulb_mat.emission = COLD_WHITE
	bulb_mat.emission_energy_multiplier = 8.0
	bulb.material = bulb_mat
	for i in LAMPS.size():
		var color := COLD_WHITE if i < 6 else (Color("#ff4831") if i == 6 else ICE)
		var pos: Vector3 = LAMPS[i]
		if i < 6:
			var light := MeshInstance3D.new()
			light.mesh = bulb
			light.position = pos - Vector3.UP * 0.025
			light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(light)
		var lamp := _lamp(pos, color, 5.8 if i < 6 else 1.55, 20 if i < 6 else 11)
		if i < 6:
			boss_lights.watch(lamp) # só as luminárias dos postes da pista piscam
	for pos in [Vector3(-22, 2.9, 101), Vector3(-27, 3.0, 99), Vector3(-24, 2.9, 106)]:
		_lamp(pos, ICE, 0.7, 6.0)
	for x in [-22.0, -94.0, 50.0]:
		for z in [45.2, -44.1]:
			_lamp(Vector3(x, -1.2 if x == -94 else 2.9, z), COLD_WHITE, 6.4, 26.0)
	for z in [-28.0, 29.0]:
		var spill := SpotLight3D.new()
		spill.position = Vector3(-1, -2.25, z)
		spill.rotation_degrees.x = -90
		spill.light_color = COLD_WHITE
		spill.light_energy = 5.2
		spill.spot_angle = 65.0
		spill.spot_range = 16.0
		spill.spot_attenuation = 1.35
		add_child(spill)

func _wet_materials(route: Node3D) -> ShaderMaterial:
	var highway := ShaderMaterial.new()
	highway.shader = preload("res://scripts/rodovia/wet_road.gdshader")
	highway.set_shader_parameter("lamps", PackedVector3Array(LAMPS))
	var seen := {}
	for part in route.find_children("*", "MeshInstance3D", true, false):
		var mat := part.get_active_material(0) as StandardMaterial3D
		if mat.resource_name == "Street":
			part.material_override = highway
		if seen.has(mat):
			continue
		seen[mat] = true
		if mat.resource_name == "Street":
			highway.set_shader_parameter("asphalt", mat.albedo_texture)
		if mat.emission_enabled:
			match mat.resource_name:
				"Lights.002":
					mat.emission_energy_multiplier = 0.85
				"Sign.005", "7eleven.002":
					mat.emission_energy_multiplier = 1.72
				_:
					mat.emission_energy_multiplier = 1.4
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return highway

func _build_lens() -> void:
	var lens := ColorRect.new()
	lens.name = "Lente"
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var treatment := ShaderMaterial.new()
	treatment.shader = preload("res://scripts/rodovia/night_lens.gdshader")
	lens.material = treatment
	add_child(lens)

func _lamp(pos: Vector3, color: Color, energy: float, distance: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = distance
	lamp.omni_attenuation = 1.35
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 85.0
	lamp.distance_fade_length = 18.0
	add_child(lamp)
	return lamp

func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.name = "Chuva"
	_rain.amount = 2800
	_rain.lifetime = 0.83
	_rain.preprocess = 0.9
	_rain.visibility_aabb = AABB(Vector3(-14, -13, -14), Vector3(28, 20, 28))
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drops := ParticleProcessMaterial.new()
	drops.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(11, 1, 11)
	drops.direction = Vector3(0.1, -1, 0)
	drops.spread = 2.0
	drops.gravity = Vector3.ZERO
	drops.initial_velocity_min = 14.0
	drops.initial_velocity_max = 17.0
	drops.particle_flag_align_y = true
	_rain.process_material = drops
	var streak := BoxMesh.new()
	streak.size = Vector3(0.004, 0.167, 0.004)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# As gotas muito próximas da lente não devem encobrir a mira.
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.85
	mat.distance_fade_max_distance = 2.15
	mat.albedo_color = Color(0.48, 0.54, 0.76, 0.16)
	streak.material = mat
	_rain.draw_pass_1 = streak
	add_child(_rain)

func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var eye := cam.global_position
	_rain.global_position = eye - cam.global_basis.z * 5.0 + Vector3.UP * 7.0
	_check_roof -= delta
	if _check_roof <= 0.0:
		_check_roof = 0.16
		var query := PhysicsRayQueryParameters3D.create(eye, eye + Vector3.UP * 13.0, 1)
		_rain.emitting = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
