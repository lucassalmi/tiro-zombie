extends "res://tools/tests/test_base.gd"
## O empurrão no soldado (investida e soco do boss): leva, não dói, não passa de muro nem de obstáculo.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _place(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	await _frames(20) # o empurrão anterior já acabou

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	p = main.player
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(10)

	if not p.has_method("push"):
		check(false, "o soldado tem o empurrão")
		finish()
		return

	await _place(Vector3.ZERO)
	var health := p.health
	p.push(Vector3(14, 0, 0))
	await _frames(10)
	check(p.state == "aim", "empurrado, ainda dá para atirar (%s)" % p.state)
	await _frames(80)
	check(p.global_position.x >= 4.0 and p.global_position.x <= 5.5, "14 m/s levam uns 4,9 m (%.2f)" % p.global_position.x)
	check(absf(p.global_position.z) < 0.2, "só na direção do empurrão (z %.2f)" % p.global_position.z)
	check(p.health == health, "o empurrão não tira vida")
	var stopped := p.global_position.x
	await _frames(30)
	check(absf(p.global_position.x - stopped) < 0.05, "o empurrão acaba")

	await _place(Vector3.ZERO)
	p.push(Vector3(0, 10, 0))
	await _frames(20)
	check(is_zero_approx(p.global_position.y) and p.global_position.length() < 0.05, "só empurra no chão")

	await _place(Vector3(ArenaLayout.HALF_SIZE - 1.5, 0, 0))
	p.push(Vector3(30, 0, 0))
	await _frames(90)
	check(p.global_position.x < ArenaLayout.HALF_SIZE, "o muro segura (x %.2f)" % p.global_position.x)

	var car: Dictionary = ArenaLayout.OBSTACLES[0]
	await _place(car["pos"] + Vector3(-4, 0, 0))
	p.push(Vector3(30, 0, 0))
	var inside := false
	for i in 90:
		await physics_frame
		inside = inside or ArenaLayout.in_footprint(car, p.global_position, 0.0)
	check(not inside, "não atravessa o obstáculo")
	check(absf(p.global_position.z - car["pos"].z) > 1.0, "bate nele e desvia pela lateral (%s)" % str(p.global_position))

	await _place(Vector3.ZERO)
	p.dead = true
	p.push(Vector3(14, 0, 0))
	await _frames(30)
	check(p.global_position.length() < 0.05, "morto não é empurrado")
	p.dead = false
	await _place(Vector3.ZERO)
	check(p.global_position.length() < 0.05, "e o empurrão não fica guardado")

	p.ammo["rifle"] = 0
	p.reserve["rifle"] = 0
	p.health = 40.0
	p.grenades = 1
	p.refill_ammo()
	check(p.ammo["rifle"] == Weapons.TABLE["rifle"]["mag"] and p.reserve["rifle"] == p.max_reserve["rifle"], "refill_ammo enche pente e reserva")
	check(p.health == 40.0 and p.grenades == 1, "sem curar e sem dar granada")
	p.refill_for_phase()
	check(is_equal_approx(p.health, 40.0 + Player.PHASE_HEAL), "a pausa entre fases continua curando")
	finish()
