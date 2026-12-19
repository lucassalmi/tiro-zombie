extends SceneTree
# Fotos e quadros de vídeo da granada: 1 e 4 juntas, de dia (fase 1) e de noite (fase 6), na câmera do jogo.
# Uso: godot --path . [--write-movie <saida.avi> --fixed-fps 60] -s res://tools/blast_shots.gd -- <fotos>

const PHASES := {"dia": 1, "noite": 6}
const AT := Vector3(0, 0.15, -6)
const FOUR: Array[Vector3] = [Vector3(-3.5, 0.15, -5), Vector3(0, 0.15, -7.5), Vector3(3.5, 0.15, -5), Vector3(0.5, 0.15, -3.5)]
const TIMES := {"a_estouro": 0.05, "b_anel": 0.25, "c_fogo": 0.6, "d_fumaca": 2.0, "e_fica": 4.5}

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(13)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		main.player.global_position = Vector3(0, 0, -1)
		main.auto_aim = Vector3(0, 1.35, -12)
		await _wait(1.5)
		for count: int in [1, 4]:
			if count == 1:
				main.fx.explosion(AT)
			else:
				for at in FOUR:
					main.fx.explosion(at)
			var passed := 0.0
			for moment: String in TIMES:
				await _wait(TIMES[moment] - passed)
				passed = TIMES[moment]
				await _shot("%s_%d_%s" % [phase, count, moment])
			await _wait(2.5)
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
