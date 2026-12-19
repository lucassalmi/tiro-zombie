extends SceneTree
# Fotos da faísca do impacto no muro de pedra e na caminhonete (metal), na câmera do jogo e de perto.
# Uso: godot --path . -s res://tools/impact_shots.gd -- <pasta_saida>   (precisa de janela)

const TARGETS := {
	"pedra": {"from": Vector3(-10, 0, -20), "at": Vector3(-10, 1.35, -30)},
	"caminhonete": {"from": Vector3(5, 0, -11), "at": Vector3(5, 1.0, -18)},
}
const PHASES := {"dia": 1, "noite": 6}

var main: Node
var out := "user://"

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
	var close := Camera3D.new()
	close.fov = 35.0
	main.add_child(close)
	var hit := [Vector3.ZERO]
	main.fx.impact_spawned.connect(func(pos: Vector3) -> void: hit[0] = pos)
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		for target: String in TARGETS:
			var t: Dictionary = TARGETS[target]
			main.player.global_position = t["from"]
			main.auto_aim = t["at"]
			await _wait(1.5)
			for view: String in ["jogo", "perto"]:
				if view == "perto":
					close.global_position = (hit[0] as Vector3) + Vector3(1.6, 0.7, 1.6)
					close.look_at(hit[0])
					close.make_current()
				else:
					main.cam.make_current()
				await _wait(1.2)
				main.player.ammo[main.player.weapon] = 30
				main.player._shoot()
				for i in 40: # o traço chega e solta a faísca
					await process_frame
					if (hit[0] as Vector3) != Vector3.ZERO and not main.fx.get_children().any(func(c: Node) -> bool: return c is Tracer and c.is_active() and c.head_distance() < c._dist):
						break
				await process_frame
				await _shot("%s_%s_%s" % [phase, target, view])
	quit()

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
