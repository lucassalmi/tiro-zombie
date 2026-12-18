extends "res://tools/tests/test_base.gd"
## Testa os traços no Fx: pool limitado, luzes limitadas, faíscas só em parede, pausa e o tiro do soldado.

var _impacts: Array = []

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla os zumbis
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
	var before := fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D).size()
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "metal")
	var metal_n := fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D).size() - before
	before += metal_n
	fx.impact_sparks(Vector3(6, 1, 3), Vector3(0, 0, 1), "stone")
	var stone_n := fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D).size() - before
	check(metal_n == 1, "metal: 1 emissor de faíscas (teve %d)" % metal_n)
	check(stone_n == 3, "pedra: 3 emissores — faíscas, poeira e lascas (teve %d)" % stone_n)
	# o tiro do soldado em parede de pedra avisa o tipo da superfície
	var wall_bodies: Array = main.arena.get_children().filter(func(c: Node) -> bool: return c is StaticBody3D and c.get_meta("surface", "") == "stone")
	var trechos := 0
	for lado in ["norte", "sul", "oeste", "leste"]:
		trechos += Arena.wall_runs(lado, ArenaLayout.gates(), -(ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS), ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS).size()
	check(wall_bodies.size() == trechos, "todo trecho de muro é de pedra (%d de %d)" % [wall_bodies.size(), trechos])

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
		check((shot[0] as Tracer).style == main.player.weapon, "o traço tem o estilo da arma (%s)" % main.player.weapon)

	main.queue_free()
	await process_frame
	finish()
