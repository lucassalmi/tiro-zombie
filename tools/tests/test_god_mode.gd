extends "res://tools/tests/test_base.gd"
## TEMPORÁRIO (pedido do Lucas, 17/12): modo imortal na tecla I, no jogo normal. Sai junto com o modo.

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _frames(10)
	p = main.player
	main.dev_run = false
	check(not p.god, "começa sem o modo imortal")
	p.take_damage(30.0)
	check(is_equal_approx(p.health, p.max_health - 30.0), "sem o modo, o dano tira vida (%.1f)" % p.health)
	await _tap("god_mode")
	check(p.god, "a tecla I liga o modo imortal no jogo normal")
	var before := p.health
	p.take_damage(500.0)
	check(p.health == before and not p.dead, "imortal: o dano não tira vida nem mata (%.1f)" % p.health)
	await _tap("god_mode")
	check(not p.god, "a tecla I de novo desliga")
	p.take_damage(500.0)
	check(p.dead, "desligado, o dano volta a matar")
	main.queue_free()
	await process_frame
	finish()
