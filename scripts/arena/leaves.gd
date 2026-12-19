class_name Leaves
extends MultiMeshInstance3D
## As folhas secas que o vento leva de um lado ao outro da arena. O voo inteiro (travessia, voltas,
## balanço e giro) é feito pelo desenho (leaf.gdshader); aqui só se sorteia cada folha uma vez.

const COUNT := 20
const SIZE := Vector2(0.14, 0.2) # largura e comprimento, em metros
const HEIGHT := Vector2(0.8, 1.8) # (mínimo, máximo)
const LANE := ArenaLayout.HALF_SIZE - 4.0 # até onde, para os lados, começa o voo de cada uma
const WIND_SPEED := 1.7 # m/s
const SEED := 77

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var half := ArenaLayout.HALF_SIZE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/arena/leaf.gdshader")
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("wind_speed", WIND_SPEED)
	var mesh := PlaneMesh.new()
	mesh.size = SIZE
	mesh.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = COUNT
	for i in COUNT:
		multimesh.set_instance_transform(i, Transform3D())
		# x = em que ponto da travessia começa (espalhadas por igual), y = faixa, z = altura, w = sorteio
		multimesh.set_instance_custom_data(i, Color((i + rng.randf()) / COUNT, rng.randf_range(-LANE, LANE),
				rng.randf_range(HEIGHT.x, HEIGHT.y), rng.randf()))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as folhas andam: a caixa de visão é fixa e cobre a arena toda
	custom_aabb = AABB(Vector3(-half - 4, 0, -half - 4), Vector3(half * 2 + 8, 4, half * 2 + 8))
