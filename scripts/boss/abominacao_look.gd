class_name AbominacaoLook
extends RefCounted
## Visual do Abominação: o modelo com o esqueleto do Mixamo na altura do chefe, a pele e as 8 animações dele.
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

static var _library: AnimationLibrary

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
	return root

static func _get_library(root: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	if _library == null:
		var files := {}
		for game_name in ANIMS:
			files[game_name] = ANIM_DIR + ANIMS[game_name] + ".fbx"
		_library = BossLook.build_library(files, LOOPED, root.get_path_to(skel), MIXAMO_ANIM, skel)
	return _library
