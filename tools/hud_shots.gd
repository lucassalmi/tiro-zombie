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

## Põe na mão quantos infectados ainda faltam na onda (é o número grande da fita).
func _faltam(n: int) -> void:
	main.waves.total = n
	main.waves.killed = 0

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
	main.waves.break_left = 999.0 # sem ondas: os números são postos na mão
	main.best = 999 # o recorde salvo no computador não pode atrapalhar os prints
	main.auto_aim = Vector3(0, 1.35, -10)
	for i in 60:
		await process_frame
	var hud: Hud = main.hud
	var player: Player = main.player

	# ---- topo ----
	_faltam(40)
	main.kills = 23
	await _shot("topo_normal")
	for i in 3:
		hud.on_kill()
	await _shot("topo_mais6", 9)
	for i in 60:
		await process_frame
	main.best = 20
	main.kills = 21
	await _shot("topo_recorde", 10)
	for i in 150:
		await process_frame
	main.best = 112
	main.kills = 105
	await _shot("topo_perto_recorde")
	main.best = 0
	main.kills = 23
	hud.notify("+30 MUNIÇÃO M4")
	await _shot("topo_mensagem")
	_faltam(1234)
	main.kills = 1500
	for i in 120:
		await process_frame
	await _shot("numeros_grandes")
	_faltam(0)
	main.kills = 0
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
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
	player._switch("uzi")
	await _shot("troca_arma", 6)

	# ---- luneta da sniper e granada escolhida ----
	player._switch("sniper")
	Input.action_press("aim")
	await _shot("luneta", 12)
	player.ammo["sniper"] = 1
	await _shot("luneta_acabando", 6)
	Input.action_release("aim")
	player.ammo["sniper"] = 5
	await _shot("sniper_sem_luneta", 6)
	player._switch(Player.GRENADE_SLOT)
	await _shot("granada_escolhida", 6)
	player.grenades = 0
	await _shot("granada_zerada", 6)
	player.grenades = 3
	player._switch("rifle")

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
	main.max_infected = 87
	main.kills = 41
	main.best = 112
	player.take_damage(999.0)
	await _shot("morte", 60)

	print("prints salvos em ", out_dir)
	quit()
