extends SceneTree
# Fotos das bocas de túnel: cada uma de dia e de noite com a câmera do jogo e zumbis saindo do chão na frente dela, uma de
# perto, a de cima de uma boca, a arena de cima e a horda chegando pelos túneis.
# Uso: godot --path . -s res://tools/tunel_shots.gd -- <pasta_saida>   (precisa de janela)

const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0
const DAY := 1 # fim de tarde, a hora mais clara
const NIGHT := 6 # a noite fechada
const STAND := 2.6 # onde o soldado para: a esta distância da frente da boca
const SIDE := 1.9 # e um pouco de lado, para não tampar os zumbis
const SETTLE_FRAMES := 120 # 2 s: a câmera anda até o soldado e a névoa e os esporos aparecem
const HORDE_FRAMES := 360 # 6 s de fase
const HORDE_PHASE := 4
const HORDE_SIZE := 30

# onde os zumbis saem, a partir da frente da boca: (para dentro, de lado)
const WALKERS: Array[Vector2] = [Vector2(1.5, -0.9), Vector2(1.1, 0.8)] # já de pé e andando
const RISERS: Array[Vector2] = [Vector2(0.5, -0.4), Vector2(0.7, 1.35), Vector2(0.4, 0.35)] # ainda saindo do chão
const WALKER_FRAMES := 36
const RISER_FRAMES := 14

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	seed(5)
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
	main.hud.visible = false
	for t in ArenaLayout.TUNNELS:
		var id := String(t["id"]).trim_prefix("tunel_")
		await _shot_mouth(t, id + "_dia", DAY)
		await _shot_mouth(t, id + "_noite", NIGHT)
	await _clear_zombies()
	cam = Camera3D.new()
	cam.far = 300.0
	main.world.add_child(cam)
	var north: Dictionary = ArenaLayout.TUNNELS[0]
	for hour in [DAY, NIGHT]:
		var suffix := "dia" if hour == DAY else "noite"
		await _shot_close(north, "perto_" + suffix, hour)
		await _shot_top_mouth(north, "de_cima_" + suffix, hour)
	cam.fov = TOP_FOV
	cam.global_position = Vector3(0, TOP_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	main.arena.lighting.set_hour(DAY)
	main.player.global_position = Vector3.ZERO
	await _frames(12)
	_save("cima")
	main.arena.lighting.set_hour(NIGHT)
	await _frames(12)
	_save("cima_noite")
	main.arena.lighting.set_hour(DAY)
	main.start_phase(HORDE_PHASE) # a horda começa a chegar; a câmera de cima segue olhando
	main.pending = HORDE_SIZE # a fase 1 só solta 2 de começo: aqui entra uma horda de verdade
	main.arena.lighting.set_hour(DAY)
	main.player.global_position = Vector3.ZERO
	await _frames(HORDE_FRAMES)
	_save("horda")
	print("fotos salvas em ", out_dir)
	quit()

func _shot_mouth(t: Dictionary, file_name: String, hour: int) -> void:
	await _clear_zombies()
	main.arena.lighting.set_hour(hour)
	var dir := ArenaLayout.tunnel_dir(t)
	var side := Vector3(dir.z, 0, -dir.x)
	main.player.global_position = ArenaLayout.tunnel_mouth(t) + dir * STAND + side * SIDE
	await _frames(SETTLE_FRAMES)
	_spawn_at(t, WALKERS)
	await _frames(WALKER_FRAMES)
	_spawn_at(t, RISERS)
	await _frames(RISER_FRAMES)
	_save(file_name)

## De perto, na diagonal, para ver os detalhes.
func _shot_close(t: Dictionary, file_name: String, hour: int) -> void:
	main.arena.lighting.set_hour(hour)
	var dir := ArenaLayout.tunnel_dir(t)
	var side := Vector3(dir.z, 0, -dir.x)
	var mid: Vector3 = (t["pos"] as Vector3) + dir * 1.3
	main.player.global_position = mid + dir * 9.0
	cam.fov = 38.0
	cam.global_position = mid + dir * 4.4 + side * 2.4 + Vector3(0, 3.7, 0)
	cam.look_at(mid + Vector3(0, -0.15, 0))
	cam.make_current()
	await _frames(SETTLE_FRAMES)
	_save(file_name)

func _shot_top_mouth(t: Dictionary, file_name: String, hour: int) -> void:
	main.arena.lighting.set_hour(hour)
	var mid: Vector3 = (t["pos"] as Vector3) + ArenaLayout.tunnel_dir(t) * 1.7
	cam.fov = 40.0
	cam.global_position = mid + Vector3(0, 7.0, 0)
	cam.rotation_degrees = Vector3(-90, float(t["rot_y"]), 0)
	cam.make_current()
	await _frames(20)
	_save(file_name)

func _spawn_at(t: Dictionary, spots: Array[Vector2]) -> void:
	var dir := ArenaLayout.tunnel_dir(t)
	var side := Vector3(dir.z, 0, -dir.x)
	for s in spots:
		var z: Zombie = main._make_zombie(ArenaLayout.tunnel_mouth(t) + dir * s.x + side * s.y)
		z.killed.connect(main._on_zombie_killed)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
	await process_frame
	await process_frame

func _save(file_name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))

func _frames(n: int) -> void:
	for i in n:
		await process_frame
