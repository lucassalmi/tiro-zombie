class_name RigRequirements
## O que o código do jogo exige de um modelo de personagem (ossos e animações),
## e uma função que confere um modelo contra essa lista.
## Usado por tools/rig_check.gd para testar modelos novos antes de colocar no jogo.

## Prefixo das animações nos modelos do Quaternius (o código do jogo usa este nome exato).
const ANIM_PREFIX := "CharacterArmature|"

## Ossos usados pelo IK dos braços e pela pose de deslizar (soldier_rig.gd / pose_overlay.gd).
const SOLDIER_BONES: PackedStringArray = [
	"Hips", "Abdomen", "Torso", "Chest", "Head",
	"UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R", "Wrist.L", "Wrist.R",
	"UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R", "Foot.L", "Foot.R",
	"Body", "Root",
]
## Animações que o soldado toca (soldier_rig.gd / player.gd).
const SOLDIER_ANIMS: PackedStringArray = ["Idle_Gun", "Run", "Run_Back", "Run_Left", "Run_Right", "Death"]
## Animações que o zumbi toca (zombie.gd).
const ZOMBIE_ANIMS: PackedStringArray = ["Idle", "Walk", "Run", "Punch", "HitReact", "Death"]

## Abre um modelo: res:// pelo importador do Godot; caminho absoluto .gltf/.glb em tempo de execução.
## Devolve null se não conseguir.
static func load_model(path: String) -> Node3D:
	if path.begins_with("res://"):
		if not ResourceLoader.exists(path):
			return null
		var scene := load(path) as PackedScene
		return scene.instantiate() as Node3D if scene else null
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

## role: "soldier" ou "zombie". Devolve {"bones", "anims", "prefixes"} (PackedStringArray cada).
## Animação só conta como presente com o nome exato ANIM_PREFIX + nome.
static func missing(model: Node, role: String) -> Dictionary:
	assert(role == "soldier" or role == "zombie", "role deve ser soldier ou zombie")
	var need_bones := SOLDIER_BONES if role == "soldier" else PackedStringArray()
	var need_anims := SOLDIER_ANIMS if role == "soldier" else ZOMBIE_ANIMS

	var have_bones := {}
	for sk in model.find_children("*", "Skeleton3D", true, false):
		for i in (sk as Skeleton3D).get_bone_count():
			have_bones[(sk as Skeleton3D).get_bone_name(i)] = true
	var have_anims := {}
	var prefixes := PackedStringArray()
	for ap in model.find_children("*", "AnimationPlayer", true, false):
		for a in (ap as AnimationPlayer).get_animation_list():
			have_anims[String(a)] = true
			var bar := String(a).find("|")
			if bar > 0:
				var p := String(a).substr(0, bar)
				if not p in prefixes:
					prefixes.append(p)

	var bones := PackedStringArray()
	for b in need_bones:
		if not have_bones.has(b):
			bones.append(b)
	var anims := PackedStringArray()
	for a in need_anims:
		if not have_anims.has(ANIM_PREFIX + a):
			anims.append(a)
	return {"bones": bones, "anims": anims, "prefixes": prefixes}
