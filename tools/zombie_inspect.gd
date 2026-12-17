extends SceneTree
## Inspeciona os mesmos modelos, escalas e animações usados no jogo.
## godot --headless --path . -s res://tools/zombie_inspect.gd

func _initialize() -> void:
	await process_frame
	var missing := 0
	for kind in Zombie.PROFILES:
		var profile: Dictionary = Zombie.PROFILES[kind]
		var model := ZombieLook.build(profile["model"], profile["height"])
		root.add_child(model)
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var player := model.get_node("AnimationPlayer") as AnimationPlayer
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		print("%s  %.2f m  %d HP  %d ossos  %d malhas" % [
			Zombie.Kind.keys()[kind], profile["height"], profile["hp"], skel.get_bone_count(), meshes.size()])
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			print("  %s  %.2f s  %d trilhas" % [clip, animation.length, animation.get_track_count()])
			for i in animation.get_track_count():
				var path := animation.track_get_path(i)
				if path.get_subname_count() != 1:
					continue
				var node := model.get_node_or_null(NodePath(path.get_concatenated_names()))
				if node != skel or skel.find_bone(path.get_subname(0)) < 0:
					printerr("    Trilha sem osso correspondente em %s  %s" % [clip, path])
					missing += 1
		model.free()
	print("Total de trilhas sem osso correspondente = ", missing)
	quit(1 if missing > 0 else 0)
