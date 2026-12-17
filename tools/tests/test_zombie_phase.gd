extends "res://tools/tests/test_base.gd"
## Testa que o infectado nasce com a força da fase (corredores, velocidade e vida).

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	seed(1234)

	# fase 1: ninguém corre
	var stats := Phases.get_phase(1)
	var runners := 0
	var hp_ok := true
	for i in 200:
		var z := Zombie.new()
		z.setup_phase(main, main.player, stats)
		runners += 1 if z.runner else 0
		hp_ok = hp_ok and z.hp == 100.0
		z.free()
	check(runners == 0, "fase 1 sem corredores (nasceram %d)" % runners)
	check(hp_ok, "fase 1: todos com 100 de vida")

	# fase 7: o máximo
	stats = Phases.get_phase(7)
	runners = 0
	hp_ok = true
	var run_ok := true
	var walk_ok := true
	var look_ok := true
	for i in 400:
		var z := Zombie.new()
		z.setup_phase(main, main.player, stats)
		if z.runner:
			runners += 1
			run_ok = run_ok and z.speed >= 3.9 and z.speed <= 4.9
		else:
			walk_ok = walk_ok and z.speed >= 2.0 and z.speed <= 2.7
		hp_ok = hp_ok and z.hp == 160.0
		look_ok = look_ok and z.look != "" and (z.look == ZombieLook.RUNNER_MODEL) == z.runner
		z.free()
	check(runners >= 280 and runners <= 360, "fase 7: entre 70%% e 90%% de corredores (%d de 400)" % runners)
	check(run_ok, "fase 7: velocidade do corredor entre 3,9 e 4,9")
	check(walk_ok, "fase 7: velocidade do andador entre 2,0 e 2,7")
	check(hp_ok, "fase 7: todos com 160 de vida")
	check(look_ok, "o olho azul continua marcando o corredor")

	main.queue_free()
	await process_frame
	finish()
