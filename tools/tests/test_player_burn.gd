extends "res://tools/tests/test_base.gd"
## O soldado queimando (a névoa do Rei dos Esporos): a vida desce aos poucos, o aviso de dor não dispara a cada
## quadro, queimando ele não se cura, morre como no tiro e o modo imortal protege.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_queimadura.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	main.start_phase(6)
	main.pending = 0 # ninguém nasce
	await _frames(10)
	if not p.has_method("burn"):
		check(false, "o soldado tem o burn(amount)")
		finish()
		return
	await _test_burns_the_right_amount()
	await _test_with_a_shot()
	await _test_no_heal_while_burning()
	_test_dies()
	_test_god_mode()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Soldado novo em folha: vivo, vida cheia, sem aviso recente.
func _reset() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	p.dead = false
	p.god = false
	p.health = p.max_health
	p.state = "aim"
	p.controls_locked = false
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.set("_since_hurt", 99.0)
	p.set("_since_feedback", 99.0)

func _test_burns_the_right_amount() -> void:
	_reset()
	var hurts := [0]
	var sounds := [0]
	var on_hurt := func(_a: float) -> void: hurts[0] += 1
	var on_play := func(n: String, _pos: bool) -> void:
		if n == "hurt":
			sounds[0] += 1
	p.hurt.connect(on_hurt)
	main.sfx.played.connect(on_play)
	var before := p.health
	for i in 120:
		p.burn(15.0 * DT)
		await process_frame
	p.hurt.disconnect(on_hurt)
	main.sfx.played.disconnect(on_play)
	check(absf((before - p.health) - 30.0) < 0.1, "15 por segundo, 2 s: tirou 30 (tirou %.2f)" % (before - p.health))
	check(hurts[0] >= 3 and hurts[0] <= 4, "o aviso de dor sai umas 3 ou 4 vezes, não a cada quadro (saiu %d)" % hurts[0])
	check(sounds[0] >= 3 and sounds[0] <= 4, "o som de dor também (tocou %d)" % sounds[0])

func _test_with_a_shot() -> void:
	_reset()
	var warnings: Array = [] # [quadro, quanto]
	var frame := [0]
	var on_hurt := func(a: float) -> void: warnings.append([frame[0], a])
	p.hurt.connect(on_hurt)
	for i in 100:
		frame[0] = i
		if i == 20:
			p.take_damage(10.0)
		p.burn(15.0 * DT)
		await process_frame
	p.hurt.disconnect(on_hurt)
	var shot := -1
	for k in warnings.size():
		if is_equal_approx(warnings[k][1], 10.0):
			shot = k
	check(shot >= 0, "o tiro dá o aviso dele")
	if shot >= 0 and shot + 1 < warnings.size():
		var gap := float(warnings[shot + 1][0] - warnings[shot][0]) * DT
		check(gap >= 0.55 and gap <= 0.7, "o próximo aviso da queimadura só sai 0,6 s depois do tiro (saiu em %.2f s)" % gap)
	else:
		check(false, "tem um aviso da queimadura depois do tiro")

func _test_no_heal_while_burning() -> void:
	_reset()
	var last := p.health
	var only_down := true
	for i in 300:
		p.burn(1.0 * DT)
		await process_frame
		if p.health > last + 0.000001:
			only_down = false
		last = p.health
	check(only_down, "5 s queimando 1 por segundo: a vida só desce, não se cura")
	check(p.health < p.max_health - 4.0, "e desceu uns 5 (está em %.2f)" % p.health)

func _test_dies() -> void:
	_reset()
	var died := [0]
	var on_died := func() -> void: died[0] += 1
	p.died.connect(on_died)
	p.health = 5.0
	p.burn(10.0)
	check(p.dead and is_zero_approx(p.health), "com 5 de vida, burn(10) mata (vida %.2f)" % p.health)
	check(died[0] == 1, "o sinal died sai uma vez")
	check(p.state == "dead", "o soldado cai como no tiro")
	p.burn(10.0)
	check(died[0] == 1 and is_zero_approx(p.health), "queimar depois de morto não faz nada")
	p.died.disconnect(on_died)

## O modo imortal (tecla I) também vale na névoa: sem isso o Lucas morre queimado testando as fases.
func _test_god_mode() -> void:
	_reset()
	p.god = true
	var hurts := [0]
	var on_hurt := func(_a: float) -> void: hurts[0] += 1
	p.hurt.connect(on_hurt)
	p.burn(999.0)
	p.hurt.disconnect(on_hurt)
	check(is_equal_approx(p.health, p.max_health) and not p.dead, "imortal: burn(999) não tira vida")
	check(hurts[0] == 0, "imortal: nem avisa dor")
	p.god = false
