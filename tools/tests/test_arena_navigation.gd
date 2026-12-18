extends "res://tools/tests/test_base.gd"
## Testa o mapa de navegação e os zumbis contornando obstáculos.
## Rodar com: --fixed-fps 60  (para o tempo andar rápido).

var main: Node

## Uma peça alta do tamanho de um carro (raio perto de 3 m), para o zumbi ter o que contornar
## sem precisar dar uma volta enorme.
const RAIO_ALVO := 3.0

func _peca_alta() -> Dictionary:
	var melhor := {}
	var melhor_erro := 1e9
	for o in ArenaLayout.obstacles():
		if o["colisao"] != "alta":
			continue
		var p: Vector3 = o["pos"]
		# longe do muro, para caber o teste dos dois lados
		if maxf(absf(p.x), absf(p.z)) > 18.0:
			continue
		var erro := absf(ArenaLayout.footprint_radius(o) - RAIO_ALVO)
		if erro < melhor_erro:
			melhor_erro = erro
			melhor = o
	return melhor

func _make_zombie(pos: Vector3, speed := 1.5) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.speed = speed
	z.runner = false
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _keep_alive() -> void:
	main.player.health = main.player.max_health

## Solta 30 zumbis perto de spawn_center, com o soldado em soldier_pos, e conta quantos chegam a 3 m em 15 s.
func _run_crowd(soldier_pos: Vector3, spawn_center: Vector3) -> int:
	main.player.global_position = soldier_pos
	var crowd: Array[Zombie] = []
	for i in 30:
		crowd.append(_make_zombie(spawn_center + Vector3(randf_range(-2.0, 2.0), 0, -randf_range(0.0, 4.0)), randf_range(1.5, 2.2)))
	for i in 900:
		_keep_alive()
		await physics_frame
	var near := 0
	for z in crowd:
		if is_instance_valid(z) and z.global_position.distance_to(main.player.global_position) <= 3.0:
			near += 1
		if is_instance_valid(z):
			z.queue_free()
	await physics_frame
	return near

func _horizontal(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized()

func _initialize() -> void:
	await process_frame
	Main.map_chosen = true # sem tela de escolha nos reinícios do teste
	Main.intro_done = true
	ArenaLayout.use("base")
	current_scene = null
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	current_scene = main
	main.waves.break_left = 999.0 # sem onda: o teste solta os zumbis na mão
	var car: Dictionary = _peca_alta()
	var car_pos: Vector3 = car["pos"]

	# Foco 2 (antes): servidor de navegação ainda não sincronizou -> reta, sem erro
	main.player.global_position = Vector3(car_pos.x, 0, car_pos.z + 8)
	var early := _make_zombie(Vector3(car_pos.x, 0, car_pos.z - 6))
	var straight := _horizontal(main.player.global_position - early.global_position)
	var d0: Vector3 = early.chase_direction(main.player.global_position)
	check(d0.angle_to(straight) < deg_to_rad(2.0), "antes do mapa ficar pronto: anda reto (%.1f°)" % rad_to_deg(d0.angle_to(straight)))
	check(not main.arena.navigation.is_ready(), "mapa ainda não pronto antes do primeiro frame de física")

	var nav: ArenaNavigation = main.arena.navigation
	var waited := 0
	while not nav.is_ready() and waited < 60:
		await physics_frame
		waited += 1
	check(waited < 60, "o mapa fica pronto em poucos frames (%d)" % waited)
	check(nav.is_ready(), "mapa pronto depois de alguns frames")
	check(nav.navigation_mesh.get_polygon_count() > 0, "o mapa tem polígonos (%d)" % nav.navigation_mesh.get_polygon_count())

	# caminho de um lado do carro ao outro contorna
	var map: RID = nav.get_navigation_map()
	var a := Vector3(car_pos.x, 0, car_pos.z - 6)
	var b := Vector3(car_pos.x, 0, car_pos.z + 6)
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, a, b, true)
	var plen := 0.0
	for i in range(1, path.size()):
		plen += path[i - 1].distance_to(path[i])
	check(plen > a.distance_to(b) + 0.5, "caminho contorna o carro (%.1f m contra %.1f m reto)" % [plen, a.distance_to(b)])
	var inside := 0
	for pt in path:
		if ArenaLayout.is_blocked(pt, 0.0):
			inside += 1
	check(inside == 0, "nenhum ponto do caminho dentro do carro")

	# Foco 2 (depois): agora contorna
	var d1: Vector3 = Vector3.ZERO
	for i in 25:
		await physics_frame
		d1 = early.chase_direction(main.player.global_position)
	var straight1 := _horizontal(main.player.global_position - early.global_position)
	check(d1.angle_to(straight1) > deg_to_rad(5.0), "com o mapa pronto, o zumbi atrás do carro desvia (%.1f°)" % rad_to_deg(d1.angle_to(straight1)))
	early.queue_free()

	# horda como hoje: campo aberto = reta
	main.player.global_position = Vector3(-12, 0, 12)
	var open := _make_zombie(Vector3(-20, 0, 20))
	await physics_frame
	await physics_frame
	var d2: Vector3 = open.chase_direction(main.player.global_position)
	var straight2 := _horizontal(main.player.global_position - open.global_position)
	check(d2.angle_to(straight2) < deg_to_rad(2.0), "campo aberto: direção igual à reta (%.1f°)" % rad_to_deg(d2.angle_to(straight2)))
	open.queue_free()

	# Foco 1: soldado colado na lateral do carro, zumbi do outro lado
	var theta: float = car["rot_y"]
	var side := Vector2(0, 1.0 + 0.4).rotated(-deg_to_rad(theta))
	var far := Vector2(0, -(1.0 + 4.0)).rotated(-deg_to_rad(theta))
	main.player.global_position = Vector3(car_pos.x + side.x, 0, car_pos.z + side.y)
	var z1 := _make_zombie(Vector3(car_pos.x + far.x, 0, car_pos.z + far.y))
	var arrived := false
	for i in 600:
		_keep_alive()
		await physics_frame
		if z1.state != "rise" and z1.global_position.distance_to(main.player.global_position) <= Zombie.ATTACK_RANGE:
			arrived = true
			break
	check(arrived, "soldado colado no carro: o zumbi do outro lado chega e ataca")
	z1.queue_free()

	# amontoamento: 30 zumbis atrás do carro, comparado com a mesma horda em campo aberto.
	# (Em campo aberto nem todos cabem no círculo de 3 m em volta do soldado, então o controle é a régua.)
	var open_near := await _run_crowd(Vector3(-12, 0, 19), Vector3(-12, 0, 5))
	var car_near := await _run_crowd(Vector3(car_pos.x, 0, car_pos.z + 7), Vector3(car_pos.x, 0, car_pos.z - 5.5))
	var need := maxi(4, int(0.4 * open_near))
	check(car_near >= need, "horda atrás do carro: %d chegam a 3 m do soldado em 15 s (campo aberto: %d; mínimo %d)" % [car_near, open_near, need])

	# Foco 4: reiniciar a cena duas vezes
	for n in 2:
		get_root().get_tree().reload_current_scene()
		for i in 6:
			await physics_frame
		var m2 := current_scene
		check(m2 != null and m2.get("arena") != null, "reinício %d: cena nova com arena" % (n + 1))
		if m2 != null:
			m2.waves.break_left = 999.0
		if m2 != null and m2.get("arena") != null:
			var nv: ArenaNavigation = m2.arena.navigation
			check(nv.is_ready() and nv.navigation_mesh.get_polygon_count() > 0, "reinício %d: mapa de navegação pronto com polígonos" % (n + 1))

	if current_scene:
		current_scene.queue_free()
	await process_frame
	finish()
