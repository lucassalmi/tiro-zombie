extends SceneTree
# Mostra os pedaços de cada pacote do posto, com nome e tamanho, em folhas de miniaturas (de cima e em 3/4).
# Uso: godot --path . -s res://tools/posto_inspect.gd -- <pasta_saida> [pacote]   (precisa de janela)

const DIR := "res://assets/models/posto/"
const CELL := 320
const COLUMNS := 6
const ROWS := 4
const VIEWS := {"3q": Vector3(1.0, 0.8, 1.2), "cima": Vector3(0.0, 1.0, 0.0001)}

var out_dir := "user://"
var view: SubViewport
var camera: Camera3D
var label: Label

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_build_studio()
	await process_frame
	var packs := [args[1]] if args.size() > 1 else Array(DirAccess.get_directories_at(DIR))
	for pack in packs:
		await _shoot_pack(pack)
	quit()

## Um estúdio à parte: fundo claro, uma luz e a câmera sem perspectiva.
func _build_studio() -> void:
	view = SubViewport.new()
	view.size = Vector2i(CELL, CELL)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.62, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.55
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	view.add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	label = Label.new()
	label.position = Vector2(6, 4)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color.BLACK)
	view.add_child(label)

## Os pedaços de um pacote: os filhos do primeiro nó que se divide, só os que têm malha.
func _parts(scene: Node) -> Array:
	var node := scene
	while node.get_child_count() == 1 and not node.get_child(0) is MeshInstance3D:
		node = node.get_child(0)
	return node.get_children().filter(func(c: Node) -> bool: return not _meshes(c).is_empty())

func _meshes(node: Node) -> Array:
	var found: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.append(node)
	return found

func _box(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in _meshes(node):
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func _shoot_pack(pack: String) -> void:
	var sheets := {}
	var scene: Node3D = load(DIR + pack + "/scene.gltf").instantiate()
	view.add_child(scene)
	var parts := _parts(scene)
	var names: Array = parts.map(func(p: Node) -> String: return p.name)
	print("== %s: %d pedaços" % [pack, parts.size()])
	for i in parts.size():
		for p in parts:
			(p as Node3D).visible = p == parts[i]
		var box := _box(parts[i])
		print("%s  tam %.3f x %.3f x %.3f  meio %.3f %.3f %.3f" % [names[i], box.size.x, box.size.y, box.size.z, box.get_center().x, box.get_center().y, box.get_center().z])
		label.text = "%s\n%.2f x %.2f x %.2f" % [names[i], box.size.x, box.size.y, box.size.z]
		for v in VIEWS:
			var reach := maxf(box.size.length(), 0.001)
			camera.size = reach * 1.05
			camera.position = box.get_center() + (VIEWS[v] as Vector3).normalized() * reach * 3.0
			camera.near = reach * 0.01
			camera.far = reach * 10.0
			camera.look_at(box.get_center(), Vector3(0, 0, -1) if v == "cima" else Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			var cell := i % (COLUMNS * ROWS)
			var key: String = "%s_%s_%d" % [pack, v, i / (COLUMNS * ROWS) + 1]
			if not sheets.has(key):
				var sheet := Image.create(COLUMNS * CELL, ROWS * CELL, false, Image.FORMAT_RGB8)
				sheet.fill(Color(0.2, 0.2, 0.2))
				sheets[key] = sheet
			(sheets[key] as Image).blit_rect(shot, Rect2i(0, 0, CELL, CELL), Vector2i(cell % COLUMNS, cell / COLUMNS) * CELL)
	for key in sheets:
		(sheets[key] as Image).save_png(out_dir.path_join(key + ".png"))
	scene.queue_free()
	await process_frame
