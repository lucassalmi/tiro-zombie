extends SceneTree
# Fotos da chuva na câmera do jogo: fases 2 a 7 com horda, o fim da chuva na fase 7, os chefes das fases 3 e 6, o
# resgate e as 3 suavizações (no mesmo instante: o relógio das gotas parado).
# Uso: godot --path . --fixed-fps 60 -s res://tools/rain_shots.gd -- <pasta_saida> [<prefixo>] [<cena>]   (precisa de janela)
# <cena>: fases, amanhecer, chefes, resgate ou qualidades (sem nada, todas).

const SIZE := Vector2i(1600, 900)
const HERE := Vector3(0, 0, 6)
const AIM := Vector3(0, 1.35, -4)
const PHASES: Array[int] = [2, 3, 4, 5, 6, 7]

var main: Node
var out := "user://"
var prefix := "foto"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		prefix = args[1]
	var scene := args[2] if args.size() > 2 else ""
	DirAccess.make_dir_recursive_absolute(out)
	root.size = SIZE
	GraphicsSettings.capped = false
	MainMenu.done = true
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_chuva_fotos.txt"
	root.add_child(main)
	current_scene = main
	await process_frame
	TestImmortal.set_on(main.player, true)
	if scene == "" or scene == "fases":
		for phase in PHASES:
			await _horde(phase)
			await _shot("fase%d" % phase)
	if scene == "" or scene == "amanhecer":
		await _horde(7)
		var t := 3.5 # o que a horda já gastou da luta
		for mark in [15.0, 25.0, 35.0]:
			await _wait(mark - t)
			t = mark
			await _shot("fase7_%ds" % int(mark))
			print("  força da chuva: %.2f" % main.arena.lighting.rain.strength)
	if scene == "" or scene == "qualidades":
		await _horde(6)
		main.arena.lighting.rain.process_mode = Node.PROCESS_MODE_DISABLED
		await _shot("fase6_alta")
		_apply(GraphicsSettings.Quality.BAIXA)
		await _wait(0.5)
		await _shot("fase6_desempenho")
		GraphicsSettings.msaa_broken = true # como na RX 400/500
		_apply(GraphicsSettings.Quality.ALTA)
		await _wait(0.5)
		await _shot("fase6_smaa")
		GraphicsSettings.msaa_broken = false
		_apply(GraphicsSettings.Quality.ALTA)
		main.arena.lighting.rain.process_mode = Node.PROCESS_MODE_INHERIT
	if scene == "" or scene == "chefes":
		for phase in [3, 6]:
			_clear()
			main.player.global_position = HERE
			main.start_boss_test(phase)
			await _wait(7.0)
			await _shot("chefe%d" % phase)
	if scene == "" or scene == "resgate":
		_clear()
		main.start_rescue_test(0)
		await _wait(5.0)
		await _shot("resgate")
	quit()

func _apply(q: GraphicsSettings.Quality) -> void:
	GraphicsSettings.apply(q, root, main.arena.lighting, main.player.flashlight)

func _clear() -> void:
	main.pending = 0
	for z in main.zombies_node.get_children():
		z.remove_from_group("zombies")
		z.remove_from_group("crawlers")
		z.queue_free()

## A fase com uma horda parada em volta (os de sempre e três rastejando).
func _horde(phase: int) -> void:
	main.start_phase(phase)
	_clear()
	main.zombies_node.process_mode = Node.PROCESS_MODE_PAUSABLE
	main.player.global_position = HERE
	main.auto_aim = AIM
	seed(phase)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var made: Array[Zombie] = []
	for i in 28:
		var at := HERE + Vector3(rng.randf_range(-10.0, 10.0), 0, rng.randf_range(-11.0, 3.0))
		if at.distance_to(HERE) < 3.0:
			at.z -= 4.0
		var z := Zombie.new()
		z.setup_phase(main, main.player, main.campaign.stats())
		z.position = at
		z.rotation.y = atan2(HERE.x - at.x, HERE.z - at.z)
		main.zombies_node.add_child(z)
		made.append(z)
	await _wait(2.0)
	# os três mais longe: rastejando, dá para vê-los soltos da turma
	made.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.position.distance_to(HERE) > b.position.distance_to(HERE))
	for i in 3:
		made[i].explode_damage(1.0e4, Vector3(0, 0, -1))
	await _wait(1.0)
	main.zombies_node.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.show_phase_banner(0.0)
	await _wait(0.5)

func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await process_frame

func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [prefix, shot]))
	print("salvo ", shot, "  chamadas de desenho: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
