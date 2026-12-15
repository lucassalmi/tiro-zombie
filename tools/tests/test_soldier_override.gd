extends "res://tools/tests/test_base.gd"
## Testa SoldierRig.model_override (trocar o modelo do soldado só para teste).

func _initialize() -> void:
	await process_frame # sem isso o _ready dos nós não chega a rodar
	var override := RigRequirements.load_model("res://assets/models/soldier.glb")
	var with_override := SoldierRig.new()
	with_override.profile = "quaternius"
	with_override.model_override = override
	get_root().add_child(with_override)
	check(with_override.model == override, "rig usa o modelo passado em model_override")
	check(_override_materials(with_override.model) == 0, "modelo alternativo não é recolorido")

	var default_rig := SoldierRig.new()
	default_rig.profile = "quaternius"
	get_root().add_child(default_rig)
	check(default_rig.model != null, "rig sem override cria um modelo")
	check(default_rig.model.scene_file_path == "res://assets/models/soldier.glb", "rig sem override continua usando soldier.glb")
	check(_override_materials(default_rig.model) > 0, "soldado padrão continua recolorido")

	with_override.free()
	default_rig.free()
	finish()

func _override_materials(model: Node) -> int:
	var n := 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			if m.get_surface_override_material(i) != null:
				n += 1
	return n
