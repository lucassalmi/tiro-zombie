extends "res://tools/tests/test_base.gd"
## Testa os comandos novos: espaço pula, C desliza (o espaço não desliza mais),
## Ctrl agacha encolhendo a cápsula, botão direito mira e a granada é escolhida
## como arma (tecla 5 ou G) e arremessada no botão esquerdo.
## Rodar com: --fixed-fps 60

var main: Node

func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func _mouse(button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)

func _tick(n: int) -> void:
	for i in n:
		await physics_frame

## Teclas de uma ação, só do teclado.
func _codes(action: String) -> Array:
	var out: Array = []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append((e as InputEventKey).physical_keycode)
	return out

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	for i in 10:
		await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla tudo
	var p: Player = main.player
	p.global_position = Vector3.ZERO

	# --- comandos ---
	for action in ["jump", "aim", "slide", "crouch", "weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "grenade"]:
		check(InputMap.has_action(action), "existe o comando %s" % action)
	check(KEY_SPACE in _codes("jump"), "espaço pula")
	check(KEY_C in _codes("slide"), "C desliza")
	check(not (KEY_SPACE in _codes("slide")), "o espaço não desliza mais")
	var aim_buttons: Array = []
	for e in InputMap.action_get_events("aim"):
		if e is InputEventMouseButton:
			aim_buttons.append((e as InputEventMouseButton).button_index)
	check(MOUSE_BUTTON_RIGHT in aim_buttons, "botão direito mira")

	# --- pulo ---
	check(not p.airborne, "começa no chão")
	var stamina_before := p.stamina
	_key(KEY_SPACE, true)
	await _tick(3)
	_key(KEY_SPACE, false)
	await _tick(6)
	check(p.airborne, "espaço põe o soldado no ar")
	check(p.global_position.y > 0.2, "o soldado ganha altura (y=%.2f)" % p.global_position.y)
	check(p.stamina < stamina_before, "o pulo gasta fôlego")
	await _tick(90)
	check(not p.airborne and absf(p.global_position.y) < 0.05, "volta ao chão sozinho (y=%.2f)" % p.global_position.y)

	# --- agachar ---
	var shape: CollisionShape3D = p._shape
	var tall: float = (shape.shape as CapsuleShape3D).height
	check(absf(tall - Player.STAND_HEIGHT) < 0.01, "de pé a cápsula tem %.2f m" % tall)
	_key(KEY_CTRL, true)
	await _tick(40)
	check(p.crouching, "Ctrl agacha")
	check((shape.shape as CapsuleShape3D).height < Player.STAND_HEIGHT - 0.3, "agachado a cápsula encolhe (%.2f m)" % (shape.shape as CapsuleShape3D).height)
	check(p.gun_height() < Player.GUN_HEIGHT, "agachado o tiro sai mais baixo")
	_key(KEY_CTRL, false)
	await _tick(60)
	check(not p.crouching, "soltando o Ctrl levanta")

	# --- mira no botão direito ---
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _tick(4)
	check(p.aiming, "botão direito mira")
	p._switch("sniper")
	await _tick(4)
	check(p.zoom_factor() > 0.0, "a sniper abre a luneta quando mira")
	p._switch("rifle")
	await _tick(2)
	check(p.zoom_factor() == 0.0, "a M4 não tem luneta")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _tick(4)
	check(not p.aiming, "soltando o botão direito para de mirar")

	# --- granada escolhida como arma ---
	var gun := p.weapon
	_key(KEY_G, true)
	await _tick(4)
	_key(KEY_G, false)
	await _tick(4)
	check(p.grenade_slot, "G escolhe a granada")
	check(p.slot_label() == "GRANADA", "o HUD mostra GRANADA")
	var had := p.grenades
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _tick(4)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _tick(30)
	check(p.grenades == had - 1, "o botão esquerdo arremessa a granada (%d -> %d)" % [had, p.grenades])
	_key(KEY_G, true)
	await _tick(4)
	_key(KEY_G, false)
	await _tick(4)
	check(not p.grenade_slot and p.weapon == gun, "G de novo volta para a arma")
	_key(KEY_5, true)
	await _tick(4)
	_key(KEY_5, false)
	await _tick(4)
	check(p.grenade_slot, "a tecla 5 também escolhe a granada")
	_key(KEY_2, true)
	await _tick(4)
	_key(KEY_2, false)
	await _tick(4)
	check(not p.grenade_slot and p.weapon == "rifle", "a tecla 2 volta para a M4")

	main.queue_free()
	await process_frame
	finish()
