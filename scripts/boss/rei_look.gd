class_name ReiLook
extends RefCounted
## Visual do Rei dos Esporos: o modelo de 3 m com o esqueleto do Mixamo, a pele de fungo com os olhos que brilham,
## o feixe verde de 2 cm saindo deles e as 9 animações (6 do Mixamo e 3 montadas à mão no Blender, em `.res`).
## O que todo boss monta igual (modelo, pele, biblioteca) vem do `BossLook`.

const DIR := "res://assets/models/bosses/rei_dos_esporos/"
const MODEL := DIR + "rei_dos_esporos.fbx"
const SKIN_TEXTURE := DIR + "pele_fungo.png"
const EYES_TEXTURE := DIR + "pele_brilho.png" # preta, só os olhos em verde-ácido
const ANIM_DIR := DIR + "anims/"
const TARGET_HEIGHT := 3.0
const ROUGHNESS := 0.8
const LIB := "rei"
const MIXAMO_ANIM := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const CULL_MARGIN := 2.5 # a morte leva o corpo 2,1 m para a frente da cápsula, e o grito e o tapa uns 0,7 m: ele nunca some perto da borda
const ANIMS := {"Idle": "parado.fbx", "Walk": "andar.res", "Run": "andar_rapido.fbx", "Roar": "grito.fbx", "Scream": "chamado.fbx", "Spit": "cuspe.fbx", "Punch": "tapa.fbx", "HitReact": "dor.res", "Death": "morte.res"}
const LOOPED := ["Idle", "Walk", "Run"]

## Os olhos verdes (pedido do Lucas: iguais ao vermelho do magro, só que verdes).
const HEAD_BONE := "mixamorig_Head"
const EYE_GLOW := 4.0 # a força do brilho dos olhos (acertada nas fotos)
const EYE_COLOR := Color(0.59, 1.0, 0.24) # o verde-ácido do meio dos olhos pintados
## Onde ficam, no espaço da raiz do modelo sem escala (pés no chão, olhando para +Z), medidos no Blender.
const EYES: Array[Vector3] = [Vector3(-0.036, 1.694, 0.282), Vector3(0.036, 1.694, 0.282)]

static var _library: AnimationLibrary

## Monta uma vez ao abrir o jogo e joga fora: carrega modelo, pele e animações antes da luta.
static func prewarm() -> void:
	build().free()

static func anim_name(n: String) -> String:
	return LIB + "/" + n

static func skeleton_of(model_root: Node3D) -> Skeleton3D:
	return BossLook.skeleton_of(model_root)

## Modelo pronto: altura certa, pele que faz os olhos brilharem, camada da lanterna, o feixe verde (apagado) e um
## AnimationPlayer com as animações.
static func build() -> Node3D:
	var root := BossLook.build_model(MODEL, SKIN_TEXTURE, ROUGHNESS, TARGET_HEIGHT, CULL_MARGIN)
	_make_eyes_glow(root)
	var skel := skeleton_of(root)
	var ap := BossLook.player_of(root)
	if ap.has_animation_library(LIB):
		ap.remove_animation_library(LIB)
	ap.add_animation_library(LIB, _get_library(root, skel))
	ZombieEyeBeam.attach_at(root, skel, EYES, EYE_COLOR, HEAD_BONE)
	return root

## A pele é um material só; ele ganha o brilho dos olhos uma vez. Preto somado à textura de brilho: só os olhos acendem.
static func _make_eyes_glow(root: Node3D) -> void:
	var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin := mi.get_surface_override_material(0) as StandardMaterial3D
	if skin.emission_enabled:
		return
	skin.emission_enabled = true
	skin.emission = Color.BLACK
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	skin.emission_texture = load(EYES_TEXTURE)
	skin.emission_energy_multiplier = EYE_GLOW

static func _get_library(root: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	if _library == null:
		var files := {}
		for game_name in ANIMS:
			files[game_name] = ANIM_DIR + ANIMS[game_name]
		_library = BossLook.build_library(files, LOOPED, root.get_path_to(skel), MIXAMO_ANIM, skel)
	return _library
