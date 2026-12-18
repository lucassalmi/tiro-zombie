extends "res://tools/tests/test_base.gd"
## Testa as tabelas dos dois mapas: nada montado em cima de nada, brechas livres, espaço
## para o soldado nascer, modelos existentes, e a colisão certa por altura (tiro em pé).

func _initialize() -> void:
	await process_frame
	check(ArenaLayout.MAP_IDS.size() >= 2, "pelo menos dois mapas (%d)" % ArenaLayout.MAP_IDS.size())

	for id in ArenaLayout.MAP_IDS:
		var problemas := MapCheck.problems(String(id))
		check(problemas.is_empty(), "%s sem problemas de tabela: %s" % [id, ", ".join(problemas)])
		var info := ArenaLayout.map_info(String(id))
		check(info.has("nome") and info.has("linha"), "%s tem nome e descrição" % id)
		check(ArenaLayout.gates().size() >= 4, "%s tem pelo menos 4 brechas (%d)" % [id, ArenaLayout.gates().size()])
		check(ArenaLayout.pieces().size() > 0, "%s tem peças no pátio" % id)

	# as brechas são distribuídas: nenhum lado fica sem saída em nenhum mapa
	for id in ArenaLayout.MAP_IDS:
		ArenaLayout.use(String(id))
		var lados := {}
		for g in ArenaLayout.gates():
			lados[g["lado"]] = true
		check(lados.size() >= 3, "%s: brechas em pelo menos 3 lados (%d)" % [id, lados.size()])

	# colisão por altura, no mapa montado
	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var altos := 0
	var baixos := 0
	for o in ArenaLayout.obstacles():
		var c: Vector3 = o["pos"]
		var alta: bool = o["colisao"] == "alta"
		var y := Player.GUN_HEIGHT
		var raio := ArenaLayout.footprint_radius(o) + 2.0
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(-raio, y, 0), c + Vector3(raio, y, 0), 1)
		var bateu := not space.intersect_ray(q).is_empty()
		if alta:
			altos += 1
			check(bateu, "%s (alta): o tiro em pé bate" % o["id"])
		else:
			baixos += 1
			# baixo: o tiro em pé passa, mas o tiro agachado bate
			var qa := PhysicsRayQueryParameters3D.create(
				c + Vector3(-raio, Player.CROUCH_GUN_HEIGHT, 0), c + Vector3(raio, Player.CROUCH_GUN_HEIGHT, 0), 1)
			check(not space.intersect_ray(qa).is_empty(), "%s (baixa): o tiro agachado bate" % o["id"])
	check(altos > 0 and baixos > 0, "o mapa tem peças altas e baixas (%d e %d)" % [altos, baixos])

	# nascimento da horda: sempre numa brecha, nunca dentro de peça, nunca em cima do soldado
	var dentro := 0
	var perto := 0
	var fora_da_brecha := 0
	var brechas: Array = main.arena.gates()
	for i in 400:
		var p: Vector3 = main._pick_spawn_point()
		if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			dentro += 1
		if p.distance_to(main.player.global_position) <= 10.0:
			perto += 1
		var achou := false
		for g in brechas:
			if p.distance_to(g["pos"]) <= float(g["largura"]):
				achou = true
		if not achou:
			fora_da_brecha += 1
	check(dentro == 0, "nenhum nascimento dentro de peça (%d)" % dentro)
	check(perto == 0, "nenhum nascimento a menos de 10 m do soldado (%d)" % perto)
	check(fora_da_brecha == 0, "todo nascimento sai de uma brecha (%d fora)" % fora_da_brecha)

	main.queue_free()
	await process_frame
	finish()
