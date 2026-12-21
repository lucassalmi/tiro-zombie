extends "res://tools/tests/test_base.gd"
## A cena da rodovia usa o cenário real, inclusive para os testes de colisão.

var game: Main
var player: Player
var camera: ShoulderCamera

func _initialize() -> void:
	await process_frame
	game = load("res://scenes/rodovia.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	player = game.player
	camera = player.shoulder
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.died.disconnect(game._on_player_died)
	game.waves.break_left = 1000.0
	seed(7413)
	check(game.highway_mode and game.arena is HighwayArena, "carrega só a rodovia")
	check(not game.needs_menu() and not game.should_play_intro(), "entra direto na partida")
	check(camera == game.cam and camera.current, "câmera sobre o ombro ativa")
	check(game._play_mouse_mode() == Input.MOUSE_MODE_CAPTURED, "mouse relativo durante o jogo")
	for i in 100:
		if game.arena.navigation.is_ready():
			break
		OS.delay_msec(1)
		await physics_frame
	check(game.arena.navigation.is_ready(), "rotas disponíveis")
	_check_night()
	await _check_camera()
	await _check_movement()
	await _check_combat()
	game.queue_free()
	await process_frame
	finish()

func _check_night() -> void:
	var lighting := game.arena.find_children("*", "WorldEnvironment", true, false)
	check(lighting.size() == 1, "a rodovia monta um único ambiente")
	if lighting.is_empty():
		return
	var env := (lighting[0] as WorldEnvironment).environment
	check(env.sky != null and env.sky.sky_material is ShaderMaterial and env.fog_enabled, "céu de tempestade e névoa")
	var lens := game.arena.find_child("Lente", true, false) as ColorRect
	check(lens != null and lens.get_canvas() != game.hud.get_canvas(), "efeito ótico separado do HUD")
	check(lens != null and lens.mouse_filter == Control.MOUSE_FILTER_IGNORE, "efeito não consome o mouse")
	check((player.flashlight.light_cull_mask & Player.PLAYER_RENDER_LAYER) == 0, "facho ignora o rifle")
	check((player.flashlight.light_cull_mask & ZombieLook.RENDER_LAYER) != 0, "facho ilumina os infectados")

func _place(at: Vector3, yaw := 0.0, pitch := -5.0) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	camera.yaw = deg_to_rad(yaw)
	camera.pitch = deg_to_rad(pitch)
	camera.extension = ShoulderCamera.ARM.length()
	for i in 6:
		await physics_frame

func _check_camera() -> void:
	camera.turn(Vector2(150, 10000))
	check(camera.yaw < 0 and camera.pitch == ShoulderCamera.MIN_PITCH, "mouse para direita e para baixo")
	camera.turn(Vector2(0, -20000))
	check(camera.pitch == ShoulderCamera.MAX_PITCH, "limita inclinação para cima")
	var space := player.get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.14
	var lens := PhysicsShapeQueryParameters3D.new()
	lens.shape = sphere
	lens.collision_mask = 1
	var map := game.arena.navigation.get_navigation_map()
	var samples := [
		HighwayArena.START, Vector3(-20.5,0,106), Vector3(-21,0,95),
		Vector3(-10.75,0.08,28), Vector3(10.48,0.08,35), Vector3.ZERO,
		Vector3(-10,0,85), Vector3(-7,-8,32), Vector3(3,-8,-3.6),
		Vector3(-4,-8,-42), Vector3(9,-8,46), Vector3(59,-4,76),
		Vector3(106,-7.57,61), Vector3(152,-8,-27), Vector3(-173,-8,10), Vector3(0,0,124),
	]
	for sample in samples:
		var point := NavigationServer3D.map_get_closest_point(map, sample)
		var floor_hit := HighwayArena.ground_below(player, point)
		check(not floor_hit.is_empty(), "piso encontrado em " + str(sample))
		if floor_hit.is_empty():
			continue
		var location: Vector3 = sample if absf(sample.x) > 10.4 and absf(sample.x) < 11 else floor_hit.position
		await _place(location)
		var pivot := player.position + Vector3.UP * 1.48
		var blocked := 0
		for angle in range(0, 360, 5):
			camera.yaw = deg_to_rad(angle)
			for pitch in [-65, -36, -5, 16, 32, 52]:
				camera.pitch = deg_to_rad(pitch)
				camera.extension = ShoulderCamera.ARM.length()
				camera.follow(player, 0.0, 0.0)
				lens.transform = camera.global_transform
				var ray := PhysicsRayQueryParameters3D.create(pivot, camera.position, 1)
				if space.intersect_shape(lens, 1) or space.intersect_ray(ray):
					blocked += 1
		check(blocked == 0, "%d ângulos com a lente bloqueada em %s" % [blocked, location])
		var spawn := game._pick_spawn_point()
		check(spawn.is_finite() and spawn.distance_to(player.position) >= 15.0, "infectado nasce afastado e na pista")
		var route := NavigationServer3D.map_get_path(map, player.position, spawn, true)
		check(not route.is_empty() and route[-1].distance_to(spawn) < 1.0, "caminho até o infectado")
		var drop := game._drop_spot()
		check(drop.distance_to(player.position) < 5.0 and absf(drop.y - player.position.y) < 1.0, "item no mesmo piso")
	await _place(Vector3(10.46,0.09,23), 90)
	check(camera.extension < 0.5 and not player.rig.visible, "retrai sem enxergar por dentro do soldado")
	camera.yaw = -PI / 2
	await physics_frame
	check(camera.extension < 1.0, "retorno gradual")
	for i in 45:
		await physics_frame
	check(camera.extension > 3.0 and player.rig.visible, "solta o ombro quando há espaço")

func _walk(frames: int) -> void:
	Input.action_press("move_up")
	for i in frames:
		await physics_frame
	Input.action_release("move_up")

func _check_movement() -> void:
	await _place(Vector3(15,0,116), 90)
	await _walk(110)
	check(player.position.x < 9 and player.position.y >= -0.01, "W segue a câmera e sobe a guia")
	await _place(Vector3(30,-0.9,77), -90)
	await _walk(140)
	check(player.position.x > 39 and player.position.y < -1.5, "desce a rampa")
	await _place(Vector3(7,0,30), -90)
	await _walk(95)
	check(player.position.x > 9.5 and player.position.x < 10.7, "não atravessa a grade")
	await _place(Vector3(-172,-7.95,11), 90)
	await _walk(65)
	check(player.position.x > HighwayEnds.WEST, "bloqueio impede sair da rodovia")
	var upper := Vector3(0,0,-17)
	var lower := Vector3(0,-8,-17)
	check(not HighwayArena.clear_path(player, upper, lower), "piso do viaduto bloqueia a visão")
	var path := NavigationServer3D.map_get_path(game.arena.navigation.get_navigation_map(), upper, lower, true)
	check(not path.is_empty() and path[-1].distance_to(lower) < 1.0, "rampas ligam os dois níveis")

func _target(at: Vector3, kind: Zombie.Kind) -> Zombie:
	var z := Zombie.new()
	z.setup(game, player, 0, kind)
	z.position = at
	game.zombies_node.add_child(z)
	z.state = "chase"
	z.model.position.y = 0
	z.collision_layer = 4
	z.set_physics_process(false)
	return z

func _check_combat() -> void:
	await _place(Vector3(0,0.1,24), 0, -9)
	var dog := _target(Vector3(0.67,0,16), Zombie.Kind.DOG)
	await physics_frame
	await physics_frame
	check(player.aim_point.distance_to(dog.position) < 1.0, "centro da tela encontra o cachorro")
	player._shoot()
	check(dog.hp < 65 and not player.crouching, "mira vertical acerta cachorro de pé")
	dog.queue_free()
	await _place(Vector3(9,0.05,24), -90, -4)
	var behind := _target(Vector3(15,0,24), Zombie.Kind.ROMERO)
	await physics_frame
	player.aim_point = behind.position + Vector3.UP
	player._shoot()
	check(behind.hp == 100, "disparo não passa pela mureta")
	behind.queue_free()
	await _place(Vector3(0,-7.9,20))
	var hunter := _target(Vector3(0,-8,12), Zombie.Kind.DOG)
	hunter.set_physics_process(true)
	for i in 135:
		await physics_frame
	check(hunter.position.y < -7.8 and hunter.position.distance_to(player.position) < 2.0, "persegue por baixo da ponte")
	check(player.health < player.max_health, "ataque na pista de baixo")
	hunter.queue_free()
	await _place(HighwayArena.START)
	game._start_wave()
	for i in 80:
		await physics_frame
	check(game.alive_count() >= 1 and game.waves.number == 1, "primeira onda na rodovia")
