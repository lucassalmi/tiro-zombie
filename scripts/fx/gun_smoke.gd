class_name GunSmoke
extends MultiMeshInstance3D
## A fumacinha do cano: quando a rajada para, uns fiapos cinzas saem da boca e sobem devagar. Um MultiMesh
## com vagas guardadas; o GDScript escreve o ponto, a hora e a velocidade de cada fiapo uma vez e o
## gun_smoke.gdshader faz o resto pela idade.

const SHADER := preload("res://scripts/fx/gun_smoke.gdshader")
const SLOTS := 40
const QUIET_TIME := 0.25 # s sem atirar para a fumaça sair
const WISPS := Vector2i(3, 5)
const LIFE := 1.3 # o fiapo que mais dura (o shader sorteia entre 0,8 e isto)
const RISE := Vector2(0.18, 0.4) # m/s para cima
const DRIFT := 0.16 # m/s para os lados
const STAGGER := 0.3 # s: os fiapos não saem todos juntos
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const FREE := -10000.0
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))

var wisps_born := 0 # usado pelos testes
var last_origin := Vector3.ZERO

var _pending := {} # quem atirou (o nó da boca, ou null) -> {at, quiet}
var _clock := 0.0
var _until := 0.0
var _next := 0

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("u_soft", Fx.shared_soft_texture())
	material_override = mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = SLOTS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = BOUNDS
	for i in SLOTS:
		multimesh.set_instance_custom_data(i, Color(FREE, 0.0, 0.0, 0.0))
	_write(WARM_AT, Vector3.ZERO, WARM_TIME) # ensaio debaixo do chão

## Um tiro saiu em `at`. Com `muzzle`, a fumaça sai de onde a boca estiver quando a rajada parar.
func shot(at: Vector3, muzzle: Node3D = null) -> void:
	_pending[muzzle] = {"at": at, "quiet": 0.0}

func _process(delta: float) -> void:
	if get_tree().paused or (_pending.is_empty() and not visible):
		return
	_clock += delta
	for key: Variant in _pending.keys():
		var p: Dictionary = _pending[key]
		p["quiet"] += delta
		if p["quiet"] >= QUIET_TIME:
			_emit(key.global_position if is_instance_valid(key) and key.is_inside_tree() else p["at"])
			_pending.erase(key)
	if visible:
		if _clock > _until:
			visible = false # parado e sem fiapo vivo, nem é desenhado
		else:
			(material_override as ShaderMaterial).set_shader_parameter("u_now", _clock)

func _emit(at: Vector3) -> void:
	last_origin = at
	for i in randi_range(WISPS.x, WISPS.y):
		var velocity := Vector3(randf_range(-DRIFT, DRIFT), randf_range(RISE.x, RISE.y), randf_range(-DRIFT, DRIFT))
		_write(at, velocity, LIFE, randf() * STAGGER)
		wisps_born += 1

func _write(at: Vector3, velocity: Vector3, life: float, delay := 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis.IDENTITY, at))
	multimesh.set_instance_custom_data(_next, Color(_clock + delay, velocity.x, velocity.y, velocity.z))
	_next = (_next + 1) % SLOTS
	_until = maxf(_until, _clock + delay + life)
	(material_override as ShaderMaterial).set_shader_parameter("u_now", _clock)
	visible = true
