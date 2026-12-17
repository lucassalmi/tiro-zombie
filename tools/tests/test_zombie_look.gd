extends "res://tools/tests/test_base.gd"
## Os cinco modelos precisam de textura, escala e clipes que movimentem seu próprio esqueleto.

func _height(model: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	return hi - lo

func _initialize() -> void:
	await process_frame
	for kind in Zombie.PROFILES:
		_check_model(kind)
	await process_frame
	finish()

func _check_model(kind: Zombie.Kind) -> void:
	var profile: Dictionary = Zombie.PROFILES[kind]
	var label := Zombie.Kind.keys()[kind] as String
	var model := ZombieLook.build(profile["model"], profile["height"])
	var copy := ZombieLook.build(profile["model"], profile["height"])
	root.add_child(model)
	root.add_child(copy)
	var ap := model.get_node("AnimationPlayer") as AnimationPlayer
	var other := copy.get_node("AnimationPlayer") as AnimationPlayer
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	check(is_equal_approx(_height(model), profile["height"]), label + " na escala do jogo")
	check(ap.get_animation_library("z") == other.get_animation_library("z"), label + " compartilha a biblioteca")
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), label + " tem malhas")
	for mesh in meshes:
		check(mesh.layers == ZombieLook.RENDER_LAYER, label + " na camada da lanterna")
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as StandardMaterial3D
			check(mat != null and mat.albedo_texture != null, label + " com textura")
			check(mat == copy.get_node(model.get_path_to(mesh)).get_active_material(i), label + " compartilha material")

	var clips := ["Rise", "Walk", "Run", "Idle", "Attack", "HitReact", "Death"]
	if kind != Zombie.Kind.DOG:
		clips.append_array(["Crawl", "CrawlHalf"])
	for clip in clips:
		var a := ap.get_animation(ZombieLook.anim_name(clip))
		check(a != null and a.length > 0.3, label + " tem " + clip)
		if a == null:
			continue
		var loops: bool = clip in ["Walk", "Run", "Idle", "Crawl", "CrawlHalf"]
		check((a.loop_mode == Animation.LOOP_LINEAR) == loops, label + " repetição de " + clip)
		var animated := 0
		for i in a.get_track_count():
			var path := a.track_get_path(i)
			if path.get_subname_count() == 1 and sk.find_bone(path.get_subname(0)) >= 0 and a.track_get_key_count(i) > 1:
				animated += 1
		check(animated >= 3, label + " movimenta o esqueleto em " + clip)

	ap.play(ZombieLook.anim_name("Run"))
	var leg := sk.find_bone("HipL" if kind == Zombie.Kind.DOG else "mixamorig_LeftUpLeg")
	ap.advance(0.05)
	var pose := sk.get_bone_pose_rotation(leg)
	ap.advance(0.18)
	check(pose.angle_to(sk.get_bone_pose_rotation(leg)) > 0.02, label + " movimenta a perna na corrida")
	check(not other.is_playing(), label + " tem reprodução independente")
	if kind != Zombie.Kind.DOG:
		var hips := sk.find_bone("mixamorig_Hips")
		for clip in ["Walk", "Run", "Crawl"]:
			ap.play(ZombieLook.anim_name(clip))
			ap.seek(0.0, true)
			var start := sk.get_bone_pose_position(hips)
			ap.seek(ap.current_animation_length - 0.001, true)
			check(absf(sk.get_bone_pose_position(hips).z - start.z) < 0.03, label + " sem avanço extra em " + clip)
		ap.play(ZombieLook.anim_name("CrawlHalf"))
		ap.advance(0.2)
		check(sk.get_bone_global_pose(leg).basis.get_scale().x < 0.05, label + " esconde as pernas ao rastejar")
	model.queue_free()
	copy.queue_free()
