extends SceneTree
# Fotos da cerca de arame em cima dos muros: a arena de cima, o jogo, um poste de luz com cerca dos dois lados e um canto.
# Uso: godot --path . --rendering-driver d3d12 -s res://tools/fence_shots.gd -- <pasta_saida>   (precisa de janela)

const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0
const CLOSE_FOV := 50.0
const DAY := 1 # fim de tarde, a hora mais clara
const NIGHT := 6 # a noite fechada

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos_cerca.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	TestImmortal.set_on(main.player, true)
	for i in 60:
		await process_frame
	await _shot_game("jogo", Vector3.ZERO)
	await _shot_game("jogo_muro_sul", Vector3(-14.0, 0.0, 23.0))
	await _shot_game("jogo_muro_norte", Vector3(-14.0, 0.0, -23.0))
	await _shot_game("jogo_canto", Vector3(23.0, 0.0, -23.0))
	cam = Camera3D.new()
	cam.far = 300.0
	main.world.add_child(cam)
	main.hud.visible = false
	await _shot_at("cima", Vector3(0, TOP_HEIGHT, 0), Vector3(0, 0, 0), TOP_FOV, DAY)
	await _shot_at("poste_dia", Vector3(-16.5, 4.2, -21.5), Vector3(-14.0, 2.2, -28.4), CLOSE_FOV, DAY)
	await _shot_at("poste_noite", Vector3(-16.5, 4.2, -21.5), Vector3(-14.0, 2.2, -28.4), CLOSE_FOV, NIGHT)
	await _shot_at("poste_lado_leste", Vector3(21.5, 4.2, 3.0), Vector3(28.4, 2.2, 0.0), CLOSE_FOV, DAY)
	await _shot_at("canto", Vector3(-21.0, 5.5, -21.0), Vector3(-28.4, 2.0, -28.4), CLOSE_FOV, DAY)
	await _shot_at("canto_de_fora", Vector3(-36.0, 5.5, -36.0), Vector3(-28.4, 2.0, -28.4), CLOSE_FOV, DAY)
	print("fotos salvas em ", out_dir)
	quit()

func _shot_game(file_name: String, soldier_at: Vector3) -> void:
	main.arena.lighting.set_hour(DAY)
	main.player.global_position = soldier_at
	await _frames(70) # a câmera do jogo anda até o soldado
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))

func _shot_at(file_name: String, from: Vector3, look: Vector3, fov: float, hour: int) -> void:
	main.arena.lighting.set_hour(hour)
	cam.fov = fov
	cam.global_position = from
	cam.look_at(look, Vector3.UP)
	cam.make_current()
	await _frames(12)
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))

func _frames(n: int) -> void:
	for i in n:
		await process_frame
