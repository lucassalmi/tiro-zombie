extends "res://tools/tests/test_base.gd"
## A caixa de munição que cai dos infectados: modelo militar, mesmo brilho e mesmo movimento de antes.
## Rodar com: --fixed-fps 60

func _initialize() -> void:
	await process_frame
	var pickup := Pickup.new()
	pickup.kind = "ammo"
	get_root().add_child(pickup)

	var boxes := 0
	var meshes := pickup.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		if (mi as MeshInstance3D).mesh is BoxMesh:
			boxes += 1
	check(boxes == 0, "nenhuma caixa feita em código (%d)" % boxes)
	var piece := pickup.find_child("municao", true, false) as Node3D
	check(piece != null and not meshes.is_empty(), "tem a caixa de munição do posto")
	var size := SoldierRig._local_aabb(pickup).size
	var longest := maxf(size.x, maxf(size.y, size.z))
	check(longest >= 0.45 and longest <= 0.55, "do tamanho de uma caixa de ~50 cm (%.2f)" % longest)

	var dark := 0
	for mi in meshes:
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_active_material(i) as BaseMaterial3D
			if m == null or m.metallic > 0.0:
				dark += 1
	check(dark == 0, "nada de metal: de noite a caixa não vira um bloco preto (%d)" % dark)

	var glow := pickup.find_children("*", "OmniLight3D", true, false)
	check(glow.size() == 1, "um brilho só (%d)" % glow.size())
	if not glow.is_empty():
		var l := glow[0] as OmniLight3D
		check(l.light_color.is_equal_approx(Color(1.0, 0.85, 0.3)), "brilho amarelo de sempre (%s)" % l.light_color)
		check(is_equal_approx(l.light_energy, 1.0) and is_equal_approx(l.omni_range, 2.2), "mesma força e alcance (%.2f, %.2f)" % [l.light_energy, l.omni_range])
		check(is_equal_approx(l.position.y, 0.6), "mesma altura do brilho (%.2f)" % l.position.y)

	if piece != null:
		await process_frame
		var turn := piece.global_basis.get_rotation_quaternion()
		var low := piece.global_position.y
		var high := low
		for i in 60:
			await process_frame
			low = minf(low, piece.global_position.y)
			high = maxf(high, piece.global_position.y)
		check(turn.angle_to(piece.global_basis.get_rotation_quaternion()) > 0.5, "continua girando")
		check(high - low >= 0.05, "continua subindo e descendo (%.3f m)" % (high - low))

	pickup.queue_free()
	await process_frame
	finish()
