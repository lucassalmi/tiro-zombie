extends SceneTree
# Vista de cima de cada poste de luz e do muro com barricada. Uso: -s res://tools/post_shots.gd -- <pasta> (precisa de janela)
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	for i in 8:
		await process_frame
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.make_current()
	var spots := {"poste0": Vector3(-14, 0, -26), "poste1": Vector3(14, 0, -26), "poste4": Vector3(26, 0, 0), "muro": Vector3(0, 0, -26)}
	for k in spots:
		var p: Vector3 = spots[k]
		cam.global_position = p + Vector3(0, 14, 9)
		cam.look_at(p, Vector3.UP)
		for i in 6:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/%s.png" % [out, k])
	print("salvo")
	quit()
