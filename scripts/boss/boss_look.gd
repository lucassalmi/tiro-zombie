class_name BossLook
extends RefCounted
## O que todo boss monta igual: o modelo na altura certa com a pele, e a biblioteca de animações (`.fbx` do Mixamo
## ou `.res` feita à mão). Escala e material saem uma vez só por arquivo.

static var _scales := {} # modelo e altura -> escala
static var _materials := {} # pele e rugosidade -> material
static var _scenes := {} # caminho do modelo -> a cena carregada; guardada, o `prewarm` do começo vale até a chegada do boss

## Modelo pronto: altura certa, pele em todas as malhas, camada da lanterna e folga da caixa de visibilidade
## (a animação estica o corpo para fora da pose de descanso).
static func build_model(model_path: String, skin_path: String, roughness: float, target_height: float, cull_margin: float) -> Node3D:
	if not _scenes.has(model_path):
		_scenes[model_path] = load(model_path)
	var root := (_scenes[model_path] as PackedScene).instantiate() as Node3D
	var key := "%s@%s" % [model_path, target_height]
	if not _scales.has(key):
		_scales[key] = target_height / ZombieLook.model_height(root)
	root.scale = Vector3.ONE * float(_scales[key])
	var skin := _skin(skin_path, roughness)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.layers = ZombieLook.RENDER_LAYER
		mi.extra_cull_margin = cull_margin
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, skin)
	return root

## `files` vai do nome no jogo ao caminho completo. `.fbx`: a animação `mixamo_anim` de dentro do arquivo;
## `.res`: a própria `Animation`, duplicada. Com `skel`, a faixa de um osso que ele não tem sai.
static func build_library(files: Dictionary, looped: Array, skeleton_path: NodePath, mixamo_anim: String, skel: Skeleton3D = null) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for game_name in files:
		var a := _load_animation(String(files[game_name]), mixamo_anim)
		fit_tracks(a, skeleton_path, skel)
		a.loop_mode = Animation.LOOP_LINEAR if game_name in looped else Animation.LOOP_NONE
		lib.add_animation(game_name, a)
	return lib

## Faz cada faixa apontar para o esqueleto do modelo, pelo nome do osso. Sem nome de osso a faixa sai;
## com `skel`, também sai a de osso que ele não tem.
static func fit_tracks(a: Animation, skeleton_path: NodePath, skel: Skeleton3D = null) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if bone == "" or (skel != null and skel.find_bone(bone) < 0):
			a.remove_track(t)
		else:
			a.track_set_path(t, NodePath(String(skeleton_path) + ":" + bone))

static func skeleton_of(model_root: Node3D) -> Skeleton3D:
	return model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

## O `AnimationPlayer` do modelo (cria um se o arquivo não trouxe).
static func player_of(root: Node3D) -> AnimationPlayer:
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		return players[0]
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	return ap

static func _skin(skin_path: String, roughness: float) -> StandardMaterial3D:
	var key := "%s@%s" % [skin_path, roughness]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(skin_path)
		m.roughness = roughness
		m.metallic = 0.0
		_materials[key] = m
	return _materials[key]

static func _load_animation(path: String, mixamo_anim: String) -> Animation:
	if path.get_extension() == "res":
		return (load(path) as Animation).duplicate() as Animation
	var scene := (load(path) as PackedScene).instantiate()
	var src := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var a := src.get_animation(mixamo_anim).duplicate() as Animation
	scene.free()
	return a
