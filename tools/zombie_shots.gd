extends SceneTree
# Prints dos 4 zumbis na hora de uma fase: de perto, o rosto do magro, andando e rastejando.
# Uso: godot --path . -s res://tools/zombie_shots.gd -- <pasta_saida> <fase> [dedos]   (precisa de janela)
# "dedos": os 4 modelos em Walk, Run, Punch e Death, de perto e na câmera do jogo (para comparar as mãos)

var out_dir := "user://"
var phase := 2
var main: Node

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join("%s_%d.png" % [name, phase]))
	print("salvo ", name)

## Espera em tempo de jogo, com o soldado sempre de vida cheia.
func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		main.player.health = main.player.max_health
		await physics_frame

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _zombie(look: String, pos: Vector3) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = look == ZombieLook.RUNNER_MODEL
	z.look = look
	z.speed = 3.6 if z.runner else 1.8
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		phase = int(args[1])
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.arena.lighting.set_hour(phase)
	main.player.global_position = Vector3.ZERO
	main.player.health = main.player.max_health
	main.hud.visible = false
	if args.size() > 2 and args[2] == "dedos":
		await _fingers()
		quit()
		return

	# 1) perto: os 4 modelos lado a lado, parados, com luz própria
	var base := Vector3(0, 0, -20)
	var holder := Node3D.new()
	main.world.add_child(holder)
	var light := OmniLight3D.new()
	light.omni_range = 14.0
	light.light_energy = 2.0
	light.light_cull_mask = 0xFFFFF
	holder.add_child(light)
	light.global_position = base + Vector3(0, 4, 5)
	var names: Array = ZombieLook.MODELS.keys()
	var magro: Node3D
	for i in names.size():
		var look := ZombieLook.build(names[i])
		holder.add_child(look)
		look.global_position = base + Vector3((i - 1.5) * 1.5, 0, 0)
		var ap := look.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		ap.play(ZombieLook.anim_name("Idle"))
		ap.seek(1.0, true)
		if names[i] == ZombieLook.RUNNER_MODEL:
			magro = look
			ZombieEyeBeam.set_on(look, true)
	var cam := Camera3D.new()
	cam.fov = 40.0
	main.world.add_child(cam)
	cam.global_position = base + Vector3(0, 1.5, 7.0)
	cam.look_at(base + Vector3(0, 0.95, 0))
	cam.make_current()
	await _frames(10)
	_shot("perto")

	# 2) olhos: o rosto do magro, de três quartos (de frente o feixe aponta para a lente e some)
	# o nó do feixe segue a cabeça já levantada (ler o osso daria a pose sem o ajuste)
	var head := (magro.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D).global_position
	var eyes := head + Vector3(0, 0.12, 0.08)
	cam.near = 0.05
	cam.fov = 30.0
	cam.global_position = eyes + Vector3(0.45, 0.02, 0.66)
	cam.look_at(eyes)
	await _frames(10)
	_shot("olhos")
	holder.queue_free()
	cam.queue_free()
	main.cam.make_current()

	# 3) andando: 2 magros correndo e um de cada um dos outros, vindo para o soldado
	main.auto_aim = Vector3(0, 1.35, -10)
	var looks := ["magro", "homem", "mulher", "hazmat", "magro"]
	var horde: Array[Zombie] = []
	for i in looks.size():
		horde.append(_zombie(looks[i], Vector3((i - 2) * 2.2, 0, -7.0 - (i % 2) * 1.5)))
	await _wait(0.8 + 1.0)
	_shot("andando")
	for z in horde:
		z.queue_free()
	await _wait(0.5)

	# 4) rastejando: um de cada modelo, morto por granada
	var crowd: Array[Zombie] = []
	for i in names.size():
		crowd.append(_zombie(names[i], Vector3((i - 1.5) * 2.0, 0, -5.0)))
	await _wait(1.0)
	for z in crowd:
		z.explode_damage(9999.0, Vector3(0, 0, -1))
	await _wait(1.0)
	_shot("rastejando")
	quit()

## Os 4 modelos lado a lado, parados no mesmo instante de cada animação: de perto (mãos) e na câmera do jogo.
func _fingers() -> void:
	const BASE := Vector3(0, 0, -20)
	const AT := {"Walk": 0.3, "Run": 0.3, "Punch": 0.45, "Death": 0.95}
	var holder := Node3D.new()
	main.world.add_child(holder)
	var light := OmniLight3D.new()
	light.omni_range = 16.0
	light.light_energy = 2.0
	holder.add_child(light)
	light.global_position = BASE + Vector3(0, 4, 4)
	var names: Array = ZombieLook.MODELS.keys()
	var players: Array[AnimationPlayer] = []
	for i in names.size():
		var look := ZombieLook.build(names[i])
		holder.add_child(look)
		look.global_position = BASE + Vector3((i - 1.5) * 1.5, 0, 0)
		players.append(look.find_children("*", "AnimationPlayer", true, false)[0])
	var cam := Camera3D.new()
	main.world.add_child(cam)
	for anim_id: String in AT:
		for ap in players:
			ap.play(ZombieLook.anim_name(anim_id), 0.0)
			ap.seek(ap.current_animation_length * AT[anim_id], true)
			ap.pause()
		cam.make_current()
		cam.fov = 30.0
		cam.global_position = BASE + Vector3(0, 1.5, 9.0)
		cam.look_at(BASE + Vector3(0, 0.9, 0))
		await _frames(10)
		_shot("dedos_perto_" + anim_id)
		cam.fov = 40.0
		cam.global_position = BASE + main.CAM_OFFSET
		cam.look_at(BASE)
		await _frames(10)
		_shot("dedos_jogo_" + anim_id)
