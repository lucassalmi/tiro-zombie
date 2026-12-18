extends SceneTree
# Print da tela de escolha de mapa, como ela aparece ao abrir o jogo.
# Uso: godot --path . -s res://tools/menu_shot.gd -- <pasta_saida>   (precisa de janela)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	Main.map_chosen = false
	main._show_menu()
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("menu.png"))
	main._menu._index = 1
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("menu2.png"))
	print("print salvo em ", out_dir)
	quit()
