class_name SporeBurstFx
extends Node3D
## Os estouros do estourador: um MultiMesh só (uma chamada de desenho, quantos estouros houver), com anel de
## esporos, gosma, pedaços, a nuvem que dura o mesmo que o dano e um clarão. Nada é criado a cada estouro:
## ele ocupa uma vaga e o shader faz o movimento pela idade.

const SHADER := preload("res://scripts/fx/spore_burst_fx.gdshader")

const MAX_BURSTS := 6
const COUNTS := [34, 44, 16, 22, 1] # anel, gosma, pedaços, nuvem, clarão: é a ordem de desenho e o `tipo` do shader
const PER_BURST := 117 # a soma de COUNTS
const CLOUD_LIFE := 2.5 # o mesmo que a GroundHazard do estouro
const MAX_LIFE := CLOUD_LIFE + 0.4
const FREE := -10000.0
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const WARM_TIME := 0.5
const REACH := 5.0 # meia largura da caixa de visão de um estouro
const TOP := 6.0

var slot_pos := PackedVector3Array()
var slot_birth := PackedFloat32Array()

var _clock := 0.0
var _warm_slot := -1
var _mm: MultiMesh
var _cloud: MultiMeshInstance3D
var _mat: ShaderMaterial

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("u_noise", BlastCloud._noise())
	_mat.set_shader_parameter("u_cloud_life", CLOUD_LIFE)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.mesh = quad
	_mm.instance_count = MAX_BURSTS * PER_BURST
	for i in _mm.instance_count:
		_mm.set_instance_custom_data(i, Color(FREE, 0.0, 0.0, 0.0))
	_cloud = MultiMeshInstance3D.new()
	_cloud.name = "Cloud"
	_cloud.multimesh = _mm
	_cloud.material_override = _mat
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_cloud.visible = false
	add_child(_cloud)
	slot_pos.resize(MAX_BURSTS)
	slot_birth.resize(MAX_BURSTS)
	slot_birth.fill(FREE)
	_warm_slot = _write(WARM_AT) # ensaio escondido: o primeiro estouro não engasga

func spawn(pos: Vector3) -> void:
	_write(pos)

func clock() -> float:
	return _clock

func is_warming_up() -> bool:
	return _warm_slot >= 0

func active_count() -> int:
	var n := 0
	for birth in slot_birth:
		if birth != FREE:
			n += 1
	return n

func clear() -> void:
	for s in MAX_BURSTS:
		if slot_birth[s] != FREE and s != _warm_slot: # o ensaio termina sozinho: a abertura limpa o chão antes de ele ser desenhado
			_free_slot(s)

## A vaga livre; sem nenhuma, a mais antiga.
func _take_slot() -> int:
	var best := 0
	for s in MAX_BURSTS:
		if slot_birth[s] == FREE:
			return s
		if slot_birth[s] < slot_birth[best]:
			best = s
	return best

func _write(pos: Vector3) -> int:
	var slot := _take_slot()
	if slot == _warm_slot:
		_warm_slot = -1
	slot_pos[slot] = pos
	slot_birth[slot] = _clock
	var burst_seed := randf()
	var at := Transform3D(Basis(), pos)
	var k := slot * PER_BURST
	for kind in COUNTS.size():
		for i in COUNTS[kind]:
			_mm.set_instance_transform(k, at)
			_mm.set_instance_custom_data(k, Color(_clock, fposmod(burst_seed + i * 0.6180339 + kind * 0.137, 1.0), kind, burst_seed))
			k += 1
	_mat.set_shader_parameter("u_now", _clock)
	_refresh_bounds()
	return slot

func _free_slot(slot: int) -> void:
	slot_birth[slot] = FREE
	if slot == _warm_slot:
		_warm_slot = -1
	for i in PER_BURST:
		_mm.set_instance_custom_data(slot * PER_BURST + i, Color(FREE, 0.0, 0.0, 0.0))
	_refresh_bounds()

## A caixa de visão acompanha os estouros vivos; sem nenhum, nem é desenhado.
func _refresh_bounds() -> void:
	var box := AABB()
	var any := false
	for s in MAX_BURSTS:
		if slot_birth[s] == FREE:
			continue
		var mine := AABB(slot_pos[s] - Vector3(REACH, 1.0, REACH), Vector3(REACH * 2.0, TOP, REACH * 2.0))
		box = box.merge(mine) if any else mine
		any = true
	if any:
		_cloud.custom_aabb = box
	_cloud.visible = any

func _process(delta: float) -> void:
	if not _cloud.visible:
		return
	_clock += delta
	for s in MAX_BURSTS:
		if slot_birth[s] != FREE and _clock - slot_birth[s] > (WARM_TIME if s == _warm_slot else MAX_LIFE):
			_free_slot(s)
	_mat.set_shader_parameter("u_now", _clock)
	var env := get_world_3d().environment
	if env != null:
		var c := env.ambient_light_color * env.ambient_light_energy
		_mat.set_shader_parameter("u_ambient", Vector3(c.r, c.g, c.b))
