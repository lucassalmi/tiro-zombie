extends SceneTree
# Sequência de prints de zumbis mortos por granada (metade rastejando), câmera do jogo.
# Uso: godot --path . -s res://tools/crawler_shots.gd -- <pasta_saida>   (precisa de janela)

func _initialize() -> void:
	var out_dir := "user://"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla os zumbis
	main.player.global_position = Vector3(0, 0, 0)
	main.auto_aim = Vector3(0, 1.35, 10)
	var zs: Array[Zombie] = []
	var kinds := [Zombie.Kind.ZOMBIEGIRL, Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK]
	for i in 3:
		var z := Zombie.new()
		z.setup(main, main.player, 0.0, kinds[i])
		z.runner = false
		z.position = Vector3(-3.0 + i * 3.0, 0, -6.0)
		main.zombies_node.add_child(z)
		zs.append(z)
	for i in 70:
		main.player.health = main.player.max_health
		await process_frame
	for z in zs:
		z.hp = 1.0
		z.explode_damage(300.0, Vector3(0, 0, 3))
	var marks := [6, 30, 70, 120, 200]
	var frame := 0
	for k in marks:
		while frame < k:
			main.player.health = main.player.max_health
			await process_frame
			frame += 1
		root.get_texture().get_image().save_png(out_dir.path_join("granada_%03d.png" % k))
		print("salvo ", k)
	quit()
