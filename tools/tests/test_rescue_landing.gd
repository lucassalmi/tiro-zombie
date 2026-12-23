extends "res://tools/tests/test_base.gd"
## O helicóptero do resgate na partida: a chegada, os tiros, o vento, o pouso sem esmagar ninguém, a cauda, a porta
## e a passagem para a cena final.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0

var main: Node
var p: Player
var rescue: Rescue

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_resgate_pouso.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(5)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Um infectado parado (sem física: nem anda, nem ataca), já fora do chão.
func _frozen_at(pos: Vector3) -> Zombie:
	var z: Zombie = main._make_zombie(pos)
	z.global_position = pos
	z.state = "chase"
	z.set_physics_process(false)
	return z

func _begin(corner: int, immortal := true) -> void:
	_clear_zombies()
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("move_up")
	Input.action_release("move_down")
	main.start_rescue_test(corner)
	main.pending = 0
	_clear_zombies()
	TestImmortal.set_on(p, immortal)
	p.controls_locked = false
	rescue = main.rescue
	await _frames(2)

func _rest(corner: int) -> Transform3D:
	return ArenaLayout.heli_rest(corner)

func _left(t: float) -> void:
	main.campaign.rescue_left = t

func _local(rest: Transform3D, w: Vector3) -> Vector3:
	return rest.affine_inverse() * w

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900) # sem janela a tela é um quadradinho: o "está na tela" precisa do formato de verdade
	await _new_main()
	await _test_arrival()
	await _test_shots()
	await _test_landing()
	await _test_tail()
	await _test_wind()
	await _test_under()
	_test_exit_inside_arena()
	await _test_door()
	await _test_hand_over()
	await _test_corners()
	finish()

func _test_arrival() -> void:
	await _begin(0)
	var heli := rescue.heli
	_left(25.0)
	await _frames(3)
	check(not heli.visible, "com 25 s o helicóptero está escondido")
	check(not heli.loop_3d.playing, "e sem som")
	_left(20.0)
	await _frames(2)
	var rest := _rest(0)
	var far := Vector2(heli.global_position.x - rest.origin.x, heli.global_position.z - rest.origin.z).length()
	check(heli.visible and far > 100.0, "com 20 s aparece longe do mastro (%.0f m)" % far)
	check(heli.loop_3d is AudioStreamPlayer3D and heli.loop_3d.playing, "o som é dele e tem posição")

func _ring(center: Vector3, n: int, r: float) -> Array[Zombie]:
	var out: Array[Zombie] = []
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(_frozen_at(center + Vector3(cos(a), 0, sin(a)) * r))
	return out

func _count_shots(frames: int) -> int:
	var count := [0]
	var cb := func(_z: Zombie) -> void: count[0] += 1
	rescue.gunner.shot.connect(cb)
	await _frames(frames)
	rescue.gunner.shot.disconnect(cb)
	return count[0]

func _test_shots() -> void:
	for k in 3:
		var spot := (k + 1) % 4 # os 3 cantos que não são o do pouso (o 0)
		await _begin(0)
		var at: Vector3 = ArenaLayout.HELI_CORNERS[spot]["mast"] * 0.55
		p.global_position = at
		_ring(at, 8, 4.0)
		await _frames(3)
		_left(14.0)
		var n14 := await _count_shots(90)
		_ring(at, 8, 4.5)
		_left(10.0)
		var n10 := await _count_shots(90)
		_ring(at, 8, 4.2)
		_left(3.0)
		await _frames(2)
		var n3 := await _count_shots(60)
		check(n14 > 0, "soldado perto do canto %d, com 14 s: o atirador atira (%d)" % [spot, n14])
		check(n10 > 0, "soldado perto do canto %d, com 10 s: o atirador atira (%d)" % [spot, n10])
		check(n3 == 0, "soldado perto do canto %d, com 3 s: ele não atira (%d)" % [spot, n3])

## Espera o caminho refeito ficar pronto (máximo `limit` quadros).
func _wait_nav(limit := 900) -> void:
	var n := 0
	while not main.arena.navigation.is_ready() and n < limit:
		await process_frame
		n += 1

func _test_landing() -> void:
	await _begin(0)
	var rest := _rest(0)
	p.global_position = Vector3.ZERO
	_left(0.0)
	await _frames(3)
	var camp: Campaign = main.campaign
	var heli := rescue.heli
	check(camp.landed, "em 0 s o helicóptero pousa")
	check(heli.global_position.distance_to(rest.origin) < 0.001 and heli.global_basis.is_equal_approx(rest.basis), "pousado em `rest` (a menos de 1 mm)")
	check(rescue.smoke.emitting and rescue.smoke.visible, "a fumaça está soltando")
	check(heli.hull_body.collision_layer == 1 and heli.tail_body.collision_layer == 1, "os dois bloqueios estão ligados")
	check(ArenaLayout.is_blocked(rest.origin, 0.0), "o mastro está bloqueado no ArenaLayout")
	await _wait_nav()
	check(main.arena.navigation.is_ready(), "o caminho refeito ficou pronto")
	# um infectado do outro lado do helicóptero vai até o soldado contornando o casco
	var out := rest.basis * Vector3.RIGHT
	var soldier_at := heli.door_point() + out * 7.0
	p.global_position = Vector3(soldier_at.x, 0, soldier_at.z)
	var behind := _rest(0) * Vector3(-5.0, 0, 2.0)
	rescue.gunner.set_process(false) # o atirador da porta matava o zumbi lento no meio do caminho
	var z: Zombie = main._make_zombie(behind)
	z.global_position = behind
	var inside := 0
	var closest := INF
	for i in 900:
		await process_frame
		if not is_instance_valid(z):
			break
		var l := _local(rest, z.global_position)
		if ArenaLayout.HELI_FOOTPRINT.grow(-0.1).has_point(Vector2(l.x, l.z)):
			inside += 1
		closest = minf(closest, z.global_position.distance_to(p.global_position))
	check(inside == 0, "o infectado nunca entra na pegada (%d quadros dentro)" % inside)
	check(closest < 2.2, "e chega até o soldado contornando o helicóptero (%.1f m)" % closest)
	rescue.gunner.set_process(true)

func _press_toward(dir: Vector3) -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	if dir.x < -0.3:
		Input.action_press("move_left")
	elif dir.x > 0.3:
		Input.action_press("move_right")
	if dir.z < -0.3:
		Input.action_press("move_up")
	elif dir.z > 0.3:
		Input.action_press("move_down")

func _release_keys() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _test_tail() -> void:
	await _begin(0)
	var rest := _rest(0)
	_left(0.0)
	await _frames(3)
	var start: Vector3 = rest * Vector3(6.0, 0, 5.0) # ao lado da cauda, entre o mastro e a ponta
	p.global_position = Vector3(start.x, 0, start.z)
	var dir := (rest.basis * Vector3.LEFT)
	dir.y = 0.0
	_press_toward(dir.normalized())
	var worst := INF
	for i in 300:
		await process_frame
		var l := _local(rest, p.global_position)
		worst = minf(worst, absf(l.x))
	_release_keys()
	var end := _local(rest, p.global_position)
	check(worst > Helicopter.TAIL_SIZE.x * 0.5 - 0.05, "andando reto contra a cauda, o soldado para nela (chegou a %.2f m do eixo)" % worst)
	check(end.x > 0.0 and end.z > 2.5, "e fica do lado em que estava (%s)" % str(end))

func _test_wind() -> void:
	await _begin(0)
	var rest := _rest(0)
	var out := rest.basis * Vector3.RIGHT
	p.global_position = rest.origin + out * 30.0
	var near: Zombie = main._make_zombie(rest.origin + out * 4.0)
	near.global_position = rest.origin + out * 4.0
	near.speed = 0.0
	var clear := out.rotated(Vector3.UP, deg_to_rad(-15.0)) # a 15 m bem em frente à porta fica a trincheira
	var far: Zombie = main._make_zombie(rest.origin + clear * 15.0)
	far.global_position = rest.origin + clear * 15.0
	far.speed = 0.0
	await _frames(90) # os dois saem do chão
	near.global_position = rest.origin + out * 4.0
	far.global_position = rest.origin + clear * 15.0
	var far_start := far.global_position
	var near_start := near.global_position
	_left(3.9)
	var moved := 0.0
	for i in 200:
		await process_frame
		if main.campaign.landed:
			break
		moved = maxf(moved, Vector2(near.global_position.x - rest.origin.x, near.global_position.z - rest.origin.z).length())
	check(moved > 5.0, "um infectado parado a 4 m do mastro é empurrado para mais de 5 m (%.1f m)" % moved)
	check(far.global_position.distance_to(far_start) < 0.3, "a 15 m, não se mexe (%.2f m)" % far.global_position.distance_to(far_start))
	check(near.global_position.distance_to(near_start) > 1.0, "e o de perto andou")

func _test_under() -> void:
	# o soldado parado em cima do mastro desde 10 s antes
	await _begin(0)
	var rest := _rest(0)
	p.global_position = rest.origin
	_left(10.0)
	for i in 800:
		await process_frame
		if main.campaign.landed:
			break
	await _frames(5)
	var l := _local(rest, p.global_position)
	check(main.campaign.landed and not ArenaLayout.HELI_FOOTPRINT.has_point(Vector2(l.x, l.z)), "o soldado parado no mastro termina fora da pegada (%s)" % str(l))
	var before := p.global_position
	_press_toward((rest.basis * Vector3.RIGHT).normalized())
	await _frames(60)
	_release_keys()
	check(p.global_position.distance_to(before) > 1.0, "e anda depois do pouso (não ficou preso no casco)")
	# no próprio quadro do pouso
	await _begin(0)
	p.global_position = rest.origin
	var z := _frozen_at(rest.origin + Vector3(0.5, 0, 0.5))
	var rising: Zombie = main._make_zombie(rest * Vector3(1.0, 0, 3.0))
	rising.global_position = rest * Vector3(1.0, 0, 3.0)
	_left(0.0)
	await _frames(2)
	var door := rescue.heli.door_point()
	var d := Vector2(p.global_position.x - door.x, p.global_position.z - door.z).length()
	check(d > 1.5 and d < 2.2, "o soldado no mastro, no quadro do pouso, vai para a frente da porta (%.2f m)" % d)
	var lz := _local(rest, z.global_position)
	check(not ArenaLayout.HELI_FOOTPRINT.has_point(Vector2(lz.x, lz.z)), "o infectado em cima do mastro termina fora da pegada (%s)" % str(lz))
	check(not is_instance_valid(rising) or rising.is_queued_for_deletion() or not rising.is_in_group("zombies"), "o que ainda saía do chão ali é apagado")

## Quem está perto da ponta da cauda não pode ser posto atrás do muro: a saída escolhida fica sempre dentro da arena.
func _test_exit_inside_arena() -> void:
	var rect := ArenaLayout.HELI_FOOTPRINT.grow(RescueRules.CLEAR_MARGIN + 0.15)
	var lim := ArenaLayout.HALF_SIZE - 0.5
	var bad := 0
	var tried := 0
	for c in 4:
		var rest := _rest(c)
		var x := ArenaLayout.HELI_FOOTPRINT.position.x
		while x <= ArenaLayout.HELI_FOOTPRINT.end.x:
			var z := ArenaLayout.HELI_FOOTPRINT.position.y
			while z <= ArenaLayout.HELI_FOOTPRINT.end.y:
				tried += 1
				var w: Vector3 = rest * Rescue._exit_point(rect, Vector3(x, 0, z), rest)
				if absf(w.x) > lim or absf(w.z) > lim:
					bad += 1
				z += 0.25
			x += 0.25
	check(tried > 1000 and bad == 0, "a saída do pouso fica dentro do muro nos 4 cantos (%d de %d fora)" % [bad, tried])

func _test_door() -> void:
	await _begin(0)
	var rest := _rest(0)
	var emitted := [0]
	rescue.door_reached.connect(func() -> void: emitted[0] += 1)
	p.global_position = Vector3.ZERO
	_left(0.0)
	await _frames(3)
	var heli := rescue.heli
	var out := rest.basis * Vector3.RIGHT
	check(rescue.gunner.mode == "descending", "o atirador começa a descer no pouso (%s)" % rescue.gunner.mode)
	# a 1,6 m não chegou; a 1,4 m chegou, uma vez só
	var door := heli.door_point()
	p.global_position = Vector3(door.x, 0, door.z) + out * 1.6
	await _frames(5)
	check(emitted[0] == 0, "a 1,6 m da porta não chegou")
	await _frames(150)
	check(rescue.gunner.mode == "standing", "2,6 s depois do pouso ele está de pé (%s)" % rescue.gunner.mode)
	p.global_position = Vector3(door.x, 0, door.z) + out * 1.4
	await _frames(5)
	check(emitted[0] == 1, "a 1,4 m da porta chegou (%d)" % emitted[0])
	await _frames(30)
	check(emitted[0] == 1, "e avisou uma vez só (%d)" % emitted[0])
	# anda de 8 m até a porta
	await _begin(0)
	var e2 := [0]
	rescue.door_reached.connect(func() -> void: e2[0] += 1)
	_left(0.0)
	await _frames(70) # 1 s depois do pouso: o vento já parou
	door = rescue.heli.door_point()
	p.global_position = Vector3(door.x, 0, door.z) + out * 8.0
	_press_toward(-out.normalized())
	for i in 400:
		await process_frame
		if e2[0] > 0:
			break
	_release_keys()
	check(e2[0] == 1, "o soldado andando de 8 m chega na porta")
	# o soldado morto não chega
	await _begin(0)
	var e3 := [0]
	rescue.door_reached.connect(func() -> void: e3[0] += 1)
	p.global_position = Vector3.ZERO # o soldado de antes ficou na porta do canto 0
	_left(0.0)
	await _frames(3)
	door = rescue.heli.door_point()
	p.dead = true
	p.global_position = Vector3(door.x, 0, door.z) + out * 1.0
	await _frames(20)
	check(e3[0] == 0, "o soldado morto no chão da porta não conta como chegar")
	p.dead = false

func _test_hand_over() -> void:
	await _begin(0)
	_left(0.0)
	await _frames(3)
	var gunner := rescue.gunner
	rescue.hand_over()
	await _frames(3)
	check(rescue.gunner == null and (not is_instance_valid(gunner) or gunner.get_parent() == null), "depois do hand_over o atirador não existe mais")
	check(not rescue.heli.loop_3d.playing, "o som do rotor parou")
	var a := rescue.heli.spin_angle()
	await _frames(10)
	check(is_equal_approx(rescue.heli.spin_angle(), a), "a hélice não gira por conta do resgate")
	rescue.heli.spin()
	check(is_equal_approx(rescue.heli.spin_angle(), a + Helicopter.ROTOR_STEP), "um spin() é um ROTOR_STEP")
	check(rescue.heli.hull_body.collision_layer == 1, "o helicóptero e os bloqueios ficam")

func _test_corners() -> void:
	for c in 4:
		await _begin(c)
		_left(0.0)
		await _frames(3)
		var rest := _rest(c)
		check(main.campaign.landed and rescue.heli.global_position.distance_to(rest.origin) < 0.001, "canto %d: pousa em `rest`" % c)
		check(ArenaLayout.in_temp_block(rest.origin, 0.0), "canto %d: o bloqueio do pouso vale" % c)
	await _begin(0)
	main.start_phase(3)
	check(main.rescue == null and not ArenaLayout.in_temp_block(_rest(3).origin, 0.0), "trocar de fase tira o helicóptero e o bloqueio")
