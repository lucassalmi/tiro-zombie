extends "res://tools/tests/test_base.gd"
## O jogo não tem mais modo imortal (a tecla I foi tirada em 18/12), e o ajudante só de testes (TestImmortal) funciona:
## liga com vida enorme e desligando devolve a vida de antes.

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _frames(10)
	p = main.player
	check(not InputMap.has_action("god_mode"), "não existe mais a ação da tecla I")
	check(not ("god" in p) and not p.has_method("toggle_god"), "o soldado não tem modo imortal")
	# o ajudante de teste
	p.take_damage(30.0)
	var hurt := p.health
	TestImmortal.set_on(p, true)
	p.take_damage(500.0)
	p.burn(500.0)
	check(not p.dead and p.health > 1.0e8, "com o ajudante ligado, dano e queimadura não matam")
	TestImmortal.set_on(p, true) # ligar de novo não perde a vida guardada
	TestImmortal.set_on(p, false)
	check(is_equal_approx(p.health, hurt) and is_equal_approx(p.max_health, 100.0), "desligando, volta a vida de antes (%.1f de %.1f)" % [p.health, p.max_health])
	# sem o ajudante, o dano mata de verdade
	p.take_damage(500.0)
	check(p.dead, "sem o ajudante, o dano mata")
	main.queue_free()
	await process_frame
	finish()
