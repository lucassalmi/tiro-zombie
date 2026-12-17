extends "res://tools/tests/test_base.gd"
## Tiro de cada tipo: dano, leque da escopeta (um golpe só por infectado), empurrão, distância e bombeada.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var sounds: Array[String] = []

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await physics_frame
		await process_frame

## Infectados parados nos pontos pedidos, já de pé (a colisão só liga depois de levantar).
func _spawn(points: Array) -> Array:
	var out := []
	for at in points:
		var z := Zombie.new()
		z.setup(main, p, 0.0)
		z.position = at
		main.zombies_node.add_child(z)
		out.append(z)
	for i in 240:
		if out.all(func(z: Zombie) -> bool: return z.state == "chase"):
			break
		await _frames(1)
	for i in out.size():
		var z: Zombie = out[i]
		check(z.state == "chase", "infectado de pé para levar o tiro")
		z.speed = 0.0
		z.position = points[i]
	await _frames(2)
	return out

func _clear(zombies: Array) -> void:
	for z in zombies:
		(z as Zombie).queue_free()
	await _frames(30)

## Um tiro mirando em `at`, sem dispersão acumulada; devolve a vida que cada infectado perdeu.
func _fire(at: Vector3, zombies: Array, points: Array) -> Array:
	for i in zombies.size():
		var z: Zombie = zombies[i]
		z.hp = 1000.0
		z.position = points[i]
		z._knock = Vector3.ZERO
	await _frames(1)
	main.auto_aim = at
	p.aim_point = at
	p.spread_bonus = 0.0
	sounds.clear()
	p._shoot()
	return zombies.map(func(z: Zombie) -> float: return 1000.0 - z.hp)

func _active_tracers() -> int:
	return main.fx.get_children().filter(func(c: Node) -> bool: return c is Tracer and c.is_active()).size()

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	p = main.player
	p.global_position = Vector3.ZERO
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: sounds.append(n))
	await _check_hits()
	await _check_two()
	await _check_distance()
	await _check_one_shot()
	await _check_pump()
	main.queue_free()
	await process_frame
	finish()

## M4 e escopeta num infectado a 3 m: dano, um golpe só e empurrão.
func _check_hits() -> void:
	var at := Vector3(0, 0, -3)
	var zombies := await _spawn([at])
	var z: Zombie = zombies[0]
	var aim := at + Vector3(0, 1.35, 0)
	var lost: Array = await _fire(aim, zombies, [at])
	check(is_equal_approx(lost[0], 26.0) and sounds.count("hit") == 1, "M4: 26 de dano e 1 golpe (%.1f, %d)" % [lost[0], sounds.count("hit")])
	check(absf(z._knock.length() - 1.6) < 0.01, "M4 empurra 1,6 (%.2f)" % z._knock.length())
	p.give_primary("shotgun")
	await _frames(60) # os traços do tiro anterior somem
	lost = await _fire(aim, zombies, [at])
	check(is_equal_approx(lost[0], 176.0), "escopeta: os 8 bagos tiram 176 (%.1f)" % lost[0])
	check(sounds.count("hit") == 1, "8 bagos no mesmo infectado viram 1 golpe (%d)" % sounds.count("hit"))
	check(sounds.count("shotgun") == 1, "um estampido só (%d)" % sounds.count("shotgun"))
	check(p.ammo["shotgun"] == 5, "gasta 1 cartucho (%d)" % p.ammo["shotgun"])
	check(_active_tracers() >= 1 and _active_tracers() <= 3, "no máximo 3 traços por tiro (%d)" % _active_tracers())
	check(absf(z._knock.length() - 3.0) < 0.05, "escopeta empurra 3,0 (%.2f)" % z._knock.length())
	await _clear(zombies)

## Dois infectados lado a lado: o leque pega os dois.
func _check_two() -> void:
	var points := [Vector3(-0.5, 0, -4), Vector3(0.5, 0, -4)]
	var zombies := await _spawn(points)
	var both := 0
	for i in 10:
		p.ammo["shotgun"] = 6
		var lost: Array = await _fire(Vector3(0, 1.35, -4), zombies, points)
		both += int(lost[0] > 0.0 and lost[1] > 0.0)
	check(both == 10, "o leque pega os dois em todos os tiros (%d de 10)" % both)
	await _clear(zombies)

## De longe a escopeta perde força.
func _check_distance() -> void:
	var at := Vector3(0, 0, -18)
	var zombies := await _spawn([at])
	p.ammo["shotgun"] = 6
	var lost: Array = await _fire(at + Vector3(0, 1.35, 0), zombies, [at])
	check(lost[0] > 0.0 and lost[0] <= 176.0 * 0.7, "a 18 m tira menos (%.1f)" % lost[0])
	await _clear(zombies)

## Um infectado da fase 2 (110 de vida) cai com um tiro da escopeta comum a 9 m, quase sempre.
func _check_one_shot() -> void:
	var at := Vector3(0, 0, -9)
	var zombies := await _spawn([at])
	p.give_primary("shotgun")
	await _frames(40)
	seed(20261217)
	var kills := 0
	for i in 30:
		p.ammo["shotgun"] = 6
		var lost: Array = await _fire(at + Vector3(0, 1.35, 0), zombies, [at])
		kills += int(lost[0] >= 110.0)
	check(kills >= 27, "a 9 m a escopeta derruba com 1 tiro quase sempre (%d de 30)" % kills)
	await _clear(zombies)

## Bombeada: só a escopeta comum, 0,42 s depois do tiro, e não no tiro que esvazia.
func _check_pump() -> void:
	p.give_primary("shotgun")
	await _frames(40)
	sounds.clear()
	p._shoot()
	var mid := 0
	for i in 18:
		await _frames(1)
		var k := p.pump_progress()
		mid += int(k > 0.0 and k < 1.0)
	check(sounds.count("pump") == 1, "escopeta: 1 som de bomba em 0,3 s (%d)" % sounds.count("pump"))
	check(mid > 5, "a bomba anda aos poucos (%d quadros no meio)" % mid)
	await _frames(30)
	check(p.pump_progress() == 0.0, "depois da bombeada o progresso volta a zero")

	p.give_primary("shotgun_combat")
	await _frames(40)
	sounds.clear()
	p._shoot()
	await _frames(30)
	check(sounds.count("pump") == 0, "a escopeta de combate não bombeia (%d)" % sounds.count("pump"))

	p.give_primary("shotgun")
	await _frames(40)
	p.ammo["shotgun"] = 1
	sounds.clear()
	p._shoot()
	await _frames(18)
	check(sounds.count("pump") == 0, "o tiro que esvazia não bombeia agora (%d)" % sounds.count("pump"))
