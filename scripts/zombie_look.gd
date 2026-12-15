class_name ZombieLook
extends RefCounted
## Visual do zumbi: modelo do kit "Zombies kit" (CGTrader), pele + roupa sorteadas e animações do Mixamo
## com os nomes do jogo (Walk, Run, Idle, Punch, HitReact, Death, Crawl, CrawlHalf).
## Materiais e animações são criados uma vez só e compartilhados por todos os zumbis.

const MODEL := "res://assets/models/zombie2/zombie.fbx"
const ANIM_DIR := "res://assets/models/zombie2/anims/"
const TEX_DIR := "res://assets/models/zombie2/tex/"
const SKINS := ["body", "body2", "body3"]
const RUNNER_SKIN := "body" # olho azul: quem corre
const CLOTHES := ["cloth", "cloth2", "cloth3"]
const TARGET_HEIGHT := 1.85
const LIB := "z"
const ANIMS := {"Walk": "walk", "Run": "run", "Idle": "idle", "Punch": "punch", "HitReact": "hit", "Death": "death", "Crawl": "crawl"}
const LOOPED := ["Walk", "Run", "Idle", "Crawl", "CrawlHalf"]
const SKIN_MESH := "Group36936" # corpo inteiro; as outras duas malhas são a roupa
const CLOTH_MESHES := ["default", "Object001"]
const MIXAMO_ANIM := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const SKELETON_PATH := "Zombie_v1/Skeleton3D"
const HIPS := "mixamorig_Hips"
const LEG_BONES := ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]
const HIDDEN_LEG_SCALE := 0.01 # escala das coxas em CrawlHalf (some com as pernas)
const ROUGHNESS := 0.8
const RENDER_LAYER := 2 # a lanterna só ilumina esta camada

static var _scene: PackedScene
static var _scale := 0.0
static var _skin_mats := {}
static var _cloth_mats := {}
static var _library: AnimationLibrary

## Corredor sempre usa RUNNER_SKIN; quem anda sorteia entre as outras peles.
static func pick_skin(runner: bool, rng: RandomNumberGenerator) -> String:
	if runner:
		return RUNNER_SKIN
	var others: Array = SKINS.filter(func(s): return s != RUNNER_SKIN)
	return others[rng.randi() % others.size()]

static func anim_name(n: String) -> String:
	return LIB + "/" + n

## Modelo pronto: altura certa, pele e roupa, camada de render 2 e um AnimationPlayer com a biblioteca do jogo.
static func build(skin: String, cloth: String) -> Node3D:
	if _scene == null:
		_scene = load(MODEL)
	var root := _scene.instantiate() as Node3D
	if _scale <= 0.0:
		_scale = TARGET_HEIGHT / _model_height(root)
	root.scale = Vector3.ONE * _scale
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.layers = RENDER_LAYER
		m.set_surface_override_material(0, _skin_material(skin) if m.name == SKIN_MESH else _cloth_material(cloth))
	var ap := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if ap.has_animation_library(LIB):
		ap.remove_animation_library(LIB)
	ap.add_animation_library(LIB, _get_library())
	return root

## Altura do modelo em pé, pelo AABB das malhas (no espaço do modelo).
static func _model_height(root: Node3D) -> float:
	var lo := 9999.0
	var hi := -9999.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	return hi - lo

static func _skin_material(skin: String) -> StandardMaterial3D:
	if not _skin_mats.has(skin):
		var mat := _material(skin, true)
		_skin_mats[skin] = mat
	return _skin_mats[skin]

static func _cloth_material(cloth: String) -> StandardMaterial3D:
	if not _cloth_mats.has(cloth):
		_cloth_mats[cloth] = _material(cloth, false)
	return _cloth_mats[cloth]

static func _material(folder: String, emissive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX_DIR + folder + "/AlbedoTransparency.png")
	mat.normal_enabled = true
	mat.normal_texture = load(TEX_DIR + folder + "/Normal.png")
	mat.roughness = ROUGHNESS
	if emissive:
		mat.emission_enabled = true
		mat.emission_texture = load(TEX_DIR + folder + "/Emission.png")
	return mat

static func _get_library() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	for game_name in ANIMS:
		var sc := (load(ANIM_DIR + ANIMS[game_name] + ".fbx") as PackedScene).instantiate()
		var src := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := src.get_animation(MIXAMO_ANIM).duplicate() as Animation
		sc.free()
		if game_name == "Crawl":
			_lock_hips(a)
		a.loop_mode = Animation.LOOP_LINEAR if game_name in LOOPED else Animation.LOOP_NONE
		_library.add_animation(game_name, a)
	var half := _library.get_animation("Crawl").duplicate() as Animation
	for bone in LEG_BONES:
		var t := half.add_track(Animation.TYPE_SCALE_3D)
		half.track_set_path(t, NodePath(SKELETON_PATH + ":" + bone))
		var s := Vector3.ONE * HIDDEN_LEG_SCALE
		half.scale_track_insert_key(t, 0.0, s)
		half.scale_track_insert_key(t, half.length, s)
	half.loop_mode = Animation.LOOP_LINEAR
	_library.add_animation("CrawlHalf", half)
	return _library

## O Mixamo deixa o corpo andar para a frente no Crawl; o jogo move o corpo por código, então trava a posição do quadril.
static func _lock_hips(a: Animation) -> void:
	var path := NodePath(SKELETON_PATH + ":" + HIPS)
	for t in a.get_track_count():
		if a.track_get_path(t) == path and a.track_get_type(t) == Animation.TYPE_POSITION_3D and a.track_get_key_count(t) > 0:
			var first: Vector3 = a.track_get_key_value(t, 0)
			for k in a.track_get_key_count(t):
				var v: Vector3 = a.track_get_key_value(t, k)
				a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))
