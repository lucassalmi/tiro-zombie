extends SceneTree
# Fotos (e quadros de vídeo) dos efeitos da Abominação: andando, aviso e investida, de dia e de noite,
# na câmera do jogo e o rosto de perto.
# Uso: godot --path . [--write-movie <saida.avi> --fixed-fps 60] -s res://tools/abomination_shots.gd -- <fotos>

const PHASES := {"dia": 1, "noite": 6}

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	var close := Camera3D.new()
	close.fov = 30.0
	main.add_child(close)
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		main.player.global_position = Vector3(0, 0, -2)
		main.auto_aim = Vector3(0, 1.35, -12)
		var boss := Abominacao.new()
		boss.setup(main, main.player)
		boss.position = Vector3(3, 0, -9)
		main.world.add_child(boss)
		boss.start_walking()
		boss.charge_cd = 60.0
		main.cam.make_current()
		await _wait(1.2)
		await _shot(phase + "_a_andando")
		boss._start_warn()
		await _wait(0.7)
		await _shot(phase + "_b_aviso")
		await _wait(0.75)
		await _shot(phase + "_c_investida")
		# o rosto: ela parada, de frente para a câmera
		boss.set_physics_process(false)
		boss.global_position = Vector3(0, 0, -8)
		boss.rotation = Vector3.ZERO
		boss.aura.set_mode(true, false)
		AbominacaoLook.set_aura(boss.model, boss.aura.strength)
		boss.rotation.y = PI
		boss.anim.play(AbominacaoLook.anim_name("Idle"))
		main.player.global_position = Vector3(8, 0, 2)
		await _wait(0.6) # a pose de parada assenta: a cabeça é medida já nela
		var skel := AbominacaoLook.skeleton_of(boss.model)
		var bone := skel.find_bone(AbominacaoLook.HEAD_BONE)
		var pose := skel.global_transform * skel.get_bone_global_pose(bone)
		var eyes := pose * ZombieEyeBeam.to_bone_rest(boss.model, skel, bone, (AbominacaoLook.EYES[0] + AbominacaoLook.EYES[1]) / 2.0)
		close.global_position = eyes + Vector3(0.25, -0.05, 1.7)
		close.look_at(eyes)
		close.make_current()
		await _wait(1.0)
		await _shot(phase + "_d_perto")
		boss.free()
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
