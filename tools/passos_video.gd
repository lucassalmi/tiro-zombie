extends SceneTree
# Vídeo com som dos passos (use com --write-movie): andando e com Shift, no concreto e na grama, e depois
# em câmera lenta, perto dos pés, com a marca do contato. Diz no terminal o segundo do vídeo de cada toque.
# Uso: godot --path . --windowed --resolution 1280x720 --write-movie <saida.avi> --fixed-fps 60 -s res://tools/passos_video.gd -- <fotos>

const GRASS_SPOT := Vector3(3.3, 0, -0.5)
const HOUR := 7 # amanhecendo, para ver os pés

var main: Node
var p: Player
var out := "user://"
var label: Label
var mark: MeshInstance3D
var mark_left := 0
var side_cam: Camera3D
var foot := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	GraphicsSettings.capped = false
	MainMenu.done = true
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	p = main.player
	main.set_process(false) # sem fases nem loja: a câmera é daqui
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	main.arena.lighting.set_hour(HOUR)
	main.hud.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 30
	root.add_child(layer)
	label = Label.new()
	label.position = Vector2(40, 30)
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)
	mark = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.17
	mark.mesh = ring
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.85, 0.1)
	mark.material_override = red
	mark.visible = false
	main.world.add_child(mark)
	main.sfx.played.connect(_on_sound) # o que toca de verdade, já ligado depois do Player
	p.rig.footstep.connect(func(f: String) -> void: foot = f)
	p.rig.footstep.disconnect(p._on_footstep)
	p.rig.footstep.connect(p._on_footstep)

	var concrete := _concrete_spot()
	for part in [["ANDANDO - CONCRETO", concrete, false], ["ANDANDO - GRAMA", GRASS_SPOT, false],
			["COM SHIFT - CONCRETO", concrete, true], ["COM SHIFT - GRAMA", GRASS_SPOT, true]]:
		await _walk(part[0], part[1], part[2], 4.0, false)
	# câmera lenta, perto dos pés
	side_cam = Camera3D.new()
	side_cam.fov = 32.0
	main.world.add_child(side_cam)
	side_cam.make_current()
	Engine.time_scale = 0.25
	await _walk("CÂMERA LENTA - CONCRETO", concrete, false, 3.0, true)
	await _walk("CÂMERA LENTA - GRAMA", GRASS_SPOT, false, 3.0, true)
	Engine.time_scale = 1.0
	quit()

func _concrete_spot() -> Vector3:
	for x in [0, -2, 2, -5, 5, -8, 8, -18, 18]:
		for z in [8, 6, 10, 0, 3, -3, 20, -20]:
			var at := Vector3(x, 0, z)
			var clear := true
			for dx in range(-2, 3):
				for dz in range(-5, 6):
					var q := at + Vector3(dx, 0, dz)
					clear = clear and not ArenaLayout.grass_cover(q)
					for o in ArenaLayout.OBSTACLES:
						clear = clear and not ArenaLayout.in_footprint(o, q, 0.5)
			if clear:
				return at
	return Vector3(0, 0, 8)

func _on_sound(n: String, _positional: bool) -> void:
	if not n.begins_with("step_"):
		return
	var at := p.rig.foot_position(foot)
	print("toque %.3f s pé %s %s" % [Engine.get_frames_drawn() / 60.0, "esquerdo" if foot == "Left" else "direito", "grama" if n == "step_grass" else "concreto"])
	mark.global_position = Vector3(at.x, 0.03, at.z)
	mark_left = 16

## `seconds` de jogo, indo e voltando em torno do ponto.
func _walk(title: String, at: Vector3, sprint: bool, seconds: float, close: bool) -> void:
	label.text = title
	for a in ["move_up", "move_down", "sprint"]:
		Input.action_release(a)
	p.global_position = at + Vector3(0, 0, 0 if close else 2)
	p.velocity = Vector3.ZERO
	if sprint:
		Input.action_press("sprint")
	var turn := seconds / 2.0 if close else (0.6 if sprint else 0.9)
	var t := 0.0
	var next := turn
	var dir := "move_up"
	Input.action_press(dir)
	var shot := false
	while t < seconds:
		if not close and t >= next:
			Input.action_release(dir)
			dir = "move_down" if dir == "move_up" else "move_up"
			Input.action_press(dir)
			next += turn * (2.0 if not close else 1.0)
		p.stamina = 100.0
		if close: # de perto ele anda no lugar: o pé não sai do quadro
			p.global_position = at
		p.aim_point = p.global_position + Vector3(0, Player.GUN_HEIGHT, -8)
		main.cam.global_position = p.global_position + main.CAM_OFFSET
		main.cam.look_at(p.global_position)
		if side_cam != null:
			side_cam.global_position = at + Vector3(3.2, 0.75, -0.2)
			side_cam.look_at(at + Vector3(0, 0.35, -0.1))
		main._update_listener()
		await process_frame
		t += p.get_process_delta_time()
		mark_left -= 1
		mark.visible = close and mark_left > 0
		if not shot and t > seconds * 0.5 and mark_left == 14:
			shot = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(title.validate_filename() + ".png"))
	Input.action_release(dir)
	Input.action_release("sprint")
