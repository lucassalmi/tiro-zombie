extends "res://tools/tests/test_base.gd"
## Testa que as teclas 1 e 2 (e Q / roda do mouse) trocam entre a pistola e a arma principal.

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
	main.queue_free()
	await process_frame
	finish()
