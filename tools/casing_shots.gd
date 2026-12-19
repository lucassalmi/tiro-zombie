extends SceneTree
# Fotos das cápsulas: na câmera do jogo e de perto, com o tamanho real e com 1,5x, de dia (fase 1) e de noite (fase 6).
# Uso: godot --path . -s res://tools/casing_shots.gd -- <pasta_saida>   (precisa de janela)

const SIZES := {"real": 1.0, "x1_5": 1.5}
const PHASES := {"dia": 1, "noite": 6}
const GUNS := ["rifle", "ak", "shotgun", "pistol"]

var main: Node
var out := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	GraphicsSettings.capped = true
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
		for size: String in SIZES:
			_resize(SIZES[size])
			for gun: String in GUNS:
				if gun == "pistol":
					p._switch("pistol")
				else:
					p.give_primary(gun)
				await _wait(0.5)
				main.cam.make_current()
				await _burst(p, gun)
				await _shot("%s_%s_%s_jogo_voando" % [phase, size, gun])
				close.global_position = Vector3(1.0, 1.1, 1.5)
				close.look_at(Vector3(0.8, 0.2, -0.1))
				close.make_current()
				await _burst(p, gun)
				await _shot("%s_%s_%s_perto_voando" % [phase, size, gun])
				await _wait(1.6)
				await _shot("%s_%s_%s_perto_chao" % [phase, size, gun])
				main.cam.make_current()
				await _wait(0.1)
				await _shot("%s_%s_%s_jogo_chao" % [phase, size, gun])
				await _wait(5.0) # as cápsulas somem antes da próxima arma
	quit()

## Uma rajada curta (nas de um tiro por clique, três tiros).
func _burst(p: Player, gun: String) -> void:
	var shots := 8 if Weapons.TABLE[gun]["auto"] else 3
	for i in shots:
		p.ammo[p.weapon] = Weapons.TABLE[p.weapon]["mag"]
		p._shoot()
		await _wait(maxf(Weapons.TABLE[gun]["rate"], 0.09))
	if Weapons.TABLE[gun]["pump_after_shot"]:
		await _wait(0.15)

func _resize(size: float) -> void:
	for caliber: String in ShellCasings.SLOTS:
		var k: ShellCasings.Kind = main.fx.casings._kinds[caliber]
		k.mm.mesh = ShellCasings.build_mesh(caliber, size)
		k.mat.set_shader_parameter("u_radius", k.mm.mesh.get_aabb().size.y * 0.5)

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
