extends SceneTree
# Prints das 7 horas do dia: a vista do jogo em cada fase e a arena de cima nas horas 1, 4 e 7.
# Os infectados ficam parados no mesmo lugar em todas, para dar para comparar.
# Uso: godot --path . -s res://tools/day_shots.gd -- <pasta_saida>   (precisa de janela)

const SIZE := Vector2i(1600, 900)
const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0
const TOP_SHOTS: Array[int] = [1, 4, 7]
const AIM := Vector3(0, 1.35, -10)
const INFECTED_AT: Array[Vector3] = [
	Vector3(-2.5, 0, -6), Vector3(3.0, 0, -8), Vector3(0.5, 0, -11),
	Vector3(-7, 0, -1), Vector3(8, 0, 2), Vector3(-4, 0, 6),
]

var out_dir := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.auto_aim = AIM
	await _place_infected(main)
	main.hud.visible = false
	var top := Camera3D.new()
	top.far = 300.0
	top.fov = TOP_FOV
	main.world.add_child(top)
	top.global_position = Vector3(0, TOP_HEIGHT, 0)
	top.rotation_degrees = Vector3(-90, 0, 0)
	for phase in range(1, DayCycle.HOURS.size() + 1):
		main.arena.lighting.set_hour(phase)
		main.cam.make_current()
		await _save("hora%d_jogo" % phase, 30)
		if phase in TOP_SHOTS:
			top.make_current()
			await _save("hora%d_cima" % phase, 10)
	print("prints salvos em ", out_dir)
	quit()

## Põe os infectados em volta do soldado, deixa andarem um pouco e congela.
func _place_infected(main: Node) -> void:
	for at in INFECTED_AT:
		var z := Zombie.new()
		z.setup_phase(main, main.player, main.campaign.stats())
		z.position = at
		z.rotation.y = atan2(-at.x, -at.z)
		main.zombies_node.add_child(z)
	for i in 90:
		main.player.health = main.player.max_health
		await process_frame
	main.zombies_node.process_mode = Node.PROCESS_MODE_DISABLED

func _save(shot: String, frames: int) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))
