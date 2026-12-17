extends SceneTree
# Prints do HUD "quarentena" em vários estados.
# Uso: godot --path . -s res://tools/hud_shots.gd -- <pasta_saida>   (precisa de janela)
# Para outra resolução: acrescente  --resolution 1280x720  antes do "--".

var out_dir := "user://"
var main: Node

var aim := Vector2(1070, 420)

func _shot(shot_name: String, frames := 5) -> void:
	for i in frames:
		root.warp_mouse(aim) # o ponteiro de verdade se mexe; prende na posição combinada
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("hud_%s.png" % shot_name))

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	HudLogic.controls_seen = true # a lista de teclas tem os prints dela mais adiante
	main.hud.logic.controls_t = 0.0
	main.pending = 0
	main.best_phase = 0 # o recorde salvo no computador não pode atrapalhar os prints
	main.auto_aim = Vector3(0, 1.35, -10)
	for i in 60:
		await process_frame
	var hud: Hud = main.hud
	var player: Player = main.player

	# ---- topo ----
	var camp: Campaign = main.campaign
	main.start_phase(2)
	hud.logic.banner_t = 0.0
	camp.phase_kills = 36
	main.pending = 30
	await _shot("topo_normal")
	hud.show_phase_banner(3.0)
	await _shot("topo_fase")
	camp.state = "break"
	camp.break_t = 2.4
	main.pending = 0
	hud.logic.banner_t = 6.0
	await _shot("faixa_contagem", 2)
	camp.break_t = 2.4
	hud.notify("NOVO RECORDE")
	await _shot("faixa_novo_recorde")
	camp.done_phase = 1
	camp.break_t = 5.5 # começo da pausa: a única hora em que o jogo mostra o 050/050
	hud.logic.banner_t = 0.0
	hud.logic.message_t = 0.0
	await _shot("fita_fase_fechada")
	hud.logic.banner_t = 0.0
	hud.logic.message_t = 0.0
	main.best_phase = 3
	main.start_phase(3)
	hud.logic.banner_t = 0.0
	camp.phase_kills = 92
	await _shot("topo_perto_recorde")
	main.best_phase = 0
	hud.notify("+30 MUNIÇÃO M4")
	await _shot("topo_mensagem")
	hud.logic.message_t = 0.0
	for i in 3:
		hud.on_kill()
	await _shot("topo_esporos", 9)
	main.start_phase(7)
	hud.logic.banner_t = 0.0
	camp.phase_kills = 250
	main.pending = 90
	for i in 240: # tempo de nascer gente para o número pulsar
		player.health = player.max_health
		await process_frame
	await _shot("numeros_grandes")
	main.pending = 0
	main.kills = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	player.health = 100.0
	for i in 10:
		await process_frame

	# ---- mira, fôlego, vida e arma (mira em (1070, 420)) ----
	root.warp_mouse(Vector2(1070, 420))
	await _shot("mira_cheia", 10)
	player.ammo[player.weapon] = 4
	await _shot("mira_acabando")
	player.ammo[player.weapon] = 0
	await _shot("mira_zerada")
	player.ammo[player.weapon] = 10
	player._start_reload()
	await _shot("recarregando", 30)
	for i in 120:
		await process_frame
	Input.action_press("sprint")
	Input.action_press("move_right")
	await _shot("correndo", 30)
	Input.action_release("sprint")
	Input.action_release("move_right")
	player.health = 25.0
	player.stamina = 40.0
	await _shot("vida_baixa", 10)
	player.health = 100.0
	player._switch("pistol")
	await _shot("troca_arma", 6)
	player.give_primary("shotgun")
	player.ammo["shotgun"] = 2
	player._start_reload()
	await _shot("troca_escopeta_recarga", 40)

	# ---- telas ----
	player.health = 100.0
	player.stamina = 100.0
	hud.show_controls()
	await _shot("teclas", 10)
	hud.logic.controls_t = 0.0
	paused = true
	await _shot("pausa", 6)
	paused = false
	await process_frame
	main.start_phase(7)
	hud.logic.banner_t = 0.0
	camp.state = "won"
	camp.phase_kills = 250
	main.kills = 960
	camp.time = 1500.0
	await _shot("vitoria")
	main.start_phase(3)
	hud.logic.banner_t = 0.0
	camp.phase_kills = 88
	camp.time = 754.0
	main.kills = 157
	main.best_phase = 4
	player.take_damage(999.0)
	await _shot("morte", 60)

	print("prints salvos em ", out_dir)
	quit()
