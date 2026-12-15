extends "res://tools/tests/test_base.gd"
## Testa a tabela de obstáculos: folgas, colisão por altura (tiro) e nascimento fora deles.

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await physics_frame
	await physics_frame
	var obs: Array = ArenaLayout.OBSTACLES
	check(obs.size() == 4, "4 obstáculos na tabela (tem %d)" % obs.size())
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "tall").size() == 2, "2 obstáculos altos")
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "low").size() == 2, "2 obstáculos baixos")

	# folgas
	for i in obs.size():
		var o: Dictionary = obs[i]
		var p: Vector3 = o["pos"]
		var r := ArenaLayout.footprint_radius(o)
		var wall_gap := ArenaLayout.HALF_SIZE - maxf(absf(p.x), absf(p.z)) - r
		check(wall_gap >= ArenaLayout.WALL_CLEARANCE, "%s: folga do muro %.1f m" % [o["id"], wall_gap])
		for j in range(i + 1, obs.size()):
			var q: Dictionary = obs[j]
			var gap := (o["pos"] as Vector3).distance_to(q["pos"]) - r - ArenaLayout.footprint_radius(q)
			check(gap >= ArenaLayout.WALL_CLEARANCE, "%s e %s: folga %.1f m" % [o["id"], q["id"], gap])
		for l in ArenaLayout.CENTER_LIGHTS:
			var lg := p.distance_to(l) - r
			check(lg >= ArenaLayout.LIGHT_CLEARANCE, "%s longe da luz em %s (%.1f m)" % [o["id"], str(l), lg])

	# tiro na altura de 1,35 m (máscara 1): alto para, baixo deixa passar
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for o in obs:
		var c: Vector3 = o["pos"]
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(-3, 1.35, 0), c + Vector3(3, 1.35, 0), 1)
		var hit := space.intersect_ray(q)
		if o["height"] == "tall":
			check(not hit.is_empty(), "%s (alto): o tiro bate" % o["id"])
		else:
			check(hit.is_empty(), "%s (baixo): o tiro passa por cima" % o["id"])

	check(ArenaLayout.is_blocked((obs[0]["pos"] as Vector3), 0.0), "o centro do primeiro obstáculo está bloqueado")
	check(not ArenaLayout.is_blocked(Vector3.ZERO, 0.0), "o centro do mapa não está bloqueado")

	# nascimento
	var bad := 0
	var near := 0
	for i in 500:
		var p: Vector3 = main._pick_spawn_point()
		if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			bad += 1
		if p.distance_to(main.player.global_position) <= 13.0:
			near += 1
	check(bad == 0, "nenhum nascimento dentro de obstáculo (%d)" % bad)
	check(near == 0, "todos os nascimentos a mais de 13 m do soldado (%d perto)" % near)

	main.queue_free()
	await process_frame
	finish()
