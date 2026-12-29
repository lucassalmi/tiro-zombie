extends SceneTree
# Fotos do estourador: andando, inchando (0, 0,5 e 1), estourando e a nuvem, de dia e de noite, com MSAA e SMAA.
# Uso: godot --path . -s res://tools/burster_shots.gd -- <pasta_saida>   (precisa de janela)

var out_dir := "user://"
var main: Node

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	MainMenu.done = true
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos_estourador.txt"
	root.add_child(main)
	current_scene = main
	await process_frame
	for hour in [2, 5]:
		for aa in ["msaa", "smaa"]:
			await _scene(hour, aa)
	quit()

func _scene(hour: int, aa: String) -> void:
	root.msaa_3d = Viewport.MSAA_4X if aa == "msaa" else Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if aa == "msaa" else Viewport.SCREEN_SPACE_AA_SMAA
	main.start_phase(hour)
	main.pending = 0
	main.hud.visible = false
	var p: Player = main.player
	p.untouchable = true
	p.global_position = Vector3(0, 0, 3)
	main.auto_aim = Vector3(0, 1.35, -20)
	var tag := "%d_%s" % [hour, aa]
	# três parados lado a lado, com o inchaço em 0, 0,5 e 1
	var list: Array = []
	for i in 3:
		var z := _burster(Vector3(-2.4 + i * 2.4, 0, -1.0))
		z.set_physics_process(false)
		z.rotation.y = PI
		z.play_anim("Walk", 0.0)
		z.anim.seek(0.35 + i * 0.3, true)
		z.anim.speed_scale = 0.0
		z.swell = i * 0.5
		z._show_swell(0.0)
		list.append(z)
	await _wait(1.0)
	_shot("parados_" + tag)
	_shot_close("perto_" + tag, list)
	for z in list:
		z.remove_from_group("zombies")
		z.queue_free()
	await _wait(0.3)
	# um estouro no tempo
	var one := _burster(Vector3(0, 0, -1.5))
	await _wait(0.2)
	one.take_damage(9999.0, Vector3.BACK, one.global_position + Vector3.UP, 0.0)
	await _wait(0.33)
	_shot("estouro_" + tag)
	await _wait(0.45)
	_shot("nuvem_" + tag)
	await _wait(1.3)
	_shot("fim_" + tag)
	await _wait(1.5)
	# vários juntos, no meio da horda
	for i in 4:
		var z := _burster(Vector3(-3.0 + i * 2.0, 0, -2.0 - (i % 2)))
		z.take_damage(9999.0, Vector3.BACK, z.global_position + Vector3.UP, 0.0)
	await _wait(0.6)
	_shot("varios_" + tag)
	await _wait(3.0)

func _burster(pos: Vector3) -> Zombie:
	var z: Zombie = main._make_zombie(pos, true)
	z.state = "chase"
	z.collision_layer = 4
	z.model.position.y = 0.0
	z.speed = 0.0
	return z

func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await process_frame

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))

## Recorte do meio da tela, onde estão os três.
func _shot_close(name: String, list: Array) -> void:
	var img := root.get_texture().get_image()
	var cam: Camera3D = main.cam
	var box := Rect2(cam.unproject_position(list[0].global_position + Vector3(0, 1.0, 0)), Vector2.ZERO)
	for z: Zombie in list:
		box = box.expand(cam.unproject_position(z.global_position + Vector3(0, 2.0, 0))).expand(cam.unproject_position(z.global_position))
	var scale := Vector2(img.get_size()) / root.get_visible_rect().size
	var r := Rect2i(Rect2(box.position * scale, box.size * scale).grow(60.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(out_dir.path_join(name + ".png"))
