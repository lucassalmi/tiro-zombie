extends "res://tools/tests/test_base.gd"
## Testa chão (dentro com colisão, fora só visual), névoa e barricada nos muros.

func _model_box(n: Node3D) -> AABB:
	var acc: Array = []
	_collect(n, Transform3D.IDENTITY, acc)
	var box: AABB = acc[0]
	for a in acc:
		box = box.merge(a)
	return box

func _collect(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		acc.append(t * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		_collect(c, t, acc)

func _initialize() -> void:
	await process_frame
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

	# névoa
	var env := (arena.lighting.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	check(env.fog_enabled, "névoa ligada")

	# muros: só a pedra, sem faixa amarela na borda de cima (o Lucas tirou)
	var walls := 0
	var striped := 0
	for body in arena.get_children():
		if body is StaticBody3D and body.get_meta("surface", "") == "stone":
			walls += 1
			var meshes := body.find_children("*", "MeshInstance3D", true, false)
			if meshes.size() != 1:
				striped += 1
	check(walls == 4, "quatro muros de pedra (%d)" % walls)
	check(striped == 0, "nenhum muro com faixa amarela por cima (%d com mais de uma malha)" % striped)

	# buracos no chão: um por boca de túnel, do jeito que o shader lê (x mínimo, z mínimo, x máximo, z máximo)
	var ground_mat: ShaderMaterial = arena.ground.material
	var holes: PackedVector4Array = ground_mat.get_shader_parameter("holes")
	check(ground_mat.get_shader_parameter("hole_count") == ArenaLayout.TUNNELS.size(), "o chão sabe quantos buracos tem (%s)" % str(ground_mat.get_shader_parameter("hole_count")))
	check(ground_mat.get_shader_parameter("hole_count") == 4, "quatro buracos")
	for i in ArenaLayout.TUNNELS.size():
		var rect := ArenaLayout.tunnel_hole_rect(ArenaLayout.TUNNELS[i])
		var want := Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)
		check(holes.size() > i and (holes[i] - want).length() < 0.001, "o buraco %d é o retângulo da escada (%s)" % [i, str(holes[i] if holes.size() > i else "faltando")])
	check(ground_mat.shader.code.contains("discard") and ArenaGround.MAX_HOLES >= ArenaLayout.TUNNELS.size(), "o shader fura o chão e cabem todos os buracos")
	check(not ground_mat.shader.code.contains("lane"), "sem faixa amarela pintada no chão (pedido do usuário)")

	# desempenho: props pequenos, árvores e o lado de fora não projetam sombra (só obstáculos e postes projetam; a cerca do muro tem teste próprio)
	var heavy := 0
	var n_fora := 0
	var n_dentro := 0
	for piece in arena.decor.get_children():
		n_fora += 1 if piece.get_meta("camada", "") == "fora" else 0
		n_dentro += 1 if piece.get_meta("camada", "") == "dentro" else 0
		if piece.get_meta("camada", "") in ["fora", "dentro"]:
			for g in piece.find_children("*", "GeometryInstance3D", true, false):
				if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					heavy += 1
	check(n_fora == ArenaLayout.OUTSIDE.size() and n_dentro == ArenaLayout.INSIDE_DECOR.size(), "peças de fora e props soltos marcados (%d e %d)" % [n_fora, n_dentro])
	check(heavy == 0, "decoração de fora e props soltos sem sombra (%d malhas projetando)" % heavy)
	var tree_heavy := 0
	for piece in arena.vegetation.get_children():
		if piece is Node3D and not (piece is MultiMeshInstance3D):
			for g in piece.find_children("*", "GeometryInstance3D", true, false):
				if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					tree_heavy += 1
	check(tree_heavy == 0, "árvores extras sem sombra (%d malhas projetando)" % tree_heavy)
	var obst_shadow := 0
	for body in arena.find_children("*", "StaticBody3D", true, false):
		for g in body.find_children("*", "GeometryInstance3D", true, false):
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				obst_shadow += 1
	check(obst_shadow > 0, "obstáculos continuam projetando sombra")

	# manchas de grama no chão (V.1)
	var np := ArenaLayout.GRASS_PATCHES.size()
	check(np >= 20 and np <= 35, "entre 20 e 35 manchas de grama (%d)" % np)
	var radii_ok := true
	for g in ArenaLayout.GRASS_PATCHES:
		if g.z < 2.5 or g.z > 7.0:
			radii_ok = false
	check(radii_ok, "raio de cada mancha entre 2,5 e 7 m")
	var covered := 0
	var total := 0
	var gx := -27.5
	while gx <= 27.5:
		var gz := -27.5
		while gz <= 27.5:
			total += 1
			if ArenaLayout.grass_cover(Vector3(gx, 0, gz)):
				covered += 1
			gz += 0.5
		gx += 0.5
	var frac := float(covered) / float(total)
	check(frac >= 0.40 and frac <= 0.60, "cerca de metade do chão é grama (%.2f)" % frac)
	check(ArenaLayout.GRASS_COVER_TARGET == 0.5, "alvo de cobertura 0,5")
	check(ArenaGround.PATCH_EDGE_JITTER <= 1.0, "borda irregular até 1 m")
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
			var g: Vector3 = ArenaLayout.GRASS_PATCHES[i]
			if not (is_equal_approx(v.x, g.x) and is_equal_approx(v.y, g.y) and is_equal_approx(v.z, g.z)):
				same = false
	check(same, "manchas do shader iguais às da tabela, item por item")

	# a terra se abrindo reaproveita este desenho nas placas, preso à posição de onde saíram
	check(gmat != null and gmat.shader.code.contains("instance uniform bool rest_xz"), "o chão aceita a posição de origem")
	check(arena.ground.get("material") == gmat, "o material do chão fica à mão")
	var own := 0
	for mi in arena.ground.find_children("*", "MeshInstance3D", true, false):
		own += int((mi as MeshInstance3D).get_instance_shader_parameter("rest_xz") == true)
	check(own == 0, "o chão da arena não usa a posição de origem")

	main.queue_free()
	await process_frame
	finish()
