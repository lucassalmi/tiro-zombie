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

static var _scene: PackedScene
static var _scale := 0.0
static var _material: StandardMaterial3D
static var _library: AnimationLibrary

## Monta uma vez ao abrir o jogo e joga fora: carrega modelo, pele e animações antes da luta, para o jogo
## não engasgar quando ele sai do chão.
static func prewarm() -> void:
	build().free()

static func anim_name(n: String) -> String:
	return LIB + "/" + n

static func skeleton_of(model_root: Node3D) -> Skeleton3D:
	return model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

## Modelo pronto: altura certa, pele em todas as malhas, camada da lanterna e um AnimationPlayer com as animações.
static func build() -> Node3D:
	if _scene == null:
		_scene = load(MODEL)
	var root := _scene.instantiate() as Node3D
	if _scale == 0.0:
		_scale = TARGET_HEIGHT / ZombieLook.model_height(root)
	root.scale = Vector3.ONE * _scale
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.layers = ZombieLook.RENDER_LAYER
		mi.extra_cull_margin = CULL_MARGIN
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, _skin())
	var ap := _player_of(root)
	if ap.has_animation_library(LIB):
		ap.remove_animation_library(LIB)
	ap.add_animation_library(LIB, _get_library(root, skeleton_of(root)))
	return root

static func _player_of(root: Node3D) -> AnimationPlayer:
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		return players[0]
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	return ap

static func _skin() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = load(SKIN_TEXTURE)
		_material.roughness = ROUGHNESS
		_material.metallic = 0.0
	return _material

static func _get_library(root: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	var skeleton_path := root.get_path_to(skel)
	for game_name in ANIMS:
		var sc := (load(ANIM_DIR + ANIMS[game_name] + ".fbx") as PackedScene).instantiate()
		var src := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := src.get_animation(MIXAMO_ANIM).duplicate() as Animation
		sc.free()
		_fit_tracks(a, skeleton_path, skel)
		a.loop_mode = Animation.LOOP_LINEAR if game_name in LOOPED else Animation.LOOP_NONE
		_library.add_animation(game_name, a)
	return _library

## Faz cada faixa apontar para o esqueleto do modelo, pelo nome do osso; a de osso que ele não tem sai.
static func _fit_tracks(a: Animation, skeleton_path: NodePath, skel: Skeleton3D) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if bone == "" or skel.find_bone(bone) < 0:
			a.remove_track(t)
		else:
			a.track_set_path(t, NodePath(String(skeleton_path) + ":" + bone))
