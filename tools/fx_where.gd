extends SceneTree
# Confere se os efeitos aparecem onde foram pedidos (longe do centro). Uso: -s res://tools/fx_where.gd -- <pasta> (precisa de janela)
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	await process_frame
	var r := Node3D.new()
	get_root().add_child(r)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy = 1.0
	env.environment = e
	r.add_child(env)
	var fx := Fx.new()
	r.add_child(fx)
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.position = Vector3(12, 8, 12)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	for i in 4:
		await process_frame
	var p := Vector3(12, 0.5, 12)
	fx.impact_sparks(p, Vector3(0, 1, 0))
	fx.blood_hit(p + Vector3(2, 0, 0), Vector3(0, 0, 1))
	fx.dirt_burst(p + Vector3(-2, 0, 0))
	for n in [3, 8]:
		for i in 3:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/where_%d.png" % [out, n])
	print("salvo")
	quit()
