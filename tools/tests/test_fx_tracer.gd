extends "res://tools/tests/test_base.gd"
## Testa os traços no Fx: pool limitado, luzes limitadas, faíscas só em parede, pausa e o tiro do soldado.

var _impacts: Array = []

class LateNode extends Node:
	var work: Callable
	func _process(_delta: float) -> void:
		work.call()

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	main.pending = 0
	await process_frame
	var fx: Fx = main.fx
	fx.impact_spawned.connect(func(pos: Vector3) -> void: _impacts.append(pos))

	# 1. rajada longa: o pool não cresce e poucas luzes
	var a := Vector3(0, 1.35, 0)
	var b := Vector3(0, 1.35, -22)
	for i in 30:
		fx.tracer(a, b, "rifle")
	var tracers := fx.get_children().filter(func(c: Node) -> bool: return c is Tracer)
	check(tracers.size() <= 24, "no máximo 24 traços no pool (tem %d)" % tracers.size())
	var lit := tracers.filter(func(t: Tracer) -> bool: return t.is_active() and t.has_light())
	check(lit.size() <= 6, "no máximo 6 traços com luz (tem %d)" % lit.size())
	check(lit.size() >= 1, "pelo menos um traço com luz")

	# 2. faísca só quando acerta parede
	await create_timer(0.4).timeout
	_impacts.clear()
	fx.tracer(a, b, "rifle", Vector3(0, 0, 1))
	await create_timer(0.3).timeout
	check(_impacts.size() == 1, "tiro na parede: 1 faísca (teve %d)" % _impacts.size())
	if _impacts.size() == 1:
		check((_impacts[0] as Vector3).distance_to(b) < 0.01, "faísca na posição do impacto")
	_impacts.clear()
	fx.tracer(a, b, "rifle")
	await create_timer(0.3).timeout
	check(_impacts.is_empty(), "tiro em zumbi (sem normal): sem faísca")

	# 2b. parede de pedra: faísca + poeira + lascas; metal: só o leque de faíscas
	# os emissores são guardados e reusados: conta os que estão à vista, depois de os tiros de antes apagarem
	var shown := func() -> int: return fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D and (c as CPUParticles3D).visible).size()
	await create_timer(1.2).timeout
	var before: int = shown.call()
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "metal")
	var metal_n: int = shown.call() - before
	before += metal_n
	fx.impact_sparks(Vector3(6, 1, 3), Vector3(0, 0, 1), "stone")
	var stone_n: int = shown.call() - before
	check(metal_n == 1, "metal: 1 emissor de faíscas (teve %d)" % metal_n)
	check(stone_n == 3, "pedra: 3 emissores — faíscas, poeira e lascas (teve %d)" % stone_n)
	# o tiro do soldado em parede de pedra avisa o tipo da superfície
	var wall_bodies: Array = main.arena.get_children().filter(func(c: Node) -> bool: return c is StaticBody3D and c.has_meta("mark_wall")) # a barreira também solta poeira, mas não é muro
	check(wall_bodies.size() == 4 and wall_bodies.all(func(c: Node) -> bool: return c.get_meta("surface") == "stone"), "os 4 muros são de pedra (%d)" % wall_bodies.size())

	# 3. pausa congela os traços ativos
	fx.tracer(a, b, "rifle")
	var active := fx.get_children().filter(func(c: Node) -> bool: return c is Tracer and c.is_active())
	check(active.size() >= 1, "há traço ativo logo depois do tiro")
	paused = true
	await process_frame
	for t in active:
		check(not t.can_process(), "traço para quando o jogo pausa")
	paused = false
	await process_frame
	for t in active:
		check(t.can_process(), "traço volta quando o jogo despausa")
	await create_timer(0.4).timeout

	# 4. o tiro do soldado cria traço no estilo da arma
	main.player.aim_point = Vector3(0, 1.35, -10)
	main.player._shoot()
	var shot := fx.get_children().filter(func(c: Node) -> bool: return c is Tracer and c.is_active())
	check(shot.size() >= 1, "tiro do soldado cria um traço ativo")
	if shot.size() >= 1:
		check((shot[0] as Tracer).style == Weapons.TABLE[main.player.weapon]["tracer"], "o traço tem o estilo da arma (%s)" % main.player.weapon)

	# 5. o começo do traço está na boca no quadro desenhado, mesmo se ela anda depois dele (atirador do helicóptero)
	var mouth := Node3D.new()
	root.add_child(mouth)
	mouth.global_position = Vector3(0, 1.4, 0)
	fx.tracer(mouth.global_position, Vector3(0, 1.4, -20), "rifle", Vector3.ZERO, "stone", mouth)
	var late := fx.get_children().filter(func(c: Node) -> bool: return c is Tracer and (c as Tracer)._muzzle == mouth)
	check(late.size() == 1, "o traço segue a boca")
	var gap := [0.0, 0]
	var move := func() -> void: mouth.global_position.x += 0.1
	var look := func() -> void:
		if late[0]._age < Tracer.FOLLOW_TIME:
			gap[0] = maxf(gap[0], late[0]._from.distance_to(mouth.global_position))
			gap[1] += 1
	# um nó que anda por último: a boca se mexe depois do traço, e a olhada é no fim do quadro
	var last := LateNode.new()
	last.process_priority = 1000
	last.work = func() -> void:
		move.call()
		look.call_deferred.call_deferred.call_deferred()
	root.add_child(last)
	for i in 6:
		await process_frame
	last.queue_free()
	await process_frame
	check(gap[1] > 0 and gap[0] < 0.005, "o começo do traço não atrasa um quadro (%.1f cm, %d quadros)" % [gap[0] * 100.0, gap[1]])
	mouth.queue_free()

	main.queue_free()
	await process_frame
	finish()
