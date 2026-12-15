extends SceneTree
# Prints do HUD "quarentena" em vários estados.
# Uso: godot --path . -s res://tools/hud_shots.gd -- <pasta_saida>   (precisa de janela)
# Para outra resolução: acrescente  --resolution 1280x720  antes do "--".

var out_dir := "user://"
var main: Node

func _shot(shot_name: String, frames := 5) -> void:
	for i in frames:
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
	main.best = 999 # o recorde salvo no computador não pode atrapalhar os prints
	main.auto_aim = Vector3(0, 1.35, -10)
	for i in 60:
		await process_frame
	var hud: Hud = main.hud
	var player: Player = main.player

	# ---- topo ----
	main.pending = 40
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
	main.pending = 1234
	main.kills = 1500
	for i in 120:
		await process_frame
	await _shot("numeros_grandes")
	main.pending = 0
	main.kills = 0

	print("prints salvos em ", out_dir)
	quit()
