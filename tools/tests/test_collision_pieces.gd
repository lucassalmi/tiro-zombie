extends "res://tools/tests/test_base.gd"
## Colisão do mapa: o desenho de cada peça fica dentro da colisão dela; o soldado, dirigido pelas teclas de verdade
## (andando, no Shift e deslizando), não entra em nenhuma; não fica do lado de fora do muro; não entra nos casulos das
## metralhadoras do helicóptero pousado; e a metade que rasteja não atravessa peça. Rodar com: --fixed-fps 60

const TOLERANCE := 0.12 # quanto o desenho pode passar da colisão (a pá do caminhão passa 0,5 cm; a traseira da caminhonete, 9 cm)
const BODY := 0.35 # raio do soldado
const SLACK := 0.05 # o quanto o motor de física deixa encostar
const RUN_FRAMES := 75 # 1,25 s: andando são 6 m, bem mais que os 2,5 m até a face

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_colisao.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	p = main.player
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.free()
	await _frames(30)
	TestImmortal.set_on(p, true)
	_test_mesh_inside()
	await _test_soldier_stays_out()
	await _test_outside_wall()
	await _test_zombie_inside_wall()
	await _test_crawl_stays_out()
	await _test_crawl_beside_piece()
	await _test_heli_pods()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _place(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p._push = Vector3.ZERO
	p.stamina = 100.0

func _steer(dir: Vector2) -> void:
	for pair in [["move_right", dir.x], ["move_left", -dir.x], ["move_down", dir.y], ["move_up", -dir.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

## Todo desenho de cada peça, na altura do corpo, está dentro das caixas de colisão dela.
func _test_mesh_inside() -> void:
	for o in ArenaLayout.OBSTACLES:
		var body: Node3D = main.arena.get_node(str(o["id"]))
		var shapes: Array[CollisionShape3D] = []
		for c in body.get_children():
			if c is CollisionShape3D:
				shapes.append(c)
		var worst := 0.0
		var points := 0
		for node in body.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			var faces := mi.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var a := faces[i]
				var b := faces[i + 1]
				var c := faces[i + 2]
				for local in [a, b, c, (a + b) / 2.0, (b + c) / 2.0, (a + c) / 2.0]:
					var v: Vector3 = mi.global_transform * local
					if v.y < 0.15 or v.y > 1.8:
						continue
					points += 1
					var best := INF
					for cs in shapes:
						var l := cs.global_transform.affine_inverse() * v
						var s := (cs.shape as BoxShape3D).size
						best = minf(best, Vector2(maxf(absf(l.x) - s.x / 2.0, 0.0), maxf(absf(l.z) - s.z / 2.0, 0.0)).length())
					worst = maxf(worst, best)
		check(points > 100 and worst <= TOLERANCE, "%s: o desenho fica dentro da colisão (passa %.3f m, %d pontos)" % [o["id"], worst, points])

## Corre de 2,5 m de cada face de cada caixa, reto para ela: o centro nunca chega a menos de um raio da caixa.
func _test_soldier_stays_out() -> void:
	for o in ArenaLayout.OBSTACLES:
		var runs := 0
		var deepest := INF # a menor distância do centro do soldado até uma caixa da peça
		var closest := INF
		for part in ArenaLayout.boxes(o):
			var turn := Basis(Vector3.UP, deg_to_rad(part["rot_y"]))
			var size: Vector3 = part["size"]
			for face in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				var half: float = size.x / 2.0 if face.x != 0.0 else size.z / 2.0
				var along := Vector3(face.z, 0, face.x)
				var width: float = size.z if face.x != 0.0 else size.x
				for offset in [-0.3, 0.0, 0.3]:
					var start: Vector3 = (part["pos"] as Vector3) + turn * (face * (half + 2.5) + along * (width * offset))
					if ArenaLayout.is_blocked(start, BODY + 0.1):
						continue
					var toward: Vector3 = -(turn * face)
					for mode in ["andando", "shift", "deslizando"]:
						var d := await _run_at(o, start, Vector2(toward.x, toward.z), mode)
						runs += 1
						deepest = minf(deepest, d)
						closest = minf(closest, _distance_to_piece(o, p.global_position))
		check(runs >= 12 and deepest >= BODY - SLACK, "%s: o soldado não entra (%d corridas, centro a no mínimo %.3f m da caixa)" % [o["id"], runs, deepest])
		check(closest < BODY + 0.1, "%s: e chega a encostar (%.3f m)" % [o["id"], closest])

func _run_at(o: Dictionary, start: Vector3, dir: Vector2, mode: String) -> float:
	_place(start)
	await physics_frame
	_steer(dir)
	if mode != "andando":
		Input.action_press("sprint")
	var nearest := INF
	for f in RUN_FRAMES:
		if mode == "deslizando" and f == 8:
			Input.action_press("slide")
		await physics_frame
		nearest = minf(nearest, _distance_to_piece(o, p.global_position))
	Input.action_release("slide")
	Input.action_release("sprint")
	_steer(Vector2.ZERO)
	return nearest

func _distance_to_piece(o: Dictionary, at: Vector3) -> float:
	var best := INF
	for part in ArenaLayout.boxes(o):
		var d := Vector2(at.x - part["pos"].x, at.z - part["pos"].z).rotated(deg_to_rad(part["rot_y"]))
		var s: Vector3 = part["size"]
		var out := Vector2(absf(d.x) - s.x / 2.0, absf(d.y) - s.z / 2.0)
		var dist := Vector2(maxf(out.x, 0.0), maxf(out.y, 0.0)).length() + minf(maxf(out.x, out.y), 0.0)
		best = minf(best, dist)
	return best

## Espremido pela horda numa quina, o soldado podia atravessar o muro e ficar fora do mapa: agora volta.
func _test_outside_wall() -> void:
	var lim := ArenaLayout.HALF_SIZE - BODY
	for at in [Vector3(29.8, 0, 28.3), Vector3(-29.0, 0, 4.0), Vector3(10.0, 0, -28.5)]:
		_place(at)
		await _frames(2)
		var q := p.global_position
		check(absf(q.x) <= lim + 0.01 and absf(q.z) <= lim + 0.01, "posto em %s, fora do muro, o soldado volta para dentro (%s)" % [str(at), str(q.snappedf(0.01))])

## A granada deixa a metade rastejando atrás de cada peça, com o soldado do outro lado: o quadril não entra nela.
func _test_crawl_stays_out() -> void:
	for o in ArenaLayout.OBSTACLES:
		var part: Dictionary = ArenaLayout.boxes(o)[0]
		var size: Vector3 = part["size"]
		var turn := Basis(Vector3.UP, deg_to_rad(part["rot_y"]))
		var normal: Vector3 = turn * (Vector3.RIGHT if size.x < size.z else Vector3.BACK)
		var thick := minf(size.x, size.z)
		var center: Vector3 = part["pos"]
		var soldier := center + normal * (thick / 2.0 + 1.0)
		_place(soldier)
		var z: Zombie = main._make_zombie(center - normal * (thick / 2.0 + 0.5))
		var guard := 0
		while z.state == "rise" and guard < 600:
			_place(soldier)
			await physics_frame
			guard += 1
		z.global_position = center - normal * (thick / 2.0 + 1.0)
		z.explode_damage(z.hp + 1.0, -normal * 2.0)
		var inside := 0
		var frames := 0
		while is_instance_valid(z) and z.state == "crawl" and frames < 170:
			_place(soldier)
			await physics_frame
			frames += 1
			if is_instance_valid(z):
				var head := z.global_position + (soldier - z.global_position).normalized() * 0.6
				inside += int(ArenaLayout.in_footprint(o, z.global_position, 0.0) or ArenaLayout.in_footprint(o, head, 0.0))
		check(frames > 60 and inside == 0, "%s: nem o quadril nem a cabeça da metade rastejando entram na peça (%d de %d quadros dentro)" % [o["id"], inside, frames])
		if is_instance_valid(z):
			z.free()

## Empurrado pela horda contra a quina, o infectado ia parar do lado de fora do muro e ficava lá para sempre.
func _test_zombie_inside_wall() -> void:
	var lim := ArenaLayout.HALF_SIZE - Zombie.BODY_RADIUS + 0.01
	for at: Vector3 in [Vector3(27.95, 0, 27.95), Vector3(-27.95, 0, 4), Vector3(10, 0, -27.95)]:
		_place(Vector3.ZERO)
		var z: Zombie = main._make_zombie(Vector3(at.x * 0.9, 0, at.z * 0.9))
		z.state = "walk"
		z.global_position = at
		var worst := 0.0
		for f in 20:
			z._knock = at.normalized() * 12.0
			await physics_frame
			worst = maxf(worst, maxf(absf(z.global_position.x), absf(z.global_position.z)) if f > 0 else 0.0)
		check(worst <= lim, "infectado empurrado contra o muro em %s não passa da face (%.2f)" % [str(at), worst])
		z.free()

## Morto rente a uma peça, com o soldado do lado aberto, ele rasteja: não fica congelado.
func _test_crawl_beside_piece() -> void:
	for o in ArenaLayout.OBSTACLES:
		var part: Dictionary = ArenaLayout.boxes(o)[0]
		var size: Vector3 = part["size"]
		var normal: Vector3 = Basis(Vector3.UP, deg_to_rad(part["rot_y"])) * (Vector3.RIGHT if size.x < size.z else Vector3.BACK)
		var start: Vector3 = (part["pos"] as Vector3) + normal * (minf(size.x, size.z) / 2.0 + 0.1)
		var soldier := start + normal * 2.5
		_place(soldier)
		var z: Zombie = main._make_zombie(start)
		z.state = "crawl"
		z._t = 0.0
		z.global_position = start
		for f in 90:
			_place(soldier)
			await physics_frame
		check(z.global_position.distance_to(start) > 0.5, "%s: rente à peça, a metade rasteja para o lado aberto (%.2f m)" % [o["id"], z.global_position.distance_to(start)])
		z.free()

## Os casulos das metralhadoras passam 74 cm da cabine: o soldado para neles, e a porta continua ao alcance.
func _test_heli_pods() -> void:
	var heli := Helicopter.new()
	main.world.add_child(heli)
	heli.build()
	heli.global_transform = Transform3D.IDENTITY
	heli.set_hull(true)
	await _frames(2)
	for side in [-1.0, 1.0]:
		for at_z in [0.2, 0.8, 1.2]:
			_place(Vector3(side * 5.0, 0, at_z))
			await physics_frame
			_steer(Vector2(-side, 0))
			await _frames(RUN_FRAMES)
			_steer(Vector2.ZERO)
			var x := absf(p.global_position.x)
			check(x >= 2.24 + BODY - SLACK, "helicóptero, lado %d, z %.1f: o soldado para antes do casulo (x %.2f)" % [int(side), at_z, x])
	var door := heli.door_point()
	_place(door + Vector3(3.0, 0, 2.0))
	await physics_frame
	for f in 120:
		var to := door - p.global_position
		_steer(Vector2(to.x, to.z).normalized())
		await physics_frame
	_steer(Vector2.ZERO)
	var left := Vector2(p.global_position.x - door.x, p.global_position.z - door.z).length()
	check(left < RescueRules.REACH * 0.5, "e chega na porta (a %.2f m)" % left)
	heli.free()
