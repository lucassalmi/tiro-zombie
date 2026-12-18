extends SceneTree
## Retratos dos cinco infectados e encontro com o soldado na câmera normal.
## Uso: godot --path . --fixed-fps 60 -s res://tools/zombie_shots.gd -- <pasta_saida>

var out_dir := "user://"

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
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
	main.waves.break_left = 999.0 # sem ondas: o teste controla os zumbis
	main.auto_aim = Vector3(0, Player.GUN_HEIGHT, -5)
	main.hud.visible = false
	await _portraits(main)
	main.cam.make_current()
	main.hud.visible = true
	var positions := [Vector3(-6, 0, -5), Vector3(-3, 0, -7), Vector3(0, 0, -6),
		Vector3(5, 0, -5), Vector3(8, 0, -2)]
	for kind in Zombie.PROFILES:
		var z := Zombie.new()
		z.setup(main, main.player, 0.0, kind)
		z.runner = kind == Zombie.Kind.DOG or kind == Zombie.Kind.ZOMBIEGIRL
		z.speed = 5.8 if kind == Zombie.Kind.DOG else (3.6 if z.runner else 1.8)
		z.position = positions[kind]
		main.zombies_node.add_child(z)
	for i in 109:
		await physics_frame
	await _shot("jogo_cima")
	for i in 72:
		await physics_frame
	await _shot("jogo_cima_2")
	main.queue_free()
	await process_frame
	quit()

func _portraits(main: Node) -> void:
	var holder := Node3D.new()
	main.world.add_child(holder)
	holder.position = Vector3(0, 0, -13)
	var light := OmniLight3D.new()
	light.omni_range = 12.0
	light.light_energy = 3.8
	light.position = Vector3(-1, 3.5, 4)
	light.shadow_enabled = true
	holder.add_child(light)
	var rim := OmniLight3D.new()
	rim.light_color = Color(1.0, 0.48, 0.2)
	rim.light_energy = 6.0
	rim.omni_range = 8.0
	rim.position = Vector3(1.0, 2.8, -2.7)
	holder.add_child(rim)
	var positions := [Vector3(-2.65, 0, 0.15), Vector3(-1.39, 0, -0.14), Vector3(0.65, 0, -0.25),
		Vector3(2.45, 0, -0.35), Vector3(-0.32, 0, 1.05)]
	var angles := [18.0, 12.0, -9.0, -22.0, -56.0]
	for kind in Zombie.PROFILES:
		var profile: Dictionary = Zombie.PROFILES[kind]
		var look := ZombieLook.build(profile["model"], profile["height"])
		holder.add_child(look)
		look.position = positions[kind]
		look.rotation_degrees.y = angles[kind]
		var ap := look.get_node("AnimationPlayer") as AnimationPlayer
		ap.play(ZombieLook.anim_name("Idle"))
		ap.advance(0.3 * kind)
	var cam := Camera3D.new()
	cam.fov = 30.0
	holder.add_child(cam)
	cam.position = Vector3(0, 1.32, 7.55)
	cam.look_at(holder.global_position + Vector3.UP * 1.15)
	cam.make_current()
	for i in 8:
		await process_frame
	await _shot("variacoes_frente")
	cam.position = Vector3(4.4, 1.6, 7.5)
	cam.look_at(holder.global_position + Vector3.UP * 1.15)
	await _shot("variacoes_lado")
	holder.queue_free()
