extends SceneTree
# Fotos das bocas de túnel: cada uma de dia e de noite com a câmera do jogo, a arena de cima e a horda chegando pelos túneis.
# Uso: godot --path . --rendering-driver d3d12 -s res://tools/tunel_shots.gd -- <pasta_saida>   (precisa de janela)

const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0
const DAY := 1 # fim de tarde, a hora mais clara
const NIGHT := 6 # a noite fechada
const STAND := 2.5 # onde o soldado para: a esta distância da frente da boca
const SETTLE_FRAMES := 120 # 2 s: a câmera anda até o soldado e a névoa e os esporos aparecem
const HORDE_FRAMES := 360 # 6 s de fase
const HORDE_PHASE := 4
const HORDE_SIZE := 30

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos_tuneis.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	TestImmortal.set_on(main.player, true)
	for i in 60:
		await process_frame
	for t in ArenaLayout.TUNNELS:
		var id := String(t["id"]).trim_prefix("tunel_")
		await _shot_mouth(t, id + "_dia", DAY)
		await _shot_mouth(t, id + "_noite", NIGHT)
	cam = Camera3D.new()
	cam.fov = TOP_FOV
	cam.far = 300.0
	main.world.add_child(cam)
	cam.global_position = Vector3(0, TOP_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	main.hud.visible = false
	main.arena.lighting.set_hour(DAY)
	main.player.global_position = Vector3.ZERO
	await _frames(12)
	root.get_texture().get_image().save_png(out_dir.path_join("cima.png"))
	main.arena.lighting.set_hour(NIGHT)
	await _frames(12)
	root.get_texture().get_image().save_png(out_dir.path_join("cima_noite.png"))
	main.arena.lighting.set_hour(DAY)
	main.start_phase(HORDE_PHASE) # a horda começa a chegar; a câmera de cima segue olhando
	main.pending = HORDE_SIZE # a fase 1 só solta 2 de começo: aqui entra uma horda de verdade
	main.arena.lighting.set_hour(DAY)
	main.player.global_position = Vector3.ZERO
	await _frames(HORDE_FRAMES)
	root.get_texture().get_image().save_png(out_dir.path_join("horda.png"))
	print("fotos salvas em ", out_dir)
	quit()

func _shot_mouth(t: Dictionary, file_name: String, hour: int) -> void:
	main.arena.lighting.set_hour(hour)
	main.player.global_position = ArenaLayout.tunnel_mouth(t) + ArenaLayout.tunnel_dir(t) * STAND
	await _frames(SETTLE_FRAMES)
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))

func _frames(n: int) -> void:
	for i in n:
		await process_frame
