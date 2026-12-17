extends SceneTree
## Fotografa cada arma da Weapons.TABLE de lado, com fundo transparente, para os cartões da loja.
## Uso (com janela): godot --path . -s res://tools/shop_icons.gd  e depois  godot --headless --path . --import

const SIZE := Vector2i(720, 300)
const MARGIN := 1.08 # folga em volta da arma
const AMBIENT := 0.8
const SUN_ENERGY := 1.1
const SUN_ANGLE := Vector3(-35.0, 30.0, 0.0)

func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(Shop.ICON_DIR)
	for id in Weapons.TABLE:
		await _shoot(id)
	quit()

func _shoot(id: String) -> void:
	var w: Dictionary = Weapons.TABLE[id]
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = AMBIENT
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN_ANGLE
	sun.light_energy = SUN_ENERGY
	view.add_child(sun)

	var gun: Node3D = load(w["model"]).instantiate()
	Weapons.darken(gun) # as mesmas cores que a arma tem na mão do soldado
	gun.transform = Transform3D(Basis.from_euler(w["fix_rot"] * (PI / 180.0)), w["fix_pos"])
	view.add_child(gun)
	var box := gun.transform * SoldierRig._local_aabb(gun)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = maxf(box.size.y, box.size.x * SIZE.y / SIZE.x) * MARGIN # o cano (+X) fica para a direita
	cam.near = 0.01
	view.add_child(cam)
	cam.position = box.get_center() + Vector3(0, 0, box.size.z + 2.0)
	cam.current = true

	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	var used := img.get_used_rect()
	img.get_region(used).save_png(Shop.icon_path(id))
	print("%s: %dx%d" % [id, used.size.x, used.size.y])
	view.queue_free()
