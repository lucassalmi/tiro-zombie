extends "res://tools/tests/test_base.gd"
## Testa o visual do zumbi novo: pele, roupa, altura, animações com nome do jogo e cache de materiais.

func _height(n: Node3D) -> float:
	var lo := 9999.0
	var hi := -9999.0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	return hi - lo

func _bone_angle(sk: Skeleton3D, bone: String) -> float:
	var i := sk.find_bone(bone)
	var rest := sk.get_bone_rest(i).basis.get_rotation_quaternion()
	return rest.angle_to(sk.get_bone_pose_rotation(i))

func _initialize() -> void:
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var got := {}
	var runner_ok := true
	for i in 200:
		got[ZombieLook.pick_skin(false, rng)] = true
		if ZombieLook.pick_skin(true, rng) != ZombieLook.RUNNER_SKIN:
			runner_ok = false
	check(runner_ok and ZombieLook.RUNNER_SKIN == "body", "corredor sempre com a pele body (olho azul)")
	check(not got.has("body") and got.has("body2") and got.has("body3"), "quem anda sorteia body2 e body3, nunca body")

	var z := ZombieLook.build("body2", "cloth3")
	get_root().add_child(z)
	await process_frame
	var h := _height(z)
	check(h >= 1.75 and h <= 1.95, "altura do zumbi entre 1,75 e 1,95 m (%.2f)" % h)
	var ap := z.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for n in ["Walk", "Run", "Idle", "Punch", "HitReact", "Death", "Crawl", "CrawlHalf"]:
		check(ap.has_animation(ZombieLook.anim_name(n)), "tem a animação " + n)
	for n in ZombieLook.LOOPED:
		var a := ap.get_animation(ZombieLook.anim_name(n))
		check(a != null and a.loop_mode == Animation.LOOP_LINEAR, n + " em loop")
	var sk := z.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	ap.play(ZombieLook.anim_name("Walk"))
	ap.advance(0.3)
	check(_bone_angle(sk, "mixamorig_LeftUpLeg") > 0.02, "Walk mexe o osso da coxa")
	ap.play(ZombieLook.anim_name("CrawlHalf"))
	ap.advance(0.2)
	var leg := sk.find_bone("mixamorig_LeftUpLeg")
	check(sk.get_bone_global_pose(leg).basis.get_scale().x < 0.05, "CrawlHalf some com a perna")
	ap.play(ZombieLook.anim_name("Crawl"))
	var hips := sk.find_bone("mixamorig_Hips")
	ap.advance(0.1)
	var z0 := sk.get_bone_pose_position(hips).z
	ap.advance(2.0)
	check(absf(sk.get_bone_pose_position(hips).z - z0) < 0.01, "Crawl não anda para a frente sozinho (corpo no lugar)")

	var a1 := ZombieLook.build("body", "cloth")
	var a2 := ZombieLook.build("body", "cloth")
	var b1 := ZombieLook.build("body2", "cloth2")
	get_root().add_child(a1)
	get_root().add_child(a2)
	get_root().add_child(b1)
	var ma := _skin_mat(a1)
	check(ma != null and ma == _skin_mat(a2), "mesma combinação divide o mesmo material (cache)")
	check(_skin_mat(b1) != ma, "pele diferente, material diferente")
	check(_cloth_mat(b1) != _cloth_mat(a1), "roupa diferente, material diferente")
	var bad := 0
	for mi in a1.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).layers != 2:
			bad += 1
	check(bad == 0, "todas as malhas na camada de render 2 (%d erradas)" % bad)
	var other_changed := _skin_mat(a2) == ma
	check(other_changed, "mudar o visual de um não mexe no outro")
	z.queue_free()
	a1.queue_free()
	a2.queue_free()
	b1.queue_free()
	await process_frame
	finish()

func _skin_mat(n: Node3D) -> Material:
	return (n.find_child(ZombieLook.SKIN_MESH, true, false) as MeshInstance3D).get_surface_override_material(0)

func _cloth_mat(n: Node3D) -> Material:
	return (n.find_child(ZombieLook.CLOTH_MESHES[0], true, false) as MeshInstance3D).get_surface_override_material(0)
