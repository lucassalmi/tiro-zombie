class_name HighwayWeather
extends Node3D
## Chuva, névoa e luzes nos postes e na loja do modelo.
const LAMPS := [
	Vector3(-7.81, 7.0, -55.61), Vector3(-11.7, 7.0, -67.16),
	Vector3(8.1, 6.94, -71.0), Vector3(7.73, 6.96, 69.04),
	Vector3(11.24, 6.97, 82.09), Vector3(-10.59, 5.8, 85.38),
	Vector3(-19.0, 3.6, 107.0), Vector3(-19.0, 3.6, 99.0),
]
const AMBER := Color("#ffb574")
const ICE := Color("#86efff")
var _rain: GPUParticles3D
var _check_roof := 0.0

func build(route: Node3D) -> ShaderMaterial:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#192845")
	sky_mat.sky_horizon_color = Color("#849bb5")
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color("#435165")
	sky_mat.sky_curve = 0.23
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 0.65
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a8c4e5")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("#849db9")
	env.fog_light_energy = 0.38
	env.fog_sky_affect = 0.12
	env.ssr_enabled = true
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("#c6d9ff")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 58
	add_child(sun)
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
			mat.emission_energy_multiplier = 2.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for i in LAMPS.size():
		var color := AMBER if i < 6 else (Color("#ff4831") if i == 6 else ICE)
		var pos: Vector3 = LAMPS[i]
		_lamp(pos, color, 8.5 if i < 6 else 3.8, 17 if i < 6 else 13)
	for pos in [Vector3(-22, 2.9, 101), Vector3(-27, 3.0, 99), Vector3(-24, 2.9, 106)]:
		_lamp(pos, ICE, 1.6, 7.0)
	for x in [-22.0, -94.0, 50.0]:
		for z in [45.2, -44.1]:
			_lamp(Vector3(x, -1.2 if x == -94 else 2.9, z), AMBER, 8.0, 20.0)
	_build_rain()
	return highway

func _lamp(pos: Vector3, color: Color, energy: float, distance: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = distance
	lamp.omni_attenuation = 1.35
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 55.0
	lamp.distance_fade_length = 18.0
	add_child(lamp)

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
	streak.size = Vector3(0.005, 0.19, 0.005)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.84, 1.0, 0.21)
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
