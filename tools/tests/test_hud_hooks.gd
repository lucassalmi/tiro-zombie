extends "res://tools/tests/test_base.gd"
## Testa que o jogo avisa o HUD (mortes, mensagens, troca de arma) e que a pausa congela o HUD.

func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func _press(code: int) -> void:
	_key(code, true)
	for i in 4:
		await process_frame
	_key(code, false)
	for i in 4:
		await process_frame

func _initialize() -> void:
	await process_frame
	HudLogic.controls_seen = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	for i in 10:
		await process_frame
	check(main.hud.logic != null, "o HUD tem a lógica nova")
	check(main.infected_count() == main.waves.remaining(), "infected_count = quantos faltam na onda")

	# morte de zumbi avisa o HUD
	main.waves.break_left = 0.05 # não espera a pausa da primeira onda
	var t0 := Time.get_ticks_msec()
	while main.alive_count() == 0 and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	check(main.alive_count() > 0, "um zumbi nasceu em até 4 s")
	var z: Node = get_root().get_tree().get_nodes_in_group("zombies")[0]
	var k: int = main.kills
	var faltavam: int = main.infected_count()
	main._on_zombie_killed(z)
	check(main.kills == k + 1, "morte conta")
	check(main.infected_count() == faltavam - 1, "morte tira um da onda")
	check(main.hud.logic.gain == 1, "morte avisa o HUD (+1)")

	await process_frame
	await process_frame
	check(main.max_infected >= main.alive_count(), "máximo de infectados acompanha (%d >= %d)" % [main.max_infected, main.alive_count()])

	# mensagem
	main.hud.notify("+1 GRANADA")
	check(main.hud.logic.message == "+1 GRANADA", "notify vai para a faixa de mensagens")

	# avisos de onda
	main.hud.on_wave_start("OS MAGROS", 3)
	check(main.hud.logic.wave_number == 3 and main.hud.logic.wave_name == "OS MAGROS", "o HUD guarda a onda que começou")
	check(main.hud.logic.wave_banner_t > 0.0, "o aviso grande de onda aparece")
	main.hud.on_wave_cleared(3)
	check(main.hud.logic.cleared_t > 0.0 and main.hud.logic.wave_banner_t == 0.0, "onda limpa troca o aviso")

	# pausa congela
	get_root().get_tree().paused = true
	await process_frame
	var mt: float = main.hud.logic.message_t
	for i in 30:
		await process_frame
	check(main.hud.logic.message_t == mt, "pausa congela o tempo da mensagem")
	get_root().get_tree().paused = false
	await process_frame

	# troca de arma
	await _press(KEY_2)
	await _press(KEY_1)
	check(main.hud.logic.weapon_flash_t > 0.0, "trocar de arma faz o nome piscar")

	# lista de teclas
	main.hud.show_controls()
	check(main.hud.logic.controls_t == HudLogic.CONTROLS_TIME, "show_controls liga a lista")

	HudLogic.controls_seen = false
	main.queue_free()
	await process_frame
	finish()
