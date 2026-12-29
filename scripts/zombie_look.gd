class_name ZombieLook
extends RefCounted
## Visual dos zumbis: 5 modelos do Sketchfab (o magro de olho vermelho é quem corre, o inchado estoura) com o esqueleto do
## Mixamo e as animações com os nomes do jogo (Walk, Run, Idle, Punch, HitReact, Death, Crawl, CrawlHalf).
## Materiais, animações e medidas são feitos uma vez só e divididos por todos os zumbis.

const MODEL_DIR := "res://assets/models/zombies/"
const ANIM_DIR := MODEL_DIR + "anims/"
## Uma linha por modelo: material do arquivo -> parte (nome das texturas), partes recortadas pela
## transparência (e o corte de cada uma), no magro a parte cujos olhos brilham e no estourador o material que incha.
const MODELS := {
	"magro": {"parts": {"object_0": "pele", "object_1": "cabelo"}, "cut": {"cabelo": 0.17}, "eyes": "pele"},
	"homem": {"parts": {"Body": "pele", "Top": "camisa", "Bottom": "calca", "Hair": "cabelo"}, "cut": {"cabelo": 0.5}},
	"mulher": {"parts": {"Body": "pele", "Top": "camisa", "Bottom": "calca", "Hair": "cabelo"}, "cut": {"cabelo": 0.5}},
	"hazmat": {"parts": {"HazMatSuit": "roupa", "ZombieHead": "cabeca"}, "cut": {"roupa": 0.18}},
	"estourador": {"parts": {"Estouradormat": "pele"}, "cut": {}, "swells": true},
}
const RUNNER_MODEL := "magro" # quem corre
const WALKER_MODELS := ["homem", "mulher", "hazmat"]
const BURSTER_MODEL := "estourador" # fora do sorteio: quem decide é o main
const SWELL_SHADER := preload("res://scripts/zombie_swell.gdshader")
const TARGET_HEIGHT := 1.85
## Onde o tronco fica deitado no fim da morte, no espaço do zumbi (cai de costas). A poça nasce ali.
const TORSO := Vector3(0.0, 0.0, 1.15)
const LIB := "z"
const ANIMS := {"Walk": "walk", "Run": "run", "Idle": "idle", "Punch": "punch", "HitReact": "hit", "Death": "death", "Crawl": "crawl"}
const LOOPED := ["Walk", "Run", "Idle", "Crawl", "CrawlHalf"]
const MIXAMO_ANIM := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const SKELETON_PATH := "%GeneralSkeleton"
const HIPS := "Hips"
const HEAD := "Head"
const NECK := "Neck"
const LEG_BONES := ["LeftUpperLeg", "RightUpperLeg"]
const HIDDEN_LEG_SCALE := 0.01 # escala das coxas em CrawlHalf (some com as pernas)
## Dedos da horda parados: são 40 dos 65 ossos e não se veem da câmera de cima. Nomes do perfil humanoide.
const FINGER_WORDS: Array[String] = ["Thumb", "Index", "Middle", "Ring", "Little"]
const FLAT_ROUGHNESS := 0.6 # parte sem textura de aspereza (o cabelo do magro)
const EYE_GLOW := 8.0 # força do brilho dos olhos do magro (com 4 quase não se via da câmera de cima)
## Altura do quadril / altura do corpo no zumbi para o qual RUN_ANIM_SPEED e WALK_ANIM_SPEED foram acertados.
const REF_HIPS_RATIO := 0.453
const RENDER_LAYER := 2 # a lanterna só ilumina esta camada

static var _scenes := {}
static var _sizes := {} # modelo -> {"scale", "stride"}
static var _materials := {}
static var _library: AnimationLibrary

## Quem corre é sempre o magro; quem anda sorteia um dos outros.
static func pick_model(runner: bool, rng: RandomNumberGenerator) -> String:
	if runner:
		return RUNNER_MODEL
	return WALKER_MODELS[rng.randi() % WALKER_MODELS.size()]

static func anim_name(n: String) -> String:
	return LIB + "/" + n

## Modelo pronto: altura certa, material de cada parte, camada de render 2 e um AnimationPlayer com a biblioteca do jogo.
static func build(model_name: String) -> Node3D:
	var root := _scene(model_name).instantiate() as Node3D
	root.scale = Vector3.ONE * _size(model_name, root)["scale"]
	var parts: Dictionary = MODELS[model_name]["parts"]
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.layers = RENDER_LAYER
		for s in mi.mesh.get_surface_count():
			var source := mi.mesh.surface_get_material(s)
			var part: String = parts.get(source.resource_name if source != null else "", "")
			if part == "":
				push_error("ZombieLook: material fora da tabela em %s, superfície %d" % [model_name, s])
				continue
			mi.set_surface_override_material(s, _material(model_name, part))
	var players := root.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer
	if players.is_empty():
		ap = AnimationPlayer.new()
		root.add_child(ap)
	else:
		ap = players[0]
	if ap.has_animation_library(LIB):
		ap.remove_animation_library(LIB)
	ap.add_animation_library(LIB, _get_library())
	if MODELS[model_name].has("eyes"):
		ZombieEyeBeam.attach(root, root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	return root

## Monta cada modelo uma vez e joga fora: carrega texturas e animações e mede antes do primeiro zumbi,
## para o jogo não engasgar (até 0,2 s) quando cada um aparecer.
## O do estourador tem shader próprio: com `parent`, um fica meio segundo escondido debaixo do chão, sendo desenhado.
static func prewarm(parent: Node3D = null) -> void:
	for model_name in MODELS:
		build(model_name).free()
	if parent == null:
		return
	var holder := Node3D.new()
	holder.name = "SwellWarmUp"
	holder.position.y = -8.0
	parent.add_child(holder)
	holder.add_child(build(BURSTER_MODEL))
	parent.get_tree().create_timer(0.5).timeout.connect(holder.queue_free)

## Quanto o passo do modelo é maior ou menor que o do zumbi de referência: a perna manda na velocidade dos pés.
static func stride(model_name: String) -> float:
	if not _sizes.has(model_name):
		var root := _scene(model_name).instantiate() as Node3D
		_size(model_name, root)
		root.free()
	return _sizes[model_name]["stride"]

static func _scene(model_name: String) -> PackedScene:
	if not _scenes.has(model_name):
		_scenes[model_name] = load(MODEL_DIR + "%s/%s.fbx" % [model_name, model_name])
	return _scenes[model_name]

## Escala que deixa o modelo com TARGET_HEIGHT e a passada dele, medidas uma vez num modelo recém-criado.
static func _size(model_name: String, root: Node3D) -> Dictionary:
	if _sizes.has(model_name):
		return _sizes[model_name]
	var scale := TARGET_HEIGHT / model_height(root)
	var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hips := (_to_root(skel, root) * skel.get_bone_global_rest(skel.find_bone(HIPS))).origin.y
	_sizes[model_name] = {"scale": scale, "stride": hips * scale / (REF_HIPS_RATIO * TARGET_HEIGHT)}
	return _sizes[model_name]

## Altura do corpo preso aos ossos (como a placa de vídeo desenha), em repouso e sem a escala do nó raiz:
## a caixa da malha não serve, porque é a de antes dos ossos (deitada e minúscula).
static func model_height(root: Node3D) -> float:
	var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var to_root := _to_root(skel, root)
	var lo := 9999.0
	var hi := -9999.0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var binds: Array[Transform3D] = []
		for j in mi.skin.get_bind_count():
			var bone_name := mi.skin.get_bind_name(j)
			var bone := skel.find_bone(bone_name) if bone_name != &"" else mi.skin.get_bind_bone(j)
			binds.append(to_root * skel.get_bone_global_rest(bone) * mi.skin.get_bind_pose(j))
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / verts.size()
			for i in verts.size():
				var y := 0.0
				for k in per:
					var w := weights[i * per + k]
					if w > 0.0:
						y += (binds[bones[i * per + k]] * verts[i]).y * w
				lo = minf(lo, y)
				hi = maxf(hi, y)
	return hi - lo

## Onde o esqueleto fica dentro do modelo.
static func _to_root(skel: Skeleton3D, root: Node3D) -> Transform3D:
	var to_root := Transform3D.IDENTITY
	var n: Node = skel
	while n != null and n != root:
		if n is Node3D:
			to_root = (n as Node3D).transform * to_root
		n = n.get_parent()
	return to_root

static func _material(model_name: String, part: String) -> Material:
	var key := model_name + "/" + part
	if _materials.has(key):
		return _materials[key]
	var row: Dictionary = MODELS[model_name]
	var base := MODEL_DIR + key
	if row.get("swells", false):
		_materials[key] = _swell_material(base)
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(base + "_cor.png")
	if ResourceLoader.exists(base + "_normal.png"):
		mat.normal_enabled = true
		mat.normal_texture = load(base + "_normal.png")
	if ResourceLoader.exists(base + "_aspereza.png"):
		mat.roughness_texture = load(base + "_aspereza.png")
		mat.roughness = 1.0
	else:
		mat.roughness = FLAT_ROUGHNESS
	mat.metallic = 0.0
	if row["cut"].has(part):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = row["cut"][part]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if row.get("eyes", "") == part:
		mat.emission_enabled = true
		mat.emission_texture = load(base + "_brilho.png")
		mat.emission_energy_multiplier = EYE_GLOW
	_materials[key] = mat
	return mat

static func _swell_material(base: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SWELL_SHADER
	for pair in [["albedo_tex", "_cor"], ["normal_tex", "_normal"], ["rough_tex", "_aspereza"], ["mask_tex", "_mascara"]]:
		mat.set_shader_parameter(pair[0], load(base + pair[1] + ".png"))
	return mat

static func _get_library() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	for game_name in ANIMS:
		var sc := (load(ANIM_DIR + ANIMS[game_name] + ".fbx") as PackedScene).instantiate()
		var src := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := src.get_animation(MIXAMO_ANIM).duplicate() as Animation
		var shift := _armature_shift(a, (sc.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).motion_scale)
		sc.free()
		_drop_other_tracks(a)
		_drop_finger_tracks(a)
		_shift_hips(a, shift)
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

## O arquivo do Mixamo guarda o quadril fora do centro e desfaz isso com uma faixa do nó do esqueleto antigo,
## que os modelos não têm. Devolve essa correção na unidade das faixas de posição (a do motion_scale).
## Sem ela o corpo aparece uns 65 cm à frente do ponto do zumbi, onde o tiro acerta.
static func _armature_shift(a: Animation, motion_scale: float) -> Vector3:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and not String(a.track_get_path(t)).begins_with(SKELETON_PATH + ":") and a.track_get_key_count(t) > 0:
			var v: Vector3 = a.track_get_key_value(t, 0)
			return Vector3(v.x, 0.0, v.z) / motion_scale
	return Vector3.ZERO

static func _drop_other_tracks(a: Animation) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		if not String(a.track_get_path(t)).begins_with(SKELETON_PATH + ":"):
			a.remove_track(t)

static func is_finger_bone(bone: String) -> bool:
	return FINGER_WORDS.any(func(word: String) -> bool: return bone.contains(word))

static func _drop_finger_tracks(a: Animation) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		if is_finger_bone(String(a.track_get_path(t)).get_slice(":", 1)):
			a.remove_track(t)

## A faixa que move o quadril, ou -1.
static func _hips_track(a: Animation) -> int:
	var path := NodePath(SKELETON_PATH + ":" + HIPS)
	for t in a.get_track_count():
		if a.track_get_path(t) == path and a.track_get_type(t) == Animation.TYPE_POSITION_3D and a.track_get_key_count(t) > 0:
			return t
	return -1

static func _shift_hips(a: Animation, shift: Vector3) -> void:
	var t := _hips_track(a)
	if t < 0:
		return
	for k in a.track_get_key_count(t):
		a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + shift)

## O Mixamo deixa o corpo andar para a frente no Crawl; o jogo move o corpo por código, então trava a posição do quadril.
static func _lock_hips(a: Animation) -> void:
	var t := _hips_track(a)
	if t < 0:
		return
	var first: Vector3 = a.track_get_key_value(t, 0)
	for k in a.track_get_key_count(t):
		var v: Vector3 = a.track_get_key_value(t, k)
		a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))
