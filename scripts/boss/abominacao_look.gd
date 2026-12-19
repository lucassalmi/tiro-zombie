class_name AbominacaoLook
extends RefCounted
## Visual do Abominação: o modelo com o esqueleto do Mixamo na altura do chefe, a pele (olhos vermelhos que brilham,
## sangue molhado e a aura na silhueta), o feixe curto nos olhos e as 8 animações dele.
## Material e animações são montados uma vez só.

const DIR := "res://assets/models/bosses/abominacao/"
const MODEL := DIR + "abominacao.fbx"
const SKIN_TEXTURE := DIR + "pele_cor.png"
const ANIM_DIR := DIR + "anims/"
const TARGET_HEIGHT := 2.7
const ROUGHNESS := 0.8
const LIB := "ab"
const MIXAMO_ANIM := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const CULL_MARGIN := 1.5 # folga da caixa de visibilidade: a animação estica o corpo para fora da pose de descanso
const ANIMS := {"Idle": "parado", "Walk": "andar", "Run": "correr", "Roar": "rugido", "Swipe": "soco", "Dizzy": "tonto", "HitReact": "dor", "Death": "morte"}
const LOOPED := ["Idle", "Walk", "Run", "Dizzy"]

const EYES_TEXTURE := DIR + "olhos_brilho.png" # preta, só os olhos em vermelho
const HEAD_BONE := "mixamorig_Head"
const EYE_GLOW := 4.0
const EYE_COLOR := Color(1.0, 0.1, 0.05)
## Onde ficam, no espaço da raiz do modelo sem escala (pés no chão, olhando para +Z), medidos na malha.
const EYES: Array[Vector3] = [Vector3(-0.085, 1.643, 0.65), Vector3(-0.005, 1.646, 0.65)]
const WET_ROUGHNESS := 0.3 # sangue
const DRY_ROUGHNESS := ROUGHNESS
const WET_MAP_SIZE := 512 # lado do mapa de brilho do sangue: menor que a pele, para montar rápido
const AURA_SHADER := preload("res://scripts/boss/aura.gdshader")

static var _library: AnimationLibrary
static var _wet: ImageTexture

## Monta uma vez ao abrir o jogo e joga fora: carrega modelo, pele e animações antes da luta, para o jogo
## não engasgar quando ele sai do chão.
static func prewarm() -> void:
	build().free()

static func anim_name(n: String) -> String:
	return LIB + "/" + n

static func skeleton_of(model_root: Node3D) -> Skeleton3D:
	return BossLook.skeleton_of(model_root)

## Modelo pronto: altura certa, pele em todas as malhas, camada da lanterna e um AnimationPlayer com as animações.
static func build() -> Node3D:
	var root := BossLook.build_model(MODEL, SKIN_TEXTURE, ROUGHNESS, TARGET_HEIGHT, CULL_MARGIN)
	var ap := BossLook.player_of(root)
	if ap.has_animation_library(LIB):
		ap.remove_animation_library(LIB)
	ap.add_animation_library(LIB, _get_library(root, skeleton_of(root)))
	_dress_skin(root)
	ZombieEyeBeam.attach_at(root, skeleton_of(root), EYES, EYE_COLOR, HEAD_BONE)
	ZombieEyeBeam.set_on(root, true)
	return root

## A força da aura deste chefe (0 apaga). Cada um tem a sua: o material é o mesmo para todos.
static func set_aura(model_root: Node3D, strength: float) -> void:
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_instance_shader_parameter("aura", strength)

## A pele é um material só; ele ganha os olhos, o sangue molhado e a aura uma vez.
static func _dress_skin(root: Node3D) -> void:
	var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin := mi.get_surface_override_material(0) as StandardMaterial3D
	if skin.emission_enabled:
		return
	skin.emission_enabled = true
	skin.emission = Color.BLACK
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	skin.emission_texture = load(EYES_TEXTURE)
	skin.emission_energy_multiplier = EYE_GLOW
	skin.roughness = 1.0 # o valor vem da textura
	skin.roughness_texture = _wet_map()
	skin.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var aura := ShaderMaterial.new()
	aura.shader = AURA_SHADER
	skin.next_pass = aura

## Onde a pele é vermelha de sangue a rugosidade cai (brilha molhado); o resto fica como era.
static func _wet_map() -> ImageTexture:
	if _wet == null:
		var img := (load(SKIN_TEXTURE) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(WET_MAP_SIZE, WET_MAP_SIZE, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		var rgb := img.get_data()
		var out := PackedByteArray()
		out.resize(WET_MAP_SIZE * WET_MAP_SIZE)
		var wet := int(WET_ROUGHNESS * 255.0)
		var dry := int(DRY_ROUGHNESS * 255.0)
		for i in out.size():
			var r := rgb[i * 3]
			var blood := r > 50 and r * 5 > rgb[i * 3 + 1] * 8 and r * 5 > rgb[i * 3 + 2] * 8 # vermelho 1,6x o resto
			out[i] = wet if blood else dry
		var map := Image.create_from_data(WET_MAP_SIZE, WET_MAP_SIZE, false, Image.FORMAT_L8, out)
		map.generate_mipmaps()
		_wet = ImageTexture.create_from_image(map)
	return _wet

static func _get_library(root: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	if _library == null:
		var files := {}
		for game_name in ANIMS:
			files[game_name] = ANIM_DIR + ANIMS[game_name] + ".fbx"
		_library = BossLook.build_library(files, LOOPED, root.get_path_to(skel), MIXAMO_ANIM, skel)
	return _library
