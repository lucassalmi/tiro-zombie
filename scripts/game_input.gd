class_name GameInput
## Cria os comandos do jogo (teclado/mouse) em tempo de execução.

static func setup() -> void:
	if InputMap.has_action("shoot"):
		return
	_keys("move_up", [KEY_W, KEY_UP])
	_keys("move_down", [KEY_S, KEY_DOWN])
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_keys("sprint", [KEY_SHIFT])
	_keys("slide", [KEY_C, KEY_CTRL, KEY_SPACE])
	_keys("reload", [KEY_R])
	_keys("weapon_1", [KEY_1, KEY_KP_1])
	_keys("weapon_2", [KEY_2, KEY_KP_2])
	_keys("weapon_3", [KEY_3, KEY_KP_3])
	# também pela letra impressa na tecla (layouts de teclado diferentes) e não só pela posição física
	_labels("weapon_1", [KEY_1, KEY_KP_1])
	_labels("weapon_2", [KEY_2, KEY_KP_2])
	_labels("weapon_3", [KEY_3, KEY_KP_3])
	_keys("weapon_debug", [KEY_T]) # troca a arma principal; só vale no Jogar fase.bat
	_keys("grenade", [KEY_G])
	_keys("gear", [KEY_F]) # molotov ou mina
	_labels("gear", [KEY_F])
	_keys("pause", [KEY_ESCAPE, KEY_P])
	_keys("restart", [KEY_ENTER, KEY_KP_ENTER])
	_mouse("shoot", [MOUSE_BUTTON_LEFT])
	_mouse("grenade", [MOUSE_BUTTON_RIGHT])
	_mouse("weapon_next", [MOUSE_BUTTON_WHEEL_DOWN])
	_mouse("weapon_prev", [MOUSE_BUTTON_WHEEL_UP])
	_keys("weapon_next", [KEY_Q])

static func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)

static func _keys(action: String, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)

static func _labels(action: String, keys: Array) -> void:
	for k in keys:
		var e := InputEventKey.new()
		e.keycode = k
		InputMap.action_add_event(action, e)

static func _mouse(action: String, buttons: Array) -> void:
	_ensure(action)
	for b in buttons:
		var e := InputEventMouseButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)
