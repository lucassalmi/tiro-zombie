extends SceneTree
# Prints do sangue líquido e da cabeça arrancada pelo calibre 12.
# Uso: godot --path . --resolution 1280x720 -s res://tools/sangue_shots.gd -- <pasta_saida>   (precisa de janela)

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("sangue_%s.png" % shot_name))
	print("print: sangue_%s.png" % shot_name)

func _wait(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _zombie(pos: Vector3, kind := Zombie.Kind.ROMERO) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0, kind)
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.waves.break_left = 999.0
	main.player.global_position = Vector3.ZERO
	main.hud.visible = false

	# câmera só para os prints, bem perto do infectado
	cam = Camera3D.new()
	cam.fov = 50.0
	main.world.add_child(cam)
	cam.global_position = Vector3(2.6, 1.7, 2.6)
	cam.look_at(Vector3(0, 1.4, -4.0) + Vector3(0, 0.1, 0))

	var z := _zombie(Vector3(0, 0, -4))
	await _wait(60)
	cam.make_current()
	await _wait(10)
	await _shot("antes")

	# tiro comum no peito: respingo líquido
	main.fx.blood_hit(z.global_position + Vector3(0, 1.2, 0.3), Vector3(0, 0.2, 1).normalized(), 18)
	await _wait(4)
	await _shot("respingo")
	await _wait(14)
	await _shot("respingo_depois")

	# calibre 12 na cabeça
	var height: float = Zombie.PROFILES[z.kind]["height"]
	z.take_damage(23.0, Vector3(0, 0.15, 1).normalized(), z.global_position + Vector3(0, height * 0.9, 0), true)
	await _wait(3)
	await _shot("cabeca_1")
	await _wait(10)
	await _shot("cabeca_2")
	await _wait(25)
	await _shot("cabeca_3")
	await _wait(60)
	await _shot("cabeca_4")

	quit(0)
