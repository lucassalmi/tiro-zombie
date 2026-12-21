extends SceneTree
# Print de perto do soldado segurando cada arma (um arquivo por arma), para acertar
# os valores de SoldierRig.GUNS: giro do modelo, ponto da empunhadura e mão de apoio.
# Uso: godot --path . --resolution 1280x720 -s res://tools/gun_hands.gd -- <pasta_saida>
# Precisa de janela (não roda com --headless).

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	await process_frame
	var world := Node3D.new()
	get_root().add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.54, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.9, 0.9)
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 45
	world.add_child(cam)
	for gun in SoldierRig.GUNS:
		var rig := SoldierRig.new()
		rig.weapon = gun
		world.add_child(rig)
		rig.rotation_degrees.y = -90.0 # olhando para +X (direita da tela)
		rig.state = "aim"
		for i in 30:
			rig.update_rig(1.0 / 60.0)
			await process_frame
		var label := Label3D.new()
		label.text = gun
		label.position = Vector3(0, 2.1, 0)
		label.pixel_size = 0.0035
		world.add_child(label)
		var views := {"lado": Vector3(0.2, 1.45, 3.1), "cima": Vector3(0.1, 3.2, 1.9), "costas": Vector3(-2.2, 1.6, 1.6)}
		for view in views:
			cam.position = views[view]
			cam.look_at(Vector3(0.45, 1.3, 0))
			for i in 3:
				rig.update_rig(1.0 / 60.0)
				await process_frame
			get_root().get_texture().get_image().save_png(out_dir.path_join("arma_%s_%s.png" % [gun, view]))
		rig.free()
		label.free()
	print("done")
	quit()
