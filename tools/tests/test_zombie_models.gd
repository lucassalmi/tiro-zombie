extends "res://tools/tests/test_base.gd"
## Os 5 zumbis e as 7 animações entram com o mesmo mapa de ossos, com texturas leves e créditos.

const DIR := "res://assets/models/zombies/"
const NAMES := ["magro", "homem", "mulher", "hazmat", "estourador"]
const CREDITED := ["magro", "homem", "mulher", "hazmat"] # o do estourador entra com os créditos, no fim
const ANIMS := ["walk", "run", "idle", "punch", "hit", "death", "crawl"]
const BONES := ["Hips", "Head", "LeftUpperLeg", "LeftToes", "LeftHand", "LeftUpperArm"]
const SKELETON := "GeneralSkeleton"
const ARMATURE := "Zombie_v1" # sobra do arquivo do Mixamo: o ZombieLook tira ao montar as animações
const AUTHORS := ["Mehdi Shahsavan", "LokitoBlu", "LxNazarov"]
const MAX_TEXTURE := 1024
const VRAM := 2 # compress/mode do Godot

func _check_model(n: String) -> void:
	var path := DIR + "%s/%s.fbx" % [n, n]
	check(ResourceLoader.exists(path), "%s: o modelo existe" % n)
	if not ResourceLoader.exists(path):
		return
	var model := (load(path) as PackedScene).instantiate()
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	check(skeletons.size() == 1, "%s: um esqueleto só (%d)" % [n, skeletons.size()])
	var skel := skeletons[0] as Skeleton3D
	check(skel.name == SKELETON, "%s: o esqueleto chama %s (%s)" % [n, SKELETON, skel.name])
	for bone in BONES:
		check(skel.find_bone(bone) >= 0, "%s: tem o osso %s" % [n, bone])
	# as pontas (dedos, topo da cabeça) ficam com o nome do Mixamo: o perfil humanoide não tem esses ossos
	var old := 0
	for i in skel.get_bone_count():
		var bone := skel.get_bone_name(i)
		if bone.begins_with("mixamorig") and not (bone.ends_with("_End") or bone.ends_with("4")):
			old += 1
	check(old == 0, "%s: nenhum osso do corpo com o nome do Mixamo (%d)" % [n, old])
	model.free()

func _check_anim(n: String) -> void:
	var path := DIR + "anims/%s.fbx" % n
	check(ResourceLoader.exists(path), "%s: a animação existe" % n)
	if not ResourceLoader.exists(path):
		return
	var scene := (load(path) as PackedScene).instantiate()
	var player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	check(player.has_animation("mixamo_com"), "%s: tem a animação mixamo_com" % n)
	if player.has_animation("mixamo_com"):
		var anim := player.get_animation("mixamo_com")
		var outside := 0
		var hips := false
		for t in anim.get_track_count():
			var track := String(anim.track_get_path(t))
			if not track.begins_with("%" + SKELETON + ":") and track != ARMATURE:
				outside += 1
			if track == "%" + SKELETON + ":Hips":
				hips = true
		check(outside == 0, "%s: todas as trilhas são do %s (%d fora)" % [n, SKELETON, outside])
		check(hips, "%s: tem a trilha do quadril" % n)
	scene.free()

func _textures(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "png":
			found.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_textures(dir.path_join(sub)))
	return found

func _check_textures() -> void:
	var all := _textures(DIR.trim_suffix("/"))
	check(all.size() >= 30, "as texturas dos zumbis estão na pasta (%d)" % all.size())
	for path in all:
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		check(image.get_width() <= MAX_TEXTURE and image.get_height() <= MAX_TEXTURE, "%s: até %d (%dx%d)" % [path.get_file(), MAX_TEXTURE, image.get_width(), image.get_height()])
		var cfg := ConfigFile.new()
		cfg.load(path + ".import")
		var ok: bool = cfg.get_value("params", "compress/mode", -1) == VRAM and cfg.get_value("params", "mipmaps/generate", false)
		if path.ends_with("_normal.png"):
			ok = ok and cfg.get_value("params", "compress/normal_map", 0) == 1
		check(ok, "%s: importada para o jogo (vídeo, mipmaps e mapa de relevo)" % path.get_file())

func _check_credits() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	for n in CREDITED:
		check(credits.contains("assets/models/zombies/%s/" % n), "créditos: %s" % n)
	check(credits.contains("assets/models/zombies/anims/"), "créditos: as animações")
	for author in AUTHORS:
		check(credits.contains(author), "créditos: %s" % author)

func _check_old_zombie_gone() -> void:
	check(not ResourceLoader.exists("res://assets/models/zombie2/zombie.fbx"), "o zumbi antigo saiu do jogo")
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt").to_lower()
	check(not credits.contains("zombie2") and not credits.contains("cgtrader"), "créditos sem o zumbi antigo")

func _initialize() -> void:
	await process_frame
	for n in NAMES:
		_check_model(n)
	for n in ANIMS:
		_check_anim(n)
	_check_textures()
	_check_credits()
	_check_old_zombie_gone()
	finish()
