extends "res://tools/tests/test_base.gd"
## Os ganchos do resgate no soldado e no infectado: corrida ajustável, intocável, lanterna, encher munição,
## vento da hélice, quem deu o golpe e morrer inteiro.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _place_player() -> void:
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	await _frames(15)

func _zombie_at(pos: Vector3) -> Zombie:
	var z: Zombie = main._make_zombie(pos)
	z.speed = 0.0
	await _frames(120) # sai do chão
	return z

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_resgate_ganchos.txt"
	root.add_child(main)
	p = main.player
	main.start_phase(1)
	main.pending = 0
	main._clear_infected()
	await _frames(10)
	await _test_sprint()
	_test_untouchable()
	await _test_flashlight()
	_test_top_up()
	await _test_wind_zombie()
	await _test_wind_player()
	await _test_source()
	await _test_die_whole()
	finish()

func _test_sprint() -> void:
	check(is_equal_approx(p.sprint_speed, Player.SPRINT_SPEED), "a corrida começa em 7,8")
	await _place_player()
	p.sprint_speed = 6.0
	Input.action_press("move_right")
	Input.action_press("sprint")
	await _frames(40)
	var v6 := Vector2(p.velocity.x, p.velocity.z).length()
	check(absf(v6 - 6.0) < 0.1, "com sprint_speed 6 a corrida para em 6 (%.2f)" % v6)
	Input.action_release("move_right")
	Input.action_release("sprint")
	p.sprint_speed = Player.SPRINT_SPEED
	await _place_player()
	p.stamina = 100.0
	Input.action_press("move_right")
	Input.action_press("sprint")
	await _frames(40)
	var v78 := Vector2(p.velocity.x, p.velocity.z).length()
	check(absf(v78 - 7.8) < 0.1, "voltando para 7,8 a corrida para em 7,8 (%.2f)" % v78)
	Input.action_release("move_right")
	Input.action_release("sprint")
	await _place_player()

func _test_untouchable() -> void:
	check(not p.untouchable, "começa tocável")
	p.untouchable = true
	var h := p.health
	p.take_damage(500.0)
	p.burn(500.0)
	check(p.health == h and not p.dead, "intocável: dano e queimadura não fazem nada")
	p.untouchable = false
	p.take_damage(10.0)
	check(is_equal_approx(p.health, h - 10.0), "desligado, o dano volta a valer")
	p.health = h

func _test_flashlight() -> void:
	p.state = "aim"
	p.flashlight_on = false
	await _frames(3)
	check(not p.flashlight.visible, "lanterna apagada com flashlight_on falso")
	p.flashlight_on = true
	await _frames(3)
	check(p.flashlight.visible, "lanterna acesa mirando")

func _test_top_up() -> void:
	p.ammo[p.weapon] = 3
	p.reserve[p.primary] = 0
	p.grenades = 1
	p.health = 40.0
	p.top_up(3)
	check(p.ammo[p.weapon] == Player.WEAPONS[p.weapon]["mag"], "top_up enche o pente")
	check(p.reserve[p.primary] == p.max_reserve[p.primary], "top_up enche a reserva")
	check(p.grenades == 3 and is_equal_approx(p.health, 40.0), "3 granadas e a vida igual")
	p.grenades = 5
	p.top_up(3)
	check(p.grenades == 5, "com 5 granadas, ficam 5")
	p.health = p.max_health

func _test_wind_zombie() -> void:
	var z := await _zombie_at(Vector3(-8, 0, -1)) # 7 m de chão livre para o lado
	var x0 := z.global_position.x
	for i in 60:
		z.wind(Vector3(7, 3, 0))
		await physics_frame
	await physics_frame
	var dx := z.global_position.x - x0
	check(absf(dx - 7.0) < 0.5, "vento de 7 m/s por 1 s leva uns 7 m (%.2f)" % dx)
	check(absf(z.global_position.y) < 0.01, "o vento não sobe o infectado")
	var x1 := z.global_position.x
	await _frames(20)
	check(absf(z.global_position.x - x1) < 0.05, "parou o vento, parou o infectado")
	z.queue_free()

func _test_wind_player() -> void:
	await _place_player()
	var z0 := p.global_position.z
	for i in 60:
		p.wind(Vector3(0, 0, 4))
		await physics_frame
	await physics_frame
	var dz := p.global_position.z - z0
	check(absf(dz - 4.0) < 0.5, "vento de 4 m/s por 1 s leva o soldado uns 4 m (%.2f)" % dz)
	var z1 := p.global_position.z
	await _frames(20)
	check(absf(p.global_position.z - z1) < 0.05, "parou o vento, parou o soldado")
	await _place_player()

func _test_source() -> void:
	var z := await _zombie_at(Vector3(8, 0, 8))
	var seen: Array[String] = []
	z.killed.connect(func(k: Zombie) -> void: seen.append(k.last_hit_by))
	z.take_damage(1.0, Vector3.RIGHT, z.global_position, 1.6, "atirador")
	check(z.last_hit_by == "atirador", "take_damage grava quem deu o golpe")
	z.explode_damage(1.0, Vector3.ZERO)
	check(z.last_hit_by == "", "explode_damage grava vazio")
	z.take_damage(10000.0, Vector3.RIGHT, z.global_position, 1.6, "atirador")
	check(seen.size() == 1 and seen[0] == "atirador", "o sinal killed já sai com o last_hit_by certo")

func _test_die_whole() -> void:
	var z := await _zombie_at(Vector3(-8, 0, 8))
	var crawlers := get_nodes_in_group("crawlers").size()
	z.die_whole(Vector3.RIGHT)
	check(z.state == "dead", "die_whole deixa o estado dead")
	check(not z.is_in_group("zombies"), "sai do grupo zombies")
	check(get_nodes_in_group("crawlers").size() == crawlers, "e não cria metade rastejando")
