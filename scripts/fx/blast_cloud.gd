class_name BlastCloud
extends Node3D
## As explosões de granada: uma nuvem só (um MultiMesh, uma chamada de desenho, quantas explosões houver),
## com anel de poeira, fumaça, fogo, clarão, faíscas e torrões de terra. Nada é criado a cada explosão: ela ocupa uma vaga e o shader faz o
## movimento pela idade. Os clarões de luz também são reaproveitados.

const SHADER := preload("res://scripts/fx/blast_cloud.gdshader")

const MAX_BLASTS := 6
const RING := 0 # o número de cada camada é o `tipo` do shader
const CLODS := 5
const COUNTS := [1, 14, 16, 1, 24, 12] # anel, fumaça, fogo, clarão, faíscas, torrões: é a ordem de desenho
const PER_BLAST := 68 # a soma de COUNTS
const MAX_LIFE := 6.2 # a fumaça que fica
const FREE := -10000.0 # nascimento de uma vaga livre
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const WARM_TIME := 0.5
const LIGHTS := 3
const LIGHT_TIME := 0.9
const REACH := 8.0 # meia largura da caixa de visão de uma explosão (as faíscas vão a uns 6 m)
const TOP := 10.0

var slot_pos := PackedVector3Array()
var slot_birth := PackedFloat32Array()

var _clock := 0.0
var _warm_slot := -1
var _mm: MultiMesh
var _cloud: MultiMeshInstance3D
var _mat: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _light_birth := PackedFloat32Array()

## Onde fica o quadrinho `i` da camada `layer` na vaga `slot`: toda a fumaça vem antes de todo o fogo.
static func index(layer: int, slot: int, i: int) -> int:
	var base := 0
	for l in layer:
		base += COUNTS[l] * MAX_BLASTS
	return base + slot * COUNTS[layer] + i

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("u_noise", _noise())
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.mesh = quad
	_mm.instance_count = MAX_BLASTS * PER_BLAST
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
	for i in LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.25)
		l.omni_range = 12.0
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)
		_light_birth.append(FREE)
	slot_pos.resize(MAX_BLASTS)
	slot_birth.resize(MAX_BLASTS)
	slot_birth.fill(FREE)
	# ensaio escondido debaixo do chão: sem ele a primeira granada da partida travava a tela (uns 110 ms)
	_warm_slot = _write(WARM_AT)

## Uma explosão em `pos`.
func spawn(pos: Vector3) -> void:
	_write(pos)
	_flash(pos)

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

## A vaga livre; sem nenhuma, a mais antiga.
func _take_slot() -> int:
	var best := 0
	for s in MAX_BLASTS:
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
	var blast_seed := randf()
	var at := Transform3D(Basis(), pos)
	for layer in COUNTS.size():
		for i in COUNTS[layer]:
			var k := index(layer, slot, i)
			_mm.set_instance_transform(k, at)
			_mm.set_instance_custom_data(k, Color(_clock, fposmod(blast_seed + i * 0.6180339 + layer * 0.137, 1.0), layer, blast_seed))
	_mat.set_shader_parameter("u_now", _clock)
	_refresh_bounds()
	return slot

func _free_slot(slot: int) -> void:
	slot_birth[slot] = FREE
	if slot == _warm_slot:
		_warm_slot = -1
	for layer in COUNTS.size():
		for i in COUNTS[layer]:
			_mm.set_instance_custom_data(index(layer, slot, i), Color(FREE, 0.0, 0.0, 0.0))
	_refresh_bounds()

## A caixa de visão acompanha as explosões vivas; sem nenhuma, a nuvem nem é desenhada.
func _refresh_bounds() -> void:
	var box := AABB()
	var any := false
	for s in MAX_BLASTS:
		if slot_birth[s] == FREE:
			continue
		var mine := AABB(slot_pos[s] - Vector3(REACH, 1.0, REACH), Vector3(REACH * 2.0, TOP, REACH * 2.0))
		box = box.merge(mine) if any else mine
		any = true
	if any:
		_cloud.custom_aabb = box
	_cloud.visible = any

## Clarão: usa uma luz apagada ou a mais antiga.
func _flash(pos: Vector3) -> void:
	var pick := 0
	for i in LIGHTS:
		if not _lights[i].visible:
			pick = i
			break
		if _light_birth[i] < _light_birth[pick]:
			pick = i
	_light_birth[pick] = _clock
	_lights[pick].position = pos + Vector3(0.0, 1.0, 0.0)
	_lights[pick].light_energy = _flash_energy(0.0)
	_lights[pick].visible = true

static func _flash_energy(age: float) -> float:
	return 13.0 * exp(-age / 0.08) + 3.0 * clampf(1.0 - age / 0.7, 0.0, 1.0)

func _busy() -> bool:
	return _cloud.visible or _lights.any(func(l: OmniLight3D) -> bool: return l.visible)

func _process(delta: float) -> void:
	if not _busy():
		return
	_clock += delta
	for s in MAX_BLASTS:
		if slot_birth[s] != FREE and _clock - slot_birth[s] > (WARM_TIME if s == _warm_slot else MAX_LIFE):
			_free_slot(s)
	for i in LIGHTS:
		if not _lights[i].visible:
			continue
		var age := _clock - _light_birth[i]
		if age > LIGHT_TIME:
			_lights[i].visible = false
		else:
			_lights[i].light_energy = _flash_energy(age)
	_mat.set_shader_parameter("u_now", _clock)
	var env := get_world_3d().environment # a luz da fase: a fumaça de noite é mais escura que de dia
	if env != null:
		var c := env.ambient_light_color * env.ambient_light_energy
		_mat.set_shader_parameter("u_ambient", Vector3(c.r, c.g, c.b))

## A textura que desfia as bordas do fogo e da fumaça, feita no código.
static func _noise() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	noise.frequency = 0.05
	var img := noise.get_seamless_image(64, 64)
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
