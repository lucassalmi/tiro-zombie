extends SceneTree
# Fotos das folhas: de dia (fase 1) e de noite (fase 6), na câmera do jogo e de perto.
# Uso: godot --path . -s res://tools/leaf_shots.gd -- <pasta_saida>   (precisa de janela)

const PHASES := {"dia": 1, "noite": 6}
const NEAR := Vector3(0, 1.3, -6)

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var leaves := main.world.find_child("Leaves", true, false) as MultiMeshInstance3D
	var mat := (leaves.multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	var mm := leaves.multimesh
	var original: Array[Color] = []
	for i in mm.instance_count:
		original.append(mm.get_instance_custom_data(i))
	var close := Camera3D.new()
	close.fov = 40.0
	main.add_child(close)
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		main.player.global_position = Vector3(0, 0, -4)
		for i in mm.instance_count:
			mm.set_instance_custom_data(i, original[i])
		mat.set_shader_parameter("wind_speed", 1.7)
		mat.set_shader_parameter("side_drift", 9.0)
		main.cam.make_current()
		await _wait(3.0)
		await _shot(phase + "_jogo")
		# de perto: seis folhas paradas na travessia, juntas na frente da câmera
		mat.set_shader_parameter("wind_speed", 0.0)
		mat.set_shader_parameter("side_drift", 0.0)
		for i in 6:
			var c := original[i]
			var x := NEAR.x + (i % 3 - 1) * 0.45
			mm.set_instance_custom_data(i, Color(x / (ArenaLayout.HALF_SIZE * 2.0 + 4.0) + 0.5,
					NEAR.z + (i / 3) * 0.45, NEAR.y, c.a))
		close.global_position = NEAR + Vector3(0.0, 1.5, 1.8)
		close.look_at(NEAR + Vector3(0, 0.1, 0.2))
		close.make_current()
		await _wait(0.6)
		await _shot(phase + "_perto")
	quit()

func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		main.player.health = main.player.max_health
		await process_frame
		left -= root.get_process_delta_time()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("salvo ", name)
