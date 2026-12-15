extends "res://tools/tests/test_base.gd"
## Testa RigRequirements: confere ossos e animações que o código do jogo usa.

func _initialize() -> void:
	var anims: Array = []
	for a in RigRequirements.SOLDIER_ANIMS:
		anims.append(RigRequirements.ANIM_PREFIX + a)
	var soldier := _fake_model(Array(RigRequirements.SOLDIER_BONES), anims)
	var r := RigRequirements.missing(soldier, "soldier")
	check(r["bones"].is_empty(), "modelo completo tem todos os ossos (faltando: %s)" % [r["bones"]])
	check(r["anims"].is_empty(), "modelo completo tem todas as animações (faltando: %s)" % [r["anims"]])

	# o zumbi novo (zombie2) não usa o RigRequirements: o ZombieLook é conferido em test_zombie_look.gd
	var only_hips := _fake_model(["Hips"], [])
	r = RigRequirements.missing(only_hips, "soldier")
	check("Chest" in r["bones"], "modelo só com Hips: falta Chest")
	check("Wrist.R" in r["bones"], "modelo só com Hips: falta Wrist.R")
	check(not ("Hips" in r["bones"]), "modelo só com Hips: Hips não conta como faltando")
	check("Idle_Gun" in r["anims"], "modelo sem animações: falta Idle_Gun")

	var other_prefix := _fake_model([], ["Armature|Run"])
	r = RigRequirements.missing(other_prefix, "zombie")
	check("Armature" in r["prefixes"], "prefixo 'Armature' é reportado")
	check("Run" in r["anims"], "Run com prefixo diferente conta como faltando")

	check(RigRequirements.load_model("C:/nao/existe.glb") == null, "caminho inexistente devolve null")

	for n in [soldier, only_hips, other_prefix]:
		if n:
			n.free()
	finish()

func _fake_model(bones: Array, anims: Array) -> Node3D:
	var root := Node3D.new()
	var sk := Skeleton3D.new()
	for b in bones:
		sk.add_bone(b)
	root.add_child(sk)
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	for a in anims:
		lib.add_animation(a, Animation.new())
	ap.add_animation_library("", lib)
	root.add_child(ap)
	return root
