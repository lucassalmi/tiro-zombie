class_name Rain
extends Node3D
## A chuva: riscos caindo (rain_drop.gdshader) e respingos no chão (rain_splash.gdshader), uma chamada de desenho
## cada. O voo inteiro é feito pelo desenho; aqui se sorteia cada gota uma vez, se anda o relógio delas (que para na
## pausa e na loja), se passa a força ao som (sound, rain_sound.gd) e se diz onde a câmera está olhando. As gotas ficam presas
## ao mundo: a caixa acompanha a câmera dando a volta, sem levar ninguém junto.

const DROPS := 1800 # na força 1; a força muda quantas aparecem
const SPLASHES := 650
const CURVE := 1.5 # a quantidade cresce mais que a força: a fase 6 já pesa bem mais que a 3
# o pedaço de chuva: o chão que a tela 16:9 mostra (26,8 x 14,4 m) e uma folga pequena
const BOX := Vector3(29.0, 5.0, 16.0) # largura, altura e fundo
const AHEAD := 1.45 # m: a tela mostra mais chão para a frente do olhar do que para trás
const ASPECT := 16.0 / 9.0 # em tela mais larga a caixa alarga junto
const FALL_SPEED := 9.0 # m/s
const WIND := Vector2(2.1, 0.5) # m/s em x e z: o mesmo sentido das folhas
const LENGTH := Vector2(0.28, 0.75) # comprimento do risco, da força 0 à 1
const OPACITY := Vector2(0.28, 0.37)
const SPLASH_OPACITY := Vector2(0.36, 0.46)
const BLOCK_MARGIN := 0.12 # o respingo não nasce a menos disto de um obstáculo
const MAX_BLOCKS := 24 # o rain_splash.gdshader tem este tamanho
const SEED := 91
const ROLLOVER := 3600.0 # s: o mesmo dos shaders
const HIDDEN := 0.001 # abaixo disto não se desenha nada

var strength := 0.0
var clock := 0.0
var _amount := 1.0 # a fração das gotas que a qualidade gráfica usa
var _drops: MultiMeshInstance3D
var _splashes: MultiMeshInstance3D
var sound: RainSound
var _wide := 1.0 # quanto a caixa está mais larga que a de 16:9

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_drops = _part("Drops", preload("res://scripts/arena/rain_drop.gdshader"), quad, DROPS, rng)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_splashes = _part("Splashes", preload("res://scripts/arena/rain_splash.gdshader"), flat, SPLASHES, rng)
	var mat := _material(_drops)
	mat.set_shader_parameter("fall_speed", FALL_SPEED)
	mat.set_shader_parameter("wind", WIND)
	_set_blocks(_material(_splashes))
	sound = RainSound.new()
	sound.name = "Sound"
	add_child(sound)
	sound.build()
	set_strength(0.0)

func set_strength(v: float) -> void:
	strength = clampf(v, 0.0, 1.0)
	visible = strength > HIDDEN
	sound.set_strength(strength)
	var share := pow(strength, CURVE) * _amount
	_drops.multimesh.visible_instance_count = roundi(DROPS * share)
	_splashes.multimesh.visible_instance_count = roundi(SPLASHES * share)
	var fade := smoothstep(0.0, 0.15, strength) # as primeiras gotas entram fracas
	_material(_drops).set_shader_parameter("len", lerpf(LENGTH.x, LENGTH.y, strength))
	_material(_drops).set_shader_parameter("opacity", lerpf(OPACITY.x, OPACITY.y, strength) * fade)
	_material(_splashes).set_shader_parameter("opacity", lerpf(SPLASH_OPACITY.x, SPLASH_OPACITY.y, strength) * fade)

## A qualidade gráfica pede menos gotas (GraphicsSettings).
func set_quality(amount: float) -> void:
	_amount = amount
	set_strength(strength)

## A cor da água é a da luz da hora: à noite não acende, no amanhecer não some.
func set_light(h: Dictionary) -> void:
	var ambient: Color = h["ambient"]
	var sun: Color = h["sun_color"]
	var c := ambient * float(h["ambient_energy"]) + sun * (float(h["sun_energy"]) * 0.25)
	var rgb := Vector3(c.r, c.g, c.b) * 1.25 + Vector3(0.06, 0.07, 0.09)
	rgb = rgb.clamp(Vector3.ZERO, Vector3.ONE)
	_material(_drops).set_shader_parameter("rain_color", rgb)
	_material(_splashes).set_shader_parameter("rain_color", rgb)

## Para na pausa e na loja junto com o jogo (o nó é parado pela árvore).
func _process(delta: float) -> void:
	if not visible:
		return
	clock = fmod(clock + delta, ROLLOVER)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var look := -cam.global_basis.z
	var ground := eye + look * (eye.y / -look.y if look.y < -0.2 else 16.0)
	var ahead := Vector2(look.x, look.z).normalized()
	var center := Vector2(ground.x, ground.z) + ahead * AHEAD
	_fit_screen()
	# quanto mais alta a gota, mais perto da câmera fica o meio do que se vê
	var shift := ((Vector2(eye.x, eye.z) - center) / maxf(eye.y, 1.0)).limit_length(1.5)
	for part in [_drops, _splashes]:
		var mat := _material(part)
		mat.set_shader_parameter("u_time", clock)
		mat.set_shader_parameter("center", center)
	_material(_drops).set_shader_parameter("shift", shift)

## Só mexe quando a janela muda de formato: mudar a caixa sorteia as gotas de lugar.
func _fit_screen() -> void:
	var view := get_viewport().get_visible_rect().size
	var wide := maxf(1.0, view.x / maxf(view.y, 1.0) / ASPECT)
	if is_equal_approx(wide, _wide):
		return
	_wide = wide
	for part in [_drops, _splashes]:
		_material(part).set_shader_parameter("box", Vector3(BOX.x * wide, BOX.y, BOX.z))

func _material(part: MultiMeshInstance3D) -> ShaderMaterial:
	return (part.multimesh.mesh as PrimitiveMesh).material as ShaderMaterial

func _part(label: String, shader: Shader, mesh: PrimitiveMesh, count: int, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("box", BOX)
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var part := MultiMeshInstance3D.new()
	part.name = label
	part.multimesh = mm
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as gotas andam: a caixa de visão é fixa e cobre a arena toda
	var reach := ArenaLayout.HALF_SIZE + BOX.x
	part.custom_aabb = AABB(Vector3(-reach, -1, -reach), Vector3(reach * 2, BOX.y + 2, reach * 2))
	add_child(part)
	return part

## Onde não há chão para respingar: os obstáculos e as bocas dos túneis (o poço é aberto).
func _set_blocks(mat: ShaderMaterial) -> void:
	var list: Array[Dictionary] = []
	for o in ArenaLayout.OBSTACLES:
		list.append_array(ArenaLayout.boxes(o)) # o L e o bloqueio são mais de uma caixa
	for t in ArenaLayout.TUNNELS:
		list.append(ArenaLayout.tunnel_footprint(t))
	assert(list.size() <= MAX_BLOCKS)
	var blocks := PackedVector4Array()
	var turns := PackedVector2Array()
	blocks.resize(MAX_BLOCKS)
	turns.resize(MAX_BLOCKS)
	for i in list.size():
		var o := list[i]
		var at: Vector3 = o["pos"]
		var size: Vector3 = o["size"]
		var depth: float = size.x if o["shape"] == "cylinder" else size.z
		blocks[i] = Vector4(at.x, at.z, size.x / 2.0 + BLOCK_MARGIN, depth / 2.0 + BLOCK_MARGIN)
		turns[i] = Vector2.from_angle(deg_to_rad(o["rot_y"]))
	mat.set_shader_parameter("blocks", blocks)
	mat.set_shader_parameter("turns", turns)
	mat.set_shader_parameter("block_count", list.size())
