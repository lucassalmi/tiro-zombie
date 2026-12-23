extends "res://tools/tests/test_base.gd"
## Testa que as teclas 1, 2 e 3 (e Q / roda do mouse) trocam entre a pistola e as armas principais.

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

## Um clique da roda do mouse.
func _wheel(button: int) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)
		for i in 3:
			await process_frame

## Dá a volta com um comando e devolve a arma que ficou em cada passo.
func _cycle(p: Player, step: Callable, n: int) -> Array:
	var seen := []
	for i in n:
		p.state = "aim"
		await step.call()
		seen.append(p.weapon)
	return seen

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	for i in 10:
		await process_frame
	var p = main.player
	check(InputMap.has_action("weapon_1") and InputMap.has_action("weapon_2"), "comandos weapon_1 e weapon_2 existem")
	var start: String = p.weapon
	await _press(KEY_1)
	check(p.weapon == "pistol", "tecla 1 escolhe a pistola (está com %s; começou com %s)" % [p.weapon, start])
	await _press(KEY_2)
	check(p.weapon == "rifle", "tecla 2 escolhe a M4 (está com %s)" % p.weapon)
	await _press(KEY_1)
	check(p.weapon == "pistol", "tecla 1 de novo volta para a pistola (está com %s)" % p.weapon)
	await _press(KEY_Q)
	check(p.weapon == "rifle", "tecla Q alterna (está com %s)" % p.weapon)
	p.give_primary("bullpup")
	await _press(KEY_1)
	await _press(KEY_2)
	check(p.weapon == "bullpup", "tecla 2 escolhe a principal (está com %s)" % p.weapon)
	await _press(KEY_Q)
	check(p.weapon == "pistol", "Q vai da principal para a pistola (está com %s)" % p.weapon)
	await _press(KEY_Q)
	check(p.weapon == "bullpup", "Q volta para a principal (está com %s)" % p.weapon)
	await _check_one(p)
	await _check_two(p)
	main.queue_free()
	await process_frame
	finish()

## Com uma principal nada muda: Q e a roda, nos dois sentidos, vão e voltam; a 3 não faz nada.
func _check_one(p: Player) -> void:
	check(InputMap.has_action("weapon_3") and InputMap.has_action("weapon_prev"), "comandos weapon_3 e weapon_prev existem")
	p.set_primaries(["rifle"])
	await _press(KEY_3)
	check(p.weapon == "rifle", "sem segunda, a 3 não faz nada com a M4 na mão (%s)" % p.weapon)
	await _press(KEY_1)
	await _press(KEY_3)
	await _press(KEY_KP_3)
	check(p.weapon == "pistol", "sem segunda, a 3 não faz nada com a pistola na mão (%s)" % p.weapon)
	for c in [["Q", _press.bind(KEY_Q)], ["roda para baixo", _wheel.bind(MOUSE_BUTTON_WHEEL_DOWN)], ["roda para cima", _wheel.bind(MOUSE_BUTTON_WHEEL_UP)]]:
		p._switch("pistol")
		var seen: Array = await _cycle(p, c[1], 2)
		check(seen == ["rifle", "pistol"], "%s com uma principal: %s" % [c[0], seen])

func _check_two(p: Player) -> void:
	p.set_primaries(["rifle", "ak"])
	await _press(KEY_1)
	check(p.weapon == "pistol", "tecla 1: pistola (%s)" % p.weapon)
	await _press(KEY_3)
	check(p.weapon == "ak" and p.primary == "ak", "tecla 3: a segunda principal (%s)" % p.weapon)
	await _press(KEY_2)
	check(p.weapon == "rifle" and p.primary == "rifle", "tecla 2: a primeira principal, não a última usada (%s)" % p.weapon)
	await _press(KEY_KP_3)
	check(p.weapon == "ak", "3 do teclado numérico (%s)" % p.weapon)
	for c in [["Q", _press.bind(KEY_Q), ["rifle", "ak", "pistol"]], ["roda para baixo", _wheel.bind(MOUSE_BUTTON_WHEEL_DOWN), ["rifle", "ak", "pistol"]], ["roda para cima", _wheel.bind(MOUSE_BUTTON_WHEEL_UP), ["ak", "rifle", "pistol"]]]:
		p._switch("pistol")
		var seen: Array = await _cycle(p, c[1], 3)
		check(seen == c[2], "%s com duas principais: %s" % [c[0], seen])
