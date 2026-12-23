extends SceneTree
# A fumaça do cano quadro a quadro, com o soldado atirando, correndo com Shift e girando a mira: recortes da
# câmera do jogo e de uma câmera de perto, de dia (fase 1) e de noite (fase 6).
# Uso: godot --path . --fixed-fps 60 -s res://tools/smoke_shots.gd -- <pasta_saida> [armas separadas por vírgula]
# Com --write-movie e a pasta seguida de "video", passa por todas as armas na câmera do jogo.

const PHASES := {"dia": 1, "noite": 6}
const TIMES := [0.02, 0.15, 0.3, 0.5, 0.7, 0.95, 1.25, 1.6, 2.0] # s depois do último tiro
const BURST := {"pistol": 2, "rifle": 14, "ak": 12, "bullpup": 14, "bullpup_big": 16, "shotgun": 1, "shotgun_combat": 2}

var main: Node
var p: Player
var close: Camera3D
var out := "user://"
var aim_angle := 0.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(11)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	p = main.player
	close = Camera3D.new()
	close.fov = 35.0
	main.add_child(close)
	if args.size() > 1 and args[1] == "video":
		await _video()
		quit()
		return
	var guns: Array = args[1].split(",") if args.size() > 1 else ["pistol", "rifle", "shotgun"]
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		for gun: String in guns:
			for view: String in ["jogo", "perto"]:
				await _take(phase, gun, view)
	quit()

func _take(phase: String, gun: String, view: String) -> void:
	await _ready_gun(gun)
	if view == "jogo":
		main.cam.make_current()
	else:
		close.make_current()
	Input.action_press("move_right")
	await _wait(0.5, 0.0)
	await _burst(gun, 0.0)
	Input.action_press("sprint")
	var t := 0.0
	var i := 0
	while i < TIMES.size():
		await _wait(1.0 / 60.0, 1.6 if t < 0.55 else -2.2) # gira a mira para um lado e depois para o outro
		if t > 0.55:
			Input.action_release("sprint") # solta o Shift: a arma volta a mirar e girar
		t += 1.0 / 60.0
		if t >= TIMES[i]:
			await _shot("%s_%s_%s_%d" % [phase, gun, view, i])
			i += 1
	Input.action_release("sprint")
	Input.action_release("move_right")
	await _wait(1.5, 0.0)

func _ready_gun(gun: String) -> void:
	p.global_position = Vector3(-4, 0, 1)
	aim_angle = -0.25
	if gun == "pistol":
		p._switch("pistol")
	else:
		p.give_primary(gun)
	p.stamina = 100.0
	await _wait(1.2, 0.0)

func _burst(gun: String, turn: float) -> void:
	for i in int(BURST[gun]):
		p.ammo[p.weapon] = Weapons.TABLE[p.weapon]["mag"]
		p._shoot()
		if i < int(BURST[gun]) - 1:
			await _wait(Weapons.TABLE[p.weapon]["rate"], turn)

## Todas as armas em seguida, na câmera do jogo: rajada parado, andando e girando, e correndo com Shift.
## De dia passa pelas 7; de noite, pela pistola, a M4 e a escopeta.
func _video() -> void:
	var label := Label.new()
	label.position = Vector2(345, 640)
	label.add_theme_font_size_override("font_size", 30)
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.add_child(label)
	main.add_child(layer)
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		var guns := BURST.keys() if phase == "dia" else ["pistol", "rifle", "shotgun"]
		for gun: String in guns:
			label.text = "%s (%s)" % [Weapons.TABLE[gun]["name"], phase]
			await _ready_gun(gun)
			await _burst(gun, 0.0) # parado
			await _wait(1.3, 0.0)
			Input.action_press("move_right")
			await _wait(0.2, 0.0)
			await _burst(gun, 0.8)
			await _wait(0.5, 1.8) # andando e girando
			Input.action_press("sprint")
			await _wait(0.8, -1.5)
			Input.action_release("sprint")
			Input.action_release("move_right")
			await _wait(0.8, 0.0)

func _wait(seconds: float, turn: float) -> void:
	var left := seconds
	while left > 0.001:
		aim_angle += turn / 60.0
		main.auto_aim = p.global_position + Vector3(sin(aim_angle), 0.0, -cos(aim_angle)) * 9.0 + Vector3(0, 1.35, 0)
		p.health = p.max_health
		var mid := p.global_position + Vector3(0, 1.2, -0.3)
		close.global_position = mid + Vector3(1.3, 3.6, 2.9)
		close.look_at(mid)
		await process_frame
		left -= 1.0 / 60.0

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if name.contains("_jogo_"):
		var at := Vector2i(main.cam.unproject_position(p.global_position + Vector3(0, 1.3, 0)) * Vector2(img.get_size()) / root.get_visible_rect().size)
		img = img.get_region(Rect2i(at - Vector2i(230, 200), Vector2i(460, 400)))
	else:
		img = img.get_region(Rect2i(350, 100, 900, 700))
	img.save_png(out.path_join(name + ".png"))
