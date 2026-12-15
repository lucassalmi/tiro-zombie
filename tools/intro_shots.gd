extends SceneTree
# Prints da abertura da história do fungo, em vários momentos.
# Uso: godot --path . -s res://tools/intro_shots.gd -- <pasta_saida>   (precisa de janela)
# Em vez de acelerar o relógio, pula direto para cada segundo da abertura (intro.t).

const SHOTS := {"1s": 1.0, "4s": 4.0, "6s": 6.0, "10s": 10.0, "16s": 16.0, "19_5s": 19.5}

var out_dir := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_intro()
	for i in 5:
		await process_frame
	for name in SHOTS:
		main._intro.t = SHOTS[name]
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join("abertura_%s.png" % name))
	# para comparar: a câmera normal do jogo
	main._intro.skip()
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("abertura_jogo_normal.png"))
	print("prints salvos em ", out_dir)
	quit()
