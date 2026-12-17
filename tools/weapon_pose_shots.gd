extends SceneTree
# Prints das 7 armas na mão do soldado, para conferir a pegada.
# Uso: godot --path . -s res://tools/weapon_pose_shots.gd -- <pasta_saida>   (precisa de janela)
# Gera armas_side.png, armas_front34.png, armas_top.png e armas_jogo.png: uma linha por arma,
# nos estados mirando, correndo, deslizando, recarregando e arremessando granada.
# E armas_maos.png (mirando) e armas_maos_recarregar.png: close das mãos de cada arma,
# vistas da direita, da esquerda e de cima.
# E recarga_esquerda.png e recarga_frente.png: os momentos da recarga (uma linha por arma),
# vistos pelo lado da mão que recarrega.

const HAND_CELL := Vector2i(700, 500)
const HAND_ZOOM := 0.85 # metros de altura em cada close
## de onde a câmera olha as mãos (espaço do soldado, que olha para -Z)
const HAND_VIEWS := [Vector3(1, 0.25, -0.25), Vector3(-1, 0.25, -0.25), Vector3(0.15, 1, 0.35)]
const STATES := [["aim", 0.0], ["sprint", 7.0], ["slide", 0.0], ["reload", 0.0], ["throw", 0.0]]
const GAP_X := 1.8 # entre os estados
const SHEET_WIDTH := 13.4 # metros que o print mostra na horizontal, no mínimo
const SHEET := Vector2i(2500, 3000) # tamanho do print, maior que a tela
const RELOAD_CELL := Vector2i(600, 600)
const RELOAD_ZOOM := 1.0 # metros de altura em cada quadro da recarga
const RELOAD_VIEWS := {"esquerda": Vector3(0, 0.25, 1), "frente": Vector3(-0.7, 0.45, 1)} # câmera, com o soldado virado 90°
## arma -> [passo, momento] que vão para o print
const RELOAD_CASES := {
	"ak": [["mag_out", 1.0], ["pouch", 0.5], ["mag_in", 1.0], ["bolt", 0.7]],
	"shotgun": [["shell", 0.4], ["shell", 1.0], ["pump", 0.65]],
	"pistol": [["mag_in", 1.0], ["bolt", 0.7]],
	"bullpup": [["mag_out", 0.4], ["pouch", 0.5], ["mag_in", 1.0], ["bolt", 0.7]],
	"bullpup_big": [["mag_out", 0.4], ["pouch", 0.5], ["mag_in", 1.0], ["bolt", 0.7]],
}
## vista: [direção da câmera, giro do soldado (graus)]
const VIEWS := {
	"side": [Vector3(0, 0.35, 1), -90.0],
	"front34": [Vector3(-0.5, 0.45, 1), -90.0],
	"top": [Vector3(0, 1, 0.02), -90.0],
	"jogo": [Vector3(0, 14.5, 8), 0.0],
}

var rigs: Array = []
var view_port: SubViewport

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var world := Node3D.new()
	view_port = SubViewport.new()
	view_port.size = SHEET
	view_port.own_world_3d = true
	view_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view_port)
	view_port.add_child(world)
	_add_light(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(cam)
	cam.current = true
	for view in VIEWS:
		await _shoot(world, cam, view, out_dir)
	world.free()
	await _shoot_hands("aim", "armas_maos.png", out_dir)
	await _shoot_hands("reload", "armas_maos_recarregar.png", out_dir)
	for view in RELOAD_VIEWS:
		await _shoot_reload(view, out_dir)
	print("prints salvos em ", out_dir)
	quit()

func _add_light(world: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.58, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.85, 0.85)
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(sun)

func _shoot(world: Node3D, cam: Camera3D, view: String, out_dir: String) -> void:
	var group := Node3D.new()
	world.add_child(group)
	rigs.clear()
	var dir: Vector3 = (VIEWS[view][0] as Vector3).normalized()
	var turn: float = VIEWS[view][1]
	var up := Vector3.FORWARD if view == "top" else Vector3.UP
	cam.look_at_from_position(dir * 40.0, Vector3.ZERO, up)
	# grade no plano da tela: colunas = estados, linhas = armas
	var right := cam.global_transform.basis.x
	var screen_up := cam.global_transform.basis.y
	var ids := Weapons.TABLE.keys()
	var row_h := 1.55 if view == "top" or view == "jogo" else 1.95
	for row in ids.size():
		for col in STATES.size():
			var at := right * (col - 2.0) * GAP_X - screen_up * (row - 3) * row_h
			var rig := SoldierRig.new()
			rig.weapon = ids[row]
			group.add_child(rig)
			rig.position = at - Vector3(0, 1.1, 0)
			rig.rotation_degrees.y = turn
			rig.state = STATES[col][0]
			rig.move_speed = STATES[col][1]
			rig.move_local = Vector2(0, 1)
			rig.throw_progress = 0.2
			rigs.append(rig)
		var label := Label3D.new()
		label.text = "%s\n%s" % [ids[row], "mirando, correndo,\ndeslizando,\nrecarregando, granada" if row == 0 else ""]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.pixel_size = 0.006
		label.position = right * -3.0 * GAP_X - screen_up * (row - 3) * row_h
		group.add_child(label)
	# cabe a altura das 7 linhas e a largura com os nomes à esquerda
	cam.size = maxf(row_h * ids.size() + 0.4, SHEET_WIDTH * SHEET.y / SHEET.x)
	for i in 45:
		for rig in rigs:
			rig.update_rig(1.0 / 60.0)
		await process_frame
	view_port.get_texture().get_image().save_png(out_dir.path_join("armas_%s.png" % view))
	group.free()

## Uma linha por arma, três ângulos: cada close é uma janelinha, coladas num print só.
func _shoot_hands(state: String, file: String, out_dir: String) -> void:
	var ids := Weapons.TABLE.keys()
	var sheet := Image.create_empty(HAND_CELL.x * HAND_VIEWS.size(), HAND_CELL.y * ids.size(), false, Image.FORMAT_RGBA8)
	for row in ids.size():
		var cell := SubViewport.new()
		cell.size = HAND_CELL
		cell.own_world_3d = true
		cell.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(cell)
		var world := Node3D.new()
		cell.add_child(world)
		_add_light(world)
		var rig := SoldierRig.new()
		rig.weapon = ids[row]
		world.add_child(rig)
		rig.state = state
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = HAND_ZOOM
		world.add_child(cam)
		cam.current = true
		var label := Label.new()
		label.text = ids[row]
		label.add_theme_font_size_override("font_size", 34)
		cell.add_child(label)
		for col in HAND_VIEWS.size():
			for i in 40 if col == 0 else 4:
				rig.update_rig(1.0 / 60.0)
				await process_frame
			var focus: Vector3 = (rig.r_target.global_position + rig.l_target.global_position) * 0.5
			var dir: Vector3 = (HAND_VIEWS[col] as Vector3).normalized()
			cam.look_at_from_position(focus + dir * 3.0, focus, Vector3.FORWARD if col == 2 else Vector3.UP)
			for i in 4:
				rig.update_rig(1.0 / 60.0)
				await process_frame
			var img := cell.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, HAND_CELL), Vector2i(col, row) * HAND_CELL)
		cell.free()
	sheet.save_png(out_dir.path_join(file))

## Uma linha por arma, um quadro por momento da recarga.
func _shoot_reload(view: String, out_dir: String) -> void:
	var ids := RELOAD_CASES.keys()
	var columns := 0
	for k in ids:
		columns = maxi(columns, RELOAD_CASES[k].size())
	var sheet := Image.create_empty(RELOAD_CELL.x * columns, RELOAD_CELL.y * ids.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.55, 0.58, 0.62))
	for row in ids.size():
		for col in RELOAD_CASES[ids[row]].size():
			var case: Array = RELOAD_CASES[ids[row]][col]
			var cell := SubViewport.new()
			cell.size = RELOAD_CELL
			cell.own_world_3d = true
			cell.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(cell)
			var world := Node3D.new()
			cell.add_child(world)
			_add_light(world)
			var rig := SoldierRig.new()
			rig.weapon = ids[row]
			world.add_child(rig)
			rig.rotation_degrees.y = 90.0
			rig.state = "reload"
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = RELOAD_ZOOM
			world.add_child(cam)
			cam.current = true
			var dir: Vector3 = (RELOAD_VIEWS[view] as Vector3).normalized()
			var focus := Vector3(-0.2, 1.25, 0) # o peito, um pouco para o lado da arma
			cam.look_at_from_position(focus + dir * 3.0, focus, Vector3.UP)
			var label := Label.new()
			label.text = "%s %s %.2f" % [ids[row], case[0], case[1]]
			label.add_theme_font_size_override("font_size", 30)
			cell.add_child(label)
			for i in 40:
				rig.update_rig(1.0 / 60.0)
				await process_frame
			rig.reload_step = case[0]
			rig.reload_t = case[1]
			for i in 30:
				rig.update_rig(1.0 / 60.0)
				await process_frame
			await RenderingServer.frame_post_draw # com o PC ocupado, a imagem podia ser a de antes
			var img := cell.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, RELOAD_CELL), Vector2i(col, row) * RELOAD_CELL)
			cell.free()
	sheet.save_png(out_dir.path_join("recarga_%s.png" % view))
