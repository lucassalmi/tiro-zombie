extends SceneTree
# Vídeo curto do traço (use com --write-movie): a M4 em rajada na câmera do jogo e depois o atirador do
# helicóptero com o traço "cine", visto de lado e de longe.
# Uso: godot --path . --write-movie <saida.avi> --fixed-fps 60 -s res://tools/tracer_video.gd -- <fotos>

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.start_phase(6)
	main.pending = 0
	var p: Player = main.player
	p.global_position = Vector3.ZERO
	main.auto_aim = Vector3(-3, 1.35, -12)
	await _frames(90)
	for burst in 3:
		for i in 8:
			p.ammo[p.weapon] = 30
			p._shoot()
			await _frames(5)
			if burst == 0 and i == 4:
				await _shot("m4_rajada")
		await _frames(30)
	# o atirador, visto como na cinemática: câmera baixa, de lado e longe
	var heli := Helicopter.new()
	main.world.add_child(heli)
	heli.global_position = Vector3(6, 3, -4)
	var gun := DoorGunner.new()
	gun.setup(main, heli)
	gun.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 40.0
	main.add_child(cam)
	cam.global_position = Vector3(14, 3.5, 16)
	cam.look_at(Vector3(12, 2.0, -4))
	cam.make_current()
	await _frames(60)
	for burst in 4:
		for i in 4:
			var to := Vector3(randf_range(18, 24), 0.0, randf_range(-6, -1))
			DoorGunner.shoot(main, gun.mount.muzzle(), null, to, 20.0, "cine", -10.0, false, gun.mount.pivot_frame())
			await _frames(2)
			if burst == 1 and i == 2:
				await _shot("atirador_cine")
			await _frames(6)
		await _frames(30)
	quit()

func _frames(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
