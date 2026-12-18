extends "res://tools/tests/test_base.gd"
## Testa a abertura da história do fungo: trava do jogo, pulo com qualquer tecla,
## fim natural, e que ela só roda uma vez.

const MAIN_SCRIPT := "res://scripts/main.gd"

func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func _click(pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = Vector2(100, 100)
	e.global_position = e.position
	Input.parse_input_event(e)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _phys(n: int) -> void:
	for i in n:
		await physics_frame

func _new_main() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _frames(10)
	return main

func _initialize() -> void:
	await process_frame
	var ms: GDScript = load(MAIN_SCRIPT)
	ms.intro_done = false

	# --- carregar como os testes fazem: sem abertura ---
	var main: Node = await _new_main()
	var p = main.player
	check(main.in_intro == false, "carregar main.tscn sem ser a cena atual não toca a abertura")
	check(main.hud.visible == true, "HUD visível quando não há abertura")
	check(main.should_play_intro() == false, "should_play_intro é falso fora da cena atual")

	# --- durante a abertura ---
	main.start_intro()
	check(main.in_intro == true, "start_intro liga in_intro")
	check(main.hud.visible == false, "HUD escondido durante a abertura")
	check(p.controls_locked == true, "soldado travado durante a abertura")
	# --- texto da história e câmera ---
	var b: Array = Intro.BLOCKS
	check(b.size() == 3, "3 blocos de texto")
	check(b[0]["lines"] == ["Dia 41. O fungo tomou a cidade, as pessoas já não são mais as mesmas.", "Seu posto base da quarentena caiu, e você está sozinho."], "texto do bloco 1 exato")
	check(b[1]["lines"] == ["Cada infectado que morre solta esporos.", "E cada esporo solto no ar chama mais atenção ainda dos infectados por perto."], "texto do bloco 2 exato")
	check(b[2]["lines"] == ["O resgate está vindo.", "Se prepare, recarregue suas armas, esteja atento e sobreviva."], "texto do bloco 3 exato")
	check(is_equal_approx(b[0]["start"], 0.8) and is_equal_approx(b[0]["end"], 7.0), "bloco 1 de 0,8 a 7,0 s")
	check(is_equal_approx(b[1]["start"], 7.0) and is_equal_approx(b[1]["end"], 13.5), "bloco 2 de 7,0 a 13,5 s")
	check(is_equal_approx(b[2]["start"], 13.5) and is_equal_approx(b[2]["end"], 20.0), "bloco 3 de 13,5 a 20,0 s")
	check(Intro.SKIP_HINT == "qualquer tecla para pular", "aviso de pular")
	var intro: Intro = main._intro
	check(intro._cam_at(0.0).origin.distance_to(Vector3(-22, 26, 24)) < 0.01, "câmera começa alta no canto")
	var end_cam: Transform3D = intro._cam_at(Intro.DURATION)
	check(end_cam.origin.distance_to(p.global_position + main.CAM_OFFSET) < 0.01, "câmera termina na posição do jogo")
	var game_fwd: Vector3 = (p.global_position - (p.global_position + main.CAM_OFFSET)).normalized()
	check((-end_cam.basis.z).distance_to(game_fwd) < 0.01, "câmera termina olhando o soldado como no jogo")
	check(main.cam.global_position.distance_to(intro._cam_at(0.0).origin) < 0.5, "a câmera do jogo segue o caminho da abertura")

	await create_timer(1.0).timeout
	check(main.alive_count() == 0, "nenhum zumbi nasce durante a abertura")
	check(main.waves.number == 0, "nenhuma onda começa durante a abertura (onda=%d)" % main.waves.number)

	var start_pos: Vector3 = p.global_position
	Input.action_press("move_right")
	await _phys(20)
	Input.action_release("move_right")
	check(p.global_position.distance_to(start_pos) < 0.05, "soldado não anda durante a abertura")

	var ammo_before: int = p.ammo[p.weapon]
	Input.action_press("shoot")
	await _phys(10)
	Input.action_release("shoot")
	check(p.ammo[p.weapon] == ammo_before, "soldado não atira durante a abertura")

	Input.action_press("pause")
	await _frames(3)
	Input.action_release("pause")
	await _frames(2)
	check(get_root().get_tree().paused == false, "Esc/pausa não pausa durante a abertura")
	check(main.in_intro == true, "a abertura continua depois de simular a pausa")

	# --- pular com uma tecla qualquer ---
	_key(KEY_K, true)
	await _frames(4)
	_key(KEY_K, false)
	check(main.in_intro == false, "tecla qualquer pula a abertura")
	check(ms.intro_done == true, "intro_done fica verdadeiro depois do pulo")
	check(main.hud.visible == true, "HUD volta depois do pulo")
	var want: Vector3 = p.global_position + main.CAM_OFFSET
	check(main.cam.global_position.distance_to(want) < 1.0, "câmera volta para a posição normal (dist %.2f)" % main.cam.global_position.distance_to(want))
	check(main.should_play_intro() == false, "com intro_done, não toca de novo")
	await _frames(4)
	check(p.controls_locked == false, "soldado solto depois do pulo com tecla")

	main.queue_free()
	await process_frame

	# --- Esc pula e não pausa ---
	ms.intro_done = false
	main = await _new_main()
	main.start_intro()
	await _frames(3)
	_key(KEY_ESCAPE, true)
	await _frames(4)
	_key(KEY_ESCAPE, false)
	await _frames(2)
	check(main.in_intro == false, "Esc pula a abertura")
	check(get_root().get_tree().paused == false, "Esc que pula a abertura não pausa o jogo")
	main.queue_free()
	await process_frame

	# --- fim natural ---
	ms.intro_done = false
	main = await _new_main()
	var counts := {}
	main.sfx.played.connect(func(n: String, _pos: bool): counts[n] = int(counts.get(n, 0)) + 1)
	main.start_intro()
	var nat_intro: Intro = main._intro
	Engine.time_scale = 10.0
	var t0 := Time.get_ticks_msec()
	while main.in_intro and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	Engine.time_scale = 1.0
	check(main.in_intro == false, "abertura termina sozinha")
	check(counts.get("radio_click", 0) == 3, "3 cliques de rádio, um por bloco (tocou %d)" % counts.get("radio_click", 0))
	check(counts.get("radio_squelch", 0) == 3, "3 squelch, um por bloco (tocou %d)" % counts.get("radio_squelch", 0))
	check(counts.get("radio_crackle", 0) >= 3, "pelo menos 3 estalos (tocou %d)" % counts.get("radio_crackle", 0))
	check(not is_instance_valid(nat_intro) or not nat_intro._hiss.playing, "chiado parado no fim da abertura")
	check(ms.intro_done == true, "intro_done verdadeiro no fim natural")
	check(main.hud.visible == true, "HUD volta no fim natural")
	main.waves.break_left = 0.1 # sem esperar a pausa cheia da primeira onda
	await create_timer(2.0).timeout
	check(main.alive_count() >= 1, "primeiro zumbi nasce depois da abertura (vivos: %d)" % main.alive_count())
	main.queue_free()
	await process_frame

	# --- transmissão: dentro do bloco e no silêncio entre blocos ---
	ms.intro_done = false
	main = await _new_main()
	var rc := {}
	main.sfx.played.connect(func(n: String, _pos: bool): rc[n] = int(rc.get(n, 0)) + 1)
	main.start_intro()
	var ri: Intro = main._intro
	ri.t = 3.0
	check(ri.is_transmitting() == true, "t=3,0 está transmitindo")
	ri.t = 6.8
	check(ri.is_transmitting() == false, "t=6,8 é silêncio depois do kssh do bloco 1")
	ri.t = 3.0
	await _frames(4)
	var sq0: int = rc.get("radio_squelch", 0)
	check(ri._hiss.playing == true, "chiado tocando durante a transmissão")
	ri.skip()
	check(rc.get("radio_squelch", 0) == sq0 + 1, "pular no meio da transmissão toca 1 squelch")
	check(ri._hiss.playing == false, "pular para o chiado")
	main.queue_free()
	await process_frame

	ms.intro_done = false
	main = await _new_main()
	var rc2 := {}
	main.sfx.played.connect(func(n: String, _pos: bool): rc2[n] = int(rc2.get(n, 0)) + 1)
	main.start_intro()
	var ri2: Intro = main._intro
	ri2.t = 6.8
	await _frames(4)
	var sq1: int = rc2.get("radio_squelch", 0)
	ri2.skip()
	check(rc2.get("radio_squelch", 0) == sq1, "pular no silêncio entre blocos não toca squelch")
	check(ri2._hiss.playing == false, "chiado parado no silêncio")
	main.queue_free()
	await process_frame

	# --- pular com clique segurado não vira tiro ---
	ms.intro_done = false
	main = await _new_main()
	p = main.player
	main.start_intro()
	await _frames(3)
	_click(true)
	await _frames(4)
	check(main.in_intro == false, "clique pula a abertura")
	var ammo_held: int = p.ammo[p.weapon]
	await _phys(20)
	check(p.ammo[p.weapon] == ammo_held, "clique que pulou, ainda segurado, não atira")
	check(p.controls_locked == true, "soldado continua travado enquanto o botão está apertado")
	_click(false)
	await _frames(4)
	check(p.controls_locked == false, "soldado solto quando o botão é solto")
	main.queue_free()
	await process_frame

	ms.intro_done = false
	Engine.time_scale = 1.0
	finish()
