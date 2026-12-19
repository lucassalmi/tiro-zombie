extends SceneTree
# Fotos do clarão de cada tipo de arma e da fumacinha, na câmera do jogo e de perto, de dia (fase 1) e de noite (fase 6).
# Uso: godot --path . -s res://tools/muzzle_shots.gd -- <pasta_saida>   (precisa de janela)

const PHASES := {"dia": 1, "noite": 6}
const GUNS := ["pistol", "rifle", "ak", "shotgun"]

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var close := Camera3D.new()
	close.fov = 35.0
	main.add_child(close)
	for phase: String in PHASES:
		main.start_phase(PHASES[phase])
		main.pending = 0
		var p: Player = main.player
		p.global_position = Vector3.ZERO
		main.auto_aim = Vector3(-3, 1.35, -12)
		await _wait(1.5)
		for gun: String in GUNS:
			if gun == "pistol":
				p._switch("pistol")
			else:
				p.give_primary(gun)
			await _wait(0.6)
			for view: String in ["jogo", "perto"]:
				if view == "jogo":
					main.cam.make_current()
				else:
					var muzzle := p.rig.muzzle.global_position
					close.global_position = muzzle + Vector3(1.6, 0.8, 0.4)
					close.look_at(muzzle)
					close.make_current()
				await _wait(0.6)
				p.ammo[p.weapon] = Weapons.TABLE[p.weapon]["mag"]
				p._shoot()
				await _shot("%s_%s_%s_clarao" % [phase, gun, view])
				await _wait(GunSmoke.QUIET_TIME + 0.45)
				await _shot("%s_%s_%s_fumaca" % [phase, gun, view])
				await _wait(1.6)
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
