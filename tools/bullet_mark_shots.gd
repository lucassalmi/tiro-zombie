extends SceneTree
# Fotos das marcas de tiro no muro, na caminhonete, no container e na barreira, na câmera do jogo e de perto.
# Uso: godot --path . -s res://tools/bullet_mark_shots.gd -- <pasta_saida> [smaa]   (precisa de janela)
# Com "smaa", a foto sai como na RX 400/500 (sem MSAA). Com --write-movie (e "video"), grava a rajada e o sumiço.

const TARGETS := {
	"muro": {"from": Vector3(-10, 0, -23.5), "at": Vector3(-10, 1.35, -30), "look": Vector3(-10, 1.1, -28)},
	"caminhonete": {"from": Vector3(11.5, 0, -15.5), "at": Vector3(5.5, 1.2, -18)},
	"container": {"from": Vector3(-5, 0, 25), "at": Vector3(-5, 1.35, 18)},
	"barreira": {"from": Vector3(13, 0, -5), "at": Vector3(9, 1.0, -9)},
}
const PHASES := {"dia": 1, "noite": 6}
const BURST := 14

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(11)
	MainMenu.done = true
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var smaa := args.has("smaa")
	if smaa:
		GraphicsSettings.msaa_broken = true
		GraphicsSettings.apply(GraphicsSettings.Quality.ALTA, root, main.arena.lighting, main.player.flashlight)
	print("msaa ", root.msaa_3d, " aa ", root.screen_space_aa)
	if args.has("video"):
		await _video()
		quit()
		return
	var close := Camera3D.new()
	close.fov = 35.0
	main.add_child(close)
	var hits: Array[Vector3] = []
	main.fx.impact_spawned.connect(func(pos: Vector3) -> void: hits.append(pos))
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		for target: String in TARGETS:
			var t: Dictionary = TARGETS[target]
			main.player.global_position = t["from"]
			main.auto_aim = t["at"]
			main.cam.make_current()
			await _wait(1.6)
			main.fx.marks.clear()
			hits.clear()
			await _burst(t["at"], BURST)
			await _wait(1.4)
			await _shot("%s_%s_jogo" % [phase, target])
			var list: Array = main.fx.marks.marks()
			print(target, ": ", list.size(), " marcas")
			if list.is_empty():
				continue
			var middle := Vector3.ZERO
			for m: Dictionary in list:
				middle += (m["transform"] as Transform3D).origin / list.size()
			var face: Vector3 = (list[0]["transform"] as Transform3D).basis.z.normalized()
			main.fx.marks.clear()
			await _burst(t["at"], BURST)
			close.global_position = middle + face * 2.3 + Vector3(0.3, 0.9, 0)
			close.look_at(middle)
			close.make_current()
			await _wait(1.4)
			await _shot("%s_%s_perto" % [phase, target])
	quit()

## Tiros de verdade do soldado, com a mira passeando um pouco em volta do alvo.
func _burst(at: Vector3, n: int) -> void:
	var from: Vector3 = main.player.global_position
	var side := Vector3.UP.cross((from - at).normalized()).normalized()
	for i in n:
		main.auto_aim = at + side * randf_range(-0.7, 0.7)
		await _wait(0.05)
		main.player.ammo[main.player.weapon] = 30
		main.player.spread_bonus = 0.0
		main.player._shoot()
		await _wait(0.05)
	main.auto_aim = at

## A rajada no muro e na caminhonete, e as marcas sumindo: na câmera do jogo e de mais perto.
func _video() -> void:
	main.start_phase(1)
	main.pending = 0
	var close := Camera3D.new()
	close.fov = 40.0
	main.add_child(close)
	for target: String in ["muro", "caminhonete"]:
		var t: Dictionary = TARGETS[target]
		for near: bool in [false, true]:
			main.fx.marks.clear()
			main.player.global_position = t["from"]
			main.auto_aim = t["at"]
			main.cam.make_current()
			if near:
				var at: Vector3 = t.get("look", t["at"])
				var back: Vector3 = ((t["from"] as Vector3) - at) * Vector3(1, 0, 1)
				close.global_position = at + back.normalized() * 3.6 + Vector3(1.4, 1.3, 0)
				close.look_at(at + Vector3.DOWN * 0.1)
				close.make_current()
			await _wait(1.0)
			await _burst(t["at"], 20)
			await _wait(5.3)

func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		main.player.health = main.player.max_health
		await process_frame
		left -= root.get_process_delta_time()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("salvo ", name)
