extends SceneTree
# Prints do sangue no topo do muro, na câmera da montagem do Lucas (soldado no canto noroeste, mirando o muro norte):
# as 7 horas sem o sangue ("antes") e com ele ("depois"), mais de perto e os outros três muros.
# Uso: godot --path . -s res://tools/blood_shots.gd -- <pasta_saida> [fases, ex. 1,4]   (precisa de janela)

const SIZE := Vector2i(1600, 900)
const STAND := Vector3(-9.3, 0, -22.3)
const AIM := Vector3(-9.3, 1.35, -27.5)
const CLOSE := [ # nome, de onde a câmera olha, para onde
	["perto_norte", Vector3(-12.0, 4.6, -23.6), Vector3(-12.0, 1.1, -28.2)],
	["quina_norte", Vector3(-4.0, 3.0, -25.8), Vector3(-7.2, 1.2, -28.2)],
	["muro_sul", Vector3(9.0, 9.0, 20.5), Vector3(9.0, 1.0, 28.2)],
	["muro_oeste", Vector3(-19.0, 10.0, -8.0), Vector3(-28.2, 1.0, -8.0)],
	["muro_leste", Vector3(19.0, 10.0, -8.0), Vector3(28.2, 1.0, -8.0)],
]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	var phases: Array = [1, 2, 3, 4, 5, 6, 7]
	if args.size() > 1:
		phases = Array(args[1].split(",")).map(func(s: String) -> int: return int(s))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.player.position = STAND
	main.auto_aim = AIM
	main.hud.visible = false
	var blood: Node3D = main.arena.get_node("WallBlood")
	var close := Camera3D.new()
	close.fov = 40.0
	close.far = 300.0
	main.world.add_child(close)
	for i in 120:
		await process_frame
	for phase in phases:
		main.arena.lighting.set_hour(phase)
		main._set_flashlight(phase)
		main.cam.make_current()
		for state in ["antes", "depois"]:
			blood.visible = state == "depois"
			await _save(out_dir, "%s_hora%d" % [state, phase], 20)
		if phase == phases[0] or phase == 4:
			for shot in CLOSE:
				close.global_position = shot[1]
				close.look_at(shot[2])
				close.make_current()
				await _save(out_dir, "%s_hora%d" % [shot[0], phase], 10)
	print("prints salvos em ", out_dir)
	quit()

func _save(out_dir: String, shot: String, frames: int) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))
