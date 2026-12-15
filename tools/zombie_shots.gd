extends SceneTree
# Prints do zumbi novo: as 9 combinações de pele x roupa de frente, e uma cena do jogo (câmera de cima).
# Uso: godot --path . -s res://tools/zombie_shots.gd -- <pasta_saida>   (precisa de janela)

var out_dir := "user://"

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("salvo ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.player.health = main.player.max_health
	# 1) frente: 3 peles (colunas) x 3 roupas (linhas), parados, com luz própria
	var base := Vector3(0, 0, -20)
	var holder := Node3D.new()
	main.world.add_child(holder)
	var light := OmniLight3D.new()
	light.omni_range = 14.0
	light.light_energy = 2.5
	light.light_cull_mask = 0xFFFFF
	holder.add_child(light)
	light.global_position = base + Vector3(0, 4, 5)
	var looks: Array = []
	for r in 3:
		for c in 3:
			var look := ZombieLook.build(ZombieLook.SKINS[c], ZombieLook.CLOTHES[r])
			holder.add_child(look)
			look.global_position = base + Vector3((c - 1) * 1.6, 0, (r - 1) * 2.0)
			var ap := look.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
			ap.play(ZombieLook.anim_name("Idle"))
			ap.advance(1.0)
			looks.append(look)
	var cam := Camera3D.new()
	cam.fov = 40.0
	main.world.add_child(cam)
	cam.global_position = base + Vector3(0, 2.6, 10.0)
	cam.look_at(base + Vector3(0, 0.9, 0))
	cam.make_current()
	main.hud.visible = false
	for i in 8:
		await process_frame
	_shot("variacoes_frente")
	cam.global_position = base + Vector3(9, 1.4, 4.0)
	cam.look_at(base + Vector3(0, 0.9, 0))
	for i in 5:
		await process_frame
	_shot("variacoes_lado")
	holder.queue_free()
	cam.queue_free()
	# 2) jogo: 2 corredores e 2 que andam em volta do soldado, câmera do jogo
	main.player.global_position = Vector3(0, 0, 0)
	main.hud.visible = true
	main.auto_aim = Vector3(0, 1.35, 10)
	for i in 4:
		var z := Zombie.new()
		z.setup(main, main.player, 0.0)
		z.runner = i < 2
		z._pick_look()
		z.speed = 3.6 if z.runner else 1.8
		z.position = Vector3(-6.0 + i * 4.0, 0, -7.0 - (i % 2) * 2.0)
		main.zombies_node.add_child(z)
	for i in 150:
		main.player.health = main.player.max_health
		await process_frame
	_shot("jogo_cima")
	for i in 90:
		main.player.health = main.player.max_health
		await process_frame
	_shot("jogo_cima_2")
	quit()
