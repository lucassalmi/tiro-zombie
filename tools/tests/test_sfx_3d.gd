extends "res://tools/tests/test_base.gd"
## Testa o som 3D dos zumbis: limite de vozes, pausa, ouvinte que segue o soldado com a direção da câmera,
## e os sons de nascer e morrer.

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var sfx: Sfx = main.sfx
	var events: Array = []
	sfx.played.connect(func(n: String, positional: bool) -> void: events.append([n, positional]))

	# 1. horda grande: 10 gemidos seguidos tocam no máximo 4 ao mesmo tempo
	for i in 10:
		sfx.play_at("groan", Vector3(i, 0, 3))
	check(sfx.voices("groan") >= 1, "pelo menos um gemido 3D toca")
	check(sfx.voices("groan") <= 4, "no máximo 4 gemidos ao mesmo tempo (tocando %d)" % sfx.voices("groan"))
	var groan_events := events.filter(func(e: Array) -> bool: return e[0] == "groan" and e[1] == true)
	check(groan_events.size() == sfx.voices("groan"), "só os gemidos que tocaram emitem 'played' (%d eventos, %d vozes)" % [groan_events.size(), sfx.voices("groan")])

	# 2. todos os players 3D pausam junto com o jogo
	var players3d: Array = sfx.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer3D)
	check(players3d.size() == 16, "pool de 16 AudioStreamPlayer3D (tem %d)" % players3d.size())
	for p in players3d:
		check(p.process_mode == Node.PROCESS_MODE_PAUSABLE, "player 3D com process_mode PAUSABLE")
		check(is_equal_approx(p.unit_size, 8.0) and is_equal_approx(p.max_distance, 32.0), "unit_size 8 e max_distance 32")
	paused = true
	await process_frame
	for p in players3d:
		check(not p.can_process(), "player 3D para de processar (pausa o som) quando o jogo pausa")
	paused = false
	await process_frame
	for p in players3d:
		check(p.can_process(), "player 3D volta a processar quando o jogo despausa")

	# 3. ouvinte: segue o soldado e usa a direção da câmera
	var listener: AudioListener3D = main.listener
	check(listener != null and listener.is_current(), "existe um ouvinte 3D ativo")
	await process_frame
	var want: Vector3 = main.player.global_position + Vector3(0, 1.6, 0)
	check(listener.global_position.distance_to(want) < 0.01, "ouvinte fica na cabeça do soldado")
	check(listener.global_basis.is_equal_approx(main.cam.global_basis), "ouvinte tem a mesma direção da câmera")
	var before: Basis = listener.global_basis
	main.player.rotation.y += PI
	await process_frame
	check(listener.global_basis.is_equal_approx(main.cam.global_basis), "ouvinte continua com a direção da câmera depois de girar o soldado")
	check(before.is_equal_approx(listener.global_basis) or before.z.distance_to(listener.global_basis.z) < 0.05, "girar o soldado não vira o ouvinte")

	# 4. zumbi que nasce e morre faz som 3D
	events.clear()
	main._spawn_zombie(Zombie.Kind.ROMERO)
	var z: Zombie = main.zombies_node.get_child(main.zombies_node.get_child_count() - 1)
	check(events.any(func(e: Array) -> bool: return e[0] == "zombie_rise" and e[1] == true), "nascer toca zombie_rise em 3D")
	z.take_damage(999.0, Vector3.FORWARD, z.global_position)
	check(events.any(func(e: Array) -> bool: return e[0] == "zombie_death" and e[1] == true), "morrer toca zombie_death em 3D")

	# 5. nome desconhecido não quebra nem emite
	events.clear()
	sfx.play_at("nao_existe", Vector3.ZERO)
	check(events.is_empty(), "play_at de nome desconhecido não emite 'played'")

	main.queue_free()
	await process_frame
	finish()
