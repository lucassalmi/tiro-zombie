extends "res://tools/tests/test_base.gd"
## Testa a arena montada: muro com brechas, luzes do meio, lua, ambiente e chão com colisão.

func _initialize() -> void:
	await process_frame
	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var world: Node = main.get_node("World")
	var arena: Arena = main.arena
	check(arena != null and arena.get_parent() == world, "existe um nó Arena dentro do World")

	var h := ArenaLayout.HALF_SIZE
	var t := ArenaLayout.WALL_THICKNESS
	var limit := h + t
	# um corpo por trecho de muro: os quatro lados menos as brechas
	var trechos := 0
	for lado in ["norte", "sul", "oeste", "leste"]:
		trechos += Arena.wall_runs(lado, ArenaLayout.gates(), -limit, limit).size()
	var walls := arena.get_children().filter(func(c: Node) -> bool:
		return c is StaticBody3D and c.collision_layer == 1 and (c as Node3D).position.y > 0.1 and (c as Node3D).position.y < 2.0)
	check(walls.size() == trechos, "um corpo por trecho de muro (%d de %d)" % [walls.size(), trechos])
	check(trechos > 4, "o muro é cortado pelas brechas (%d trechos)" % trechos)

	# a boca de cada brecha não tem muro: o tiro e o zumbi passam
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	await physics_frame
	for g in ArenaLayout.gate_list():
		var dir: Vector3 = g["dir"]
		var meio: Vector3 = (g["pos"] as Vector3) - dir * ArenaLayout.GATE_DEPTH
		var q := PhysicsRayQueryParameters3D.create(meio - dir * 2.0 + Vector3(0, 1.0, 0), meio + dir * 2.0 + Vector3(0, 1.0, 0), 1)
		check(space.intersect_ray(q).is_empty(), "brecha do lado %s está aberta" % g["lado"])

	# textura de pedra (PBR) nos muros, repetindo a cada 4 m no mundo todo (sem esticar)
	for b in walls:
		var mi := (b as Node).get_child(1) as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		check(m != null and m.albedo_texture != null and m.normal_enabled and m.normal_texture != null and m.roughness_texture != null, "muro com textura de cor, relevo e aspereza")
		check(m != null and m.uv1_triplanar and m.uv1_world_triplanar and absf(m.uv1_scale.x - 0.25) < 0.001, "textura do muro em triplanar de mundo, 4 m por repetição")

	# luzes do meio: uma por linha da tabela do mapa
	var lights := arena.find_children("CenterLight*", "OmniLight3D", true, false)
	check(lights.size() == ArenaLayout.center_lights().size(), "uma luz do meio por linha da tabela (%d)" % lights.size())
	for pos in ArenaLayout.center_lights():
		var ok := false
		for l in lights:
			if (l as OmniLight3D).position.distance_to(pos + Vector3(0, ArenaLighting.LAMP_HEIGHT, 0)) < 0.01:
				ok = true
		check(ok, "luz do meio em %s" % str(pos))

	# luz vermelha em cada brecha
	check(arena.gate_lights.size() == ArenaLayout.gates().size(), "uma luz de emergência por brecha (%d)" % arena.gate_lights.size())

	var envs := arena.find_children("*", "WorldEnvironment", true, false)
	check(envs.size() == 1 and (envs[0] as WorldEnvironment).environment.glow_enabled, "WorldEnvironment com glow")
	var moons := arena.find_children("*", "DirectionalLight3D", true, false)
	check(moons.size() == 1 and (moons[0] as DirectionalLight3D).shadow_enabled, "lua com sombra")

	var floor_ok := false
	for c in arena.find_children("*", "StaticBody3D", true, false):
		if c.collision_layer == 1 and (c as Node3D).position.y == 0.0 and (c as Node3D).get_parent() is ArenaGround:
			floor_ok = true
	check(floor_ok, "chão com colisão na camada 1")

	main.queue_free()
	await process_frame
	finish()
