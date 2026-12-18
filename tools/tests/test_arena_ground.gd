extends "res://tools/tests/test_base.gd"
## Testa o chão: dentro com colisão, fora só visual e escuro, névoa ligada,
## manchas de grama coerentes com a tabela do mapa e decoração sem sombra.

func _initialize() -> void:
	await process_frame
	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	await physics_frame
	var arena: Arena = main.arena
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state

	# chão de dentro sólido, de fora sem colisão
	var q_in := PhysicsRayQueryParameters3D.create(Vector3(10, 2, 10), Vector3(10, -2, 10), 1)
	check(not space.intersect_ray(q_in).is_empty(), "chão de dentro tem colisão (camada 1)")
	var q_out := PhysicsRayQueryParameters3D.create(Vector3(40, 2, 40), Vector3(40, -2, 40), 1)
	check(space.intersect_ray(q_out).is_empty(), "chão de fora não tem colisão")
	var out_visual := arena.ground.get_node_or_null("OutsideGround")
	check(out_visual != null and out_visual.find_children("*", "CollisionObject3D", true, false).is_empty(), "existe chão de fora visual, sem colisão")
	# fora do muro é escuridão: chão quase preto e sem sombra
	var escuro := true
	for mi in out_visual.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m == null or m.albedo_color.get_luminance() > 0.02:
			escuro = false
		if (mi as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			escuro = false
	check(escuro, "o chão de fora é quase preto e não projeta sombra")

	var env := (arena.lighting.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	check(env.fog_enabled, "névoa ligada")

	# desempenho: enfeite solto e cenário não projetam sombra; as peças com colisão projetam
	var heavy := 0
	var soltos := 0
	for piece in arena.decor.get_children():
		if piece.get_meta("camada", "") != "enfeite":
			continue
		soltos += 1
		for g in piece.find_children("*", "GeometryInstance3D", true, false):
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				heavy += 1
	var esperados: int = ArenaLayout.pieces().size() - ArenaLayout.obstacles().size()
	check(soltos == esperados, "enfeites soltos marcados (%d de %d)" % [soltos, esperados])
	check(heavy == 0, "enfeite solto sem sombra (%d malhas projetando)" % heavy)
	var obst_shadow := 0
	for body in arena.find_children("*", "StaticBody3D", true, false):
		for g in body.find_children("*", "GeometryInstance3D", true, false):
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				obst_shadow += 1
	check(obst_shadow > 0, "as peças com colisão continuam projetando sombra")

	# manchas de grama: a tabela do mapa chega inteira no shader
	var np := ArenaLayout.grass_patches().size()
	check(np > 0 and np <= ArenaGround.MAX_PATCHES, "manchas de grama cabem no shader (%d de %d)" % [np, ArenaGround.MAX_PATCHES])
	var gmat: ShaderMaterial = null
	for mi in arena.ground.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() is StaticBody3D:
			gmat = (mi as MeshInstance3D).material_override as ShaderMaterial
	check(gmat != null and int(gmat.get_shader_parameter("patch_count")) == np, "shader recebe a mesma quantidade de manchas")
	var arr = gmat.get_shader_parameter("patches") if gmat != null else null
	var same: bool = arr != null and arr.size() >= np
	if same:
		for i in np:
			var v: Vector4 = arr[i]
			var g: Vector3 = ArenaLayout.grass_patches()[i]
			if not (is_equal_approx(v.x, g.x) and is_equal_approx(v.y, g.y) and is_equal_approx(v.z, g.z)):
				same = false
	check(same, "manchas do shader iguais às da tabela, item por item")
	main.queue_free()
	await process_frame

	# o estacionamento usa o piso liso: o cenário do mapa é que desenha o asfalto
	Main.chosen_map = "mercado"
	ArenaLayout.use("mercado")
	check(ArenaLayout.ground_style() == "asfalto_liso", "o estacionamento usa piso liso")
	var m2: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(m2)
	await process_frame
	await physics_frame
	var cen: Node = m2.arena.get_node_or_null("Cenario")
	check(cen != null, "o mapa do mercado monta o cenário")
	var corpos: int = cen.find_children("*", "StaticBody3D", false, false).size() if cen else 0
	check(corpos > 20, "o cenário ganhou caixas de colisão (%d)" % corpos)
	var espaco: PhysicsDirectSpaceState3D = m2.get_world_3d().direct_space_state
	var qp := PhysicsRayQueryParameters3D.create(
		ArenaLayout.spawn_point() + Vector3(0, 2, 0), ArenaLayout.spawn_point() + Vector3(0, -2, 0), 1)
	check(not espaco.intersect_ray(qp).is_empty(), "tem chão onde o soldado nasce")
	m2.queue_free()
	await process_frame
	Main.chosen_map = "base"
	ArenaLayout.use("base")
	finish()
