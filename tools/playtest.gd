extends "res://tools/tests/test_base.gd"
# Teste automático: joga sozinho e salva prints.
# Uso: godot --path . -s res://tools/playtest.gd -- <pasta_saida>

var main: Node
var out_dir := "user://"
var t := 0.0
var shots := {}
var held := {}

func press(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	held[a] = true

func release(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = false
	Input.parse_input_event(e)
	held.erase(a)

func release_all() -> void:
	for a in held.keys():
		release(a)

func nearest_zombie() -> Zombie:
	var best: Zombie = null
	var bd := 1e9
	for z in root.get_tree().get_nodes_in_group("zombies"):
		if z.state == "rise":
			continue
		var d: float = z.global_position.distance_to(main.player.global_position)
		if d < bd:
			bd = d
			best = z
	return best

func snap(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out_dir.path_join("play_%s_%s.png" % [Main.chosen_map, name]))
	print("[%.1fs] snap %s  onda=%d kills=%d vivos=%d faltam=%d hp=%.0f folego=%.0f estado=%s municao=%s fps=%d" % [t, name, main.waves.number, main.kills, main.alive_count(), main.infected_count(), main.player.health, main.player.stamina, main.player.state, str(main.player.ammo), Engine.get_frames_per_second()])

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		Main.chosen_map = args[1]
	Main.map_chosen = true
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	# Os abates do bot não entram no recorde do jogador.
	main.player.died.disconnect(main._on_player_died)
	main.auto_aim = Vector3(0, 1.35, -10)
	await process_frame
	main.waves.break_left = 0.5 # não espera a pausa da primeira onda

## Granada: agora ela é escolhida como arma (G), o botão esquerdo arremessa e depois volta para a M4.
func _throw_script() -> void:
	if t < 7.1:
		release("shoot")
		if not held.has("grenade"):
			press("grenade")
	elif t < 7.25:
		release("grenade")
	elif t < 7.45:
		if not held.has("shoot"):
			press("shoot")
	elif t < 7.6:
		release("shoot")
	elif t < 7.75:
		if not held.has("weapon_2"):
			press("weapon_2")
	else:
		release("weapon_2")

func _process(delta: float) -> bool:
	if main == null or main.player == null:
		return false
	t += delta
	var p: Player = main.player
	var z := nearest_zombie()
	# roteiro
	if t < 1.5:
		pass
	elif t < 3.2:
		if not held.has("move_right"):
			press("move_right"); press("sprint")
	elif t < 3.3:
		if not held.has("slide"):
			press("slide")
	elif t < 4.2:
		if held.has("slide"):
			release("slide")
	elif t < 4.3:
		release_all()
	else:
		# combate: mira no zumbi mais perto e atira; anda pra trás se ele chegar perto
		var throw_window := t > 7.0 and t < 8.0
		if throw_window:
			_throw_script()
		elif z:
			var height := Zombie.DOG_BODY_HEIGHT if z.kind == Zombie.Kind.DOG else Player.GUN_HEIGHT
			if z.kind == Zombie.Kind.DOG and not held.has("crouch"):
				press("crouch") # cachorro só morre com o soldado agachado
			elif z.kind != Zombie.Kind.DOG and held.has("crouch"):
				release("crouch")
			main.auto_aim = z.global_position + Vector3.UP * height
			var d := z.global_position.distance_to(p.global_position)
			if d < 4.0:
				if not held.has("move_left"):
					press("move_left")
			elif held.has("move_left"):
				release("move_left")
			if not held.has("shoot"):
				press("shoot")
		elif held.has("shoot"):
			release("shoot")
		if t > 12.0 and t < 12.1 and not held.has("weapon_1"):
			press("weapon_1")
		elif held.has("weapon_1") and t > 12.2:
			release("weapon_1")
	for k in [[1.0, "start"], [2.6, "sprint"], [3.55, "slide"], [5.5, "combat"], [8.85, "grenade"], [9.0, "explosion"], [14.0, "uzi"], [22.0, "horde"]]:
		if t >= k[0] and not shots.has(k[1]):
			shots[k[1]] = true
			snap(k[1])
	if t > 22.5:
		release_all()
		main.queue_free()
		main = null
		quit_after_audio(0)
	return false
