extends SceneTree
# Prints da arena: vista de cima (arena inteira) e vista do jogo.
# Uso: godot --path . -s res://tools/arena_shots.gd -- <pasta_saida> [base|mercado]   (precisa de janela)

const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0

var out_dir := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		Main.chosen_map = args[1]
	Main.map_chosen = true
	Main.intro_done = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.waves.break_left = 999.0 # sem zumbi: é só para ver o mapa
	main.auto_aim = Vector3(0, 1.35, -10)
	for i in 90:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("jogo_%s.png" % Main.chosen_map))
	var cam := Camera3D.new()
	cam.fov = TOP_FOV
	cam.far = 300.0
	main.world.add_child(cam)
	cam.global_position = Vector3(0, TOP_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	main.hud.visible = false
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("cima_%s.png" % Main.chosen_map))
	print("prints salvos em ", out_dir)
	quit()
