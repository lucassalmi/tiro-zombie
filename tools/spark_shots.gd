extends SceneTree
# Prints das faíscas de impacto contra uma parede de metal azul. Uso: -s res://tools/spark_shots.gd -- <pasta_saida> (precisa de janela)
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	await process_frame
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.45, 0.6)
	e.ambient_light_energy = 0.5
	e.glow_enabled = true
	env.environment = e
	root3d.add_child(env)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(6, 3, 0.3)
	wall.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.3, 0.7)
	wall.material_override = mat
	root3d.add_child(wall)
	var fx := Fx.new()
	root3d.add_child(fx)
	var cam := Camera3D.new()
	root3d.add_child(cam)
	cam.position = Vector3(0.5, 0.3, 2.2)
	cam.look_at(Vector3(0, 0, 0.15))
	cam.make_current()
	for i in 4:
		await process_frame
	fx.impact_sparks(Vector3(0, 0, 0.15), Vector3(0, 0, 1), OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "metal")
	for n in [3, 6, 10]:
		for i in 3:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/sparks_%d.png" % [out, n])
	print("salvo")
	quit()
