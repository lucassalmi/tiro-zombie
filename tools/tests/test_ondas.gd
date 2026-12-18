extends "res://tools/tests/test_base.gd"
## Testa o esquema de ondas: a ordem pedida (magros, cachorros, um grandão, os dois grandes),
## a onda só acaba quando todos morrem, o teto de vivos e a repetição com mais bicho no fim da lista.

func _conta(fila: Array, kind: Zombie.Kind) -> int:
	return fila.filter(func(k): return k == kind).size()

func _initialize() -> void:
	await process_frame

	# ---- a ordem que o jogo tem que seguir ----
	var o1 := Waves.build_queue(1)
	check(_conta(o1, Zombie.Kind.ZOMBIEGIRL) + _conta(o1, Zombie.Kind.ROMERO) == o1.size(), "onda 1 só tem magros")
	check(_conta(o1, Zombie.Kind.DOG) == 0, "onda 1 não tem cachorro")
	var o2 := Waves.build_queue(2)
	check(_conta(o2, Zombie.Kind.DOG) == o2.size() and o2.size() >= 10, "onda 2 é só matilha (%d cachorros)" % o2.size())
	var o3 := Waves.build_queue(3)
	var grandes3 := _conta(o3, Zombie.Kind.PARASITE) + _conta(o3, Zombie.Kind.PUMPKINHULK)
	check(grandes3 == 1, "onda 3 tem um monstro grande só (%d)" % grandes3)
	var o4 := Waves.build_queue(4)
	check(_conta(o4, Zombie.Kind.PARASITE) >= 1 and _conta(o4, Zombie.Kind.PUMPKINHULK) >= 1, "onda 4 tem os dois tipos grandes")
	for n in range(1, Waves.ROUNDS.size() + 1):
		check(Waves.round_name(n) != "", "onda %d tem nome" % n)
		check(float(Waves.round_data(n)["intervalo"]) > 0.0, "onda %d tem intervalo de nascimento" % n)

	# ---- a lista se repete, com mais bicho a cada volta ----
	var ultima := Waves.ROUNDS.size()
	check(Waves.round_index(ultima + 1) == Waves.LOOP_FROM - 1, "depois da última, volta para a onda %d" % Waves.LOOP_FROM)
	check(Waves.loop_count(ultima + 1) == 1, "a volta conta como 1")
	check(Waves.amount_scale(ultima + 1) > 1.0, "a volta traz mais bicho (%.2f)" % Waves.amount_scale(ultima + 1))
	check(Waves.build_queue(ultima + 1).size() > Waves.build_queue(Waves.LOOP_FROM).size(), "a mesma onda, na volta, vem maior")
	check(Waves.round_name(ultima + 1).contains("+1"), "o nome da onda mostra a volta (%s)" % Waves.round_name(ultima + 1))

	# ---- o relógio das ondas ----
	var w := Waves.new()
	check(w.number == 0 and w.in_break(), "começa na pausa, antes da onda 1")
	check(w.tick(Waves.FIRST_BREAK_TIME * 0.5, 0) == "", "durante a pausa não nasce nada")
	check(w.tick(Waves.FIRST_BREAK_TIME, 0) == "comecar", "no fim da pausa manda começar")
	var n1 := w.start_next()
	check(n1 == 1 and w.remaining() == w.total and w.total > 0, "onda 1 montada com %d infectados" % w.total)
	check(w.tick(0.0, 0) == "nascer", "o primeiro nasce na hora")
	var kind := w.take()
	check(kind in Zombie.Kind.values(), "o que nasce é um tipo válido")
	check(w.tick(0.0, Waves.MAX_ALIVE) == "", "com o teto de vivos cheio, ninguém nasce")

	# tira todos da fila e mata todos: só aí a onda acaba
	while not w.queue.is_empty():
		w.tick(10.0, 0)
		w.take()
	var acabou := false
	for i in w.total:
		acabou = w.on_kill()
	check(acabou, "a onda acaba quando o último morre")
	check(w.in_break() and is_equal_approx(w.break_left, Waves.BREAK_TIME), "entra na pausa entre ondas")
	check(w.remaining() == 0, "não falta ninguém")
	check(w.tick(Waves.BREAK_TIME, 0) == "comecar", "a pausa entre ondas termina")
	check(w.start_next() == 2, "a próxima é a onda 2")

	# ---- no jogo ----
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	check(main.infected_count() == main.waves.remaining(), "a fita mostra quantos faltam na onda")
	main.waves.break_left = 0.05
	var t0 := Time.get_ticks_msec()
	while main.waves.number == 0 and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	check(main.waves.number == 1, "a onda 1 começa sozinha")
	check(main.hud.logic.wave_number == 1, "o HUD recebeu o aviso da onda")

	# fim de onda: cai munição e granada perto do soldado
	var antes: int = main.world.get_children().filter(func(c): return c is Pickup).size()
	main._on_wave_cleared()
	var depois: Array = main.world.get_children().filter(func(c): return c is Pickup)
	check(depois.size() == antes + Main.WAVE_DROPS.size(), "no fim da onda caem %d itens" % Main.WAVE_DROPS.size())
	var longe := 0
	for d in depois:
		if (d as Node3D).global_position.distance_to(main.player.global_position) > 6.0:
			longe += 1
	check(longe == 0, "os itens caem perto do soldado (%d longe)" % longe)
	check(main.hud.logic.cleared_t > 0.0, "o HUD avisa que a onda foi limpa")

	main.queue_free()
	await process_frame
	finish()
