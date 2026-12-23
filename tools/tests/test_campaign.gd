extends "res://tools/tests/test_base.gd"
## Testa a tabela das fases e a lógica da campanha (total fixo, +2, pausa e vitória), sem cena.

func _totals(key: String) -> Array:
	var out := []
	for row in Phases.TABLE:
		out.append(row[key])
	return out

func _initialize() -> void:
	_test_table()
	_test_take()
	_test_every_phase()
	_test_break()
	_test_win_and_limits()
	_test_boss()
	_test_boss_args()
	finish()

func _test_table() -> void:
	check(Phases.count() == 7, "7 fases")
	check(Phases.total_goal() == 960, "960 infectados no total (deu %d)" % Phases.total_goal())
	check(_totals("goal") == [50, 70, 100, 120, 170, 200, 250], "totais por fase")
	check(_totals("start") == [2, 4, 4, 6, 8, 10, 12], "começo de cada fase")
	for row in Phases.TABLE:
		check((row["goal"] - row["start"]) % 2 == 0, "o +2 fecha no total %d" % row["goal"])
		check(row["alive"] <= 90, "no máximo 90 vivos")
	check(_totals("runner") == [0.0, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], "chance de corredor")
	check(_totals("run_bonus") == [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6], "bônus do corredor")
	check(_totals("walk_bonus") == [0.0, 0.1, 0.15, 0.25, 0.3, 0.4, 0.5], "bônus do andador")
	check(_totals("hp") == [100.0, 110.0, 120.0, 130.0, 140.0, 150.0, 160.0], "vida")
	check(_totals("alive") == [40, 50, 60, 70, 80, 90, 90], "vivos ao mesmo tempo")
	check(_totals("reward") == [1000, 2000, 3000, 2000, 2500, 4000, 0], "dinheiro por fase (a 7 não tem loja)")
	check(Phases.total_reward() == 14500, "a campanha paga $14.500 (%d)" % Phases.total_reward())
	check(Phases.get_phase(0) == Phases.get_phase(1), "fase 0 vira fase 1")
	check(Phases.get_phase(99) == Phases.get_phase(7), "fase 99 vira fase 7")

func _test_take() -> void:
	var c := Campaign.new()
	check(c.take(2) == 2 and c.called == 2, "take chama 2")
	c.called = 49
	check(c.take(2) == 1, "take nunca passa do total")
	check(c.take(2) == 0, "depois do total, take dá 0")

## Joga cada fase inteira: a arena nunca fica vazia antes da hora e não sobra ninguém no fim.
func _test_every_phase() -> void:
	for n in range(1, 8):
		var c := Campaign.new()
		c.start(n)
		var g := c.goal()
		var line := c.take(c.stats()["start"])
		var called := line
		var ev := ""
		var never_empty := true
		var always_two := true
		while c.state == "fight":
			if line <= 0:
				never_empty = false
				break
			line -= 1
			ev = c.on_kill()
			if ev == "kill":
				var got := c.take(2)
				always_two = always_two and (got == 2 or got == 0)
				line += got
				called += got
		check(never_empty, "fase %d: sempre tem alguém enquanto falta matar" % n)
		check(always_two, "fase %d: cada chamada traz 2 (ou nada)" % n)
		check(line == 0, "fase %d: não sobra ninguém (sobrou %d)" % [n, line])
		check(called == g, "fase %d: chamou exatamente %d (chamou %d)" % [n, g, called])
		var last: String = "rescue" if n == 7 else ("boss" if Phases.boss_of(n) != "" else "phase_done")
		check(ev == last, "fase %d: termina com %s" % [n, ev])

func _test_break() -> void:
	var c := Campaign.new()
	check(c.done_phase == 0, "começa sem fase fechada")
	var all_kill := true
	for i in 49:
		all_kill = c.on_kill() == "kill" and all_kill
	check(all_kill, "49 kills na fase 1 são 'kill'")
	check(c.on_kill() == "phase_done", "a 50ª fecha a fase")
	check(c.phase == 2 and c.phase_kills == 0 and c.called == 0, "vai para a fase 2 zerada")
	check(c.state == "shop" and c.break_t == 0.0 and c.goal() == 70, "vai para a loja, meta 70")
	check(c.done_phase == 1, "a fase que fechou foi a 1")
	check(c.on_kill() == "" and c.phase_kills == 0, "mortes antes da loja não contam")
	check(c.tick(10.0) == "" and c.state == "shop", "a loja não anda sozinha")
	c.leave_shop()
	check(c.state == "break" and c.break_t == 6.0, "sair da loja começa a pausa de 6 s")
	# rajada: mortes a mais na pausa não contam
	check(c.on_kill() == "" and c.on_kill() == "", "mortes na pausa não fazem nada")
	check(c.phase_kills == 0, "mortes na pausa não contam para a fase seguinte")
	check(c.tick(5.9) == "" and c.state == "break", "a pausa ainda não acabou")
	check(c.done_phase == 1, "na pausa a fase fechada continua valendo")
	check(c.tick(0.2) == "fight" and c.state == "fight" and c.break_t == 0.0, "a pausa acaba")
	check(c.done_phase == 0, "a fase seguinte começa sem fase fechada")
	check(c.tick(0.0) == "", "depois não avisa de novo")
	check(absf(c.time - 16.1) < 0.001, "o tempo soma a espera da loja e a pausa (%.2f)" % c.time)
	c.leave_shop()
	check(c.state == "fight" and c.break_t == 0.0, "sair da loja fora da loja não muda nada")

func _test_win_and_limits() -> void:
	var c := Campaign.new()
	c.start(7)
	var ev := ""
	for i in 249:
		ev = c.on_kill()
	check(ev == "kill", "a 249ª ainda é 'kill'")
	check(c.remaining() == 1, "falta 1")
	check(c.on_kill() == "rescue" and c.state == "rescue", "a 250ª abre o resgate, não a vitória")
	check(c.done_phase == 7 and c.rescue_left == 60.0, "a fase 7 fecha completa e o relógio do resgate começa")
	check(c.on_kill() == "rescue_kill" and c.phase_kills == 250, "no resgate, a morte só chama mais")
	c.finish()
	check(c.state == "won", "finish() é a vitória")
	check(c.on_kill() == "", "depois de ganhar, nada")
	var t := c.time
	check(c.tick(5.0) == "" and c.time == t, "o tempo para na vitória")
	c.done_phase = 2
	c.start(3)
	check(c.done_phase == 0, "start zera a fase fechada")
	c.start(0)
	check(c.phase == 1, "start(0) é a fase 1")
	c.start(9)
	check(c.phase == 7 and c.phase_kills == 0 and c.called == 0 and c.state == "fight", "start(9) é a fase 7")

## Na fase com boss, o último infectado não fecha a fase: quem fecha é a morte do boss.
func _test_boss() -> void:
	check(Phases.boss_of(3) == "abominacao", "a fase 3 tem o Abominação")
	check(Phases.boss_of(6) == "rei_dos_esporos", "a fase 6 tem o Rei dos Esporos")
	check(Phases.boss_of(2) == "" and Phases.boss_of(7) == "" and Phases.boss_of(99) == "", "as outras não têm (por enquanto)")
	var rei := Campaign.new()
	rei.start(6)
	for i in 199:
		rei.on_kill()
	check(rei.on_kill() == "boss" and rei.state == "boss" and rei.phase_kills == 200, "fase 6: o 200º kill chama o Rei")
	var c := Campaign.new()
	c.start(3)
	for i in 99:
		c.on_kill()
	check(c.on_kill() == "boss" and c.state == "boss", "o 100º kill chama o boss")
	check(c.phase == 3 and c.phase_kills == 100 and c.remaining() == 0 and c.done_phase == 0, "a fase 3 ainda não fechou")
	check(c.on_kill() == "" and c.phase_kills == 100, "metade rastejando que morre na luta não conta")
	check(c.take(5) == 0, "na luta ninguém mais nasce")
	var t := c.time
	check(c.tick(1.0) == "" and is_equal_approx(c.time, t + 1.0), "na luta o tempo conta")
	check(c.on_boss_killed() == "phase_done", "o boss morto fecha a fase")
	check(c.done_phase == 3 and c.phase == 4 and c.phase_kills == 0 and c.called == 0 and c.state == "shop", "e vai para a loja da fase 4")
	check(c.on_boss_killed() == "" and c.phase == 4, "fora da luta, boss morto não faz nada")
	c.start(2)
	for i in 69:
		c.on_kill()
	check(c.on_kill() == "phase_done", "a fase 2 fecha no último infectado, sem boss")
	c.start(3)
	c.skip_to_boss()
	check(c.state == "boss" and c.phase_kills == 100 and c.called == 100, "3b: começa já na luta")
	c.start(2)
	c.skip_to_boss()
	check(c.state == "fight" and c.phase_kills == 0, "sem boss, 3b não faz nada")

func _test_boss_args() -> void:
	var ms: GDScript = load("res://scripts/main.gd")
	check(ms.parse_phase_arg(PackedStringArray(["--fase=3b"])) == 3, "3b é a fase 3")
	check(ms.has_phase_arg(PackedStringArray(["--fase=3b"])), "3b é um teste de fase")
	check(ms.wants_boss_arg(PackedStringArray(["--fase=3b"])), "3b pede o boss")
	check(ms.wants_boss_arg(PackedStringArray(["--fase=6b"])) and ms.parse_phase_arg(PackedStringArray(["--fase=6b"])) == 6, "6b pede o Rei dos Esporos na fase 6")
	check(ms.parse_phase_arg(PackedStringArray(["--fase=3B"])) == 3 and ms.wants_boss_arg(PackedStringArray(["--fase=3B"])), "3B maiúsculo vale igual")
	for c in [["--fase=3b2", 3], ["--fase=6B2", 6]]:
		var two := PackedStringArray([c[0]])
		check(ms.parse_phase_arg(two) == c[1] and ms.wants_boss_arg(two), "%s pede o boss da fase %d" % c)
		check(ms.has_method("wants_two_guns_arg") and ms.call("wants_two_guns_arg", two), "%s pede as duas armas" % c[0])
	for v in ["--fase=3b", "--fase=6b", "--fase=2b2", "--fase=7r", "--fase=32"]:
		check(ms.has_method("wants_two_guns_arg") and not ms.call("wants_two_guns_arg", PackedStringArray([v])), "%s não pede as duas armas" % v)
	var rescue := PackedStringArray(["--fase=7r"])
	check(ms.parse_phase_arg(rescue) == 7 and ms.has_phase_arg(rescue) and ms.wants_rescue_arg(rescue), "7r é a fase 7 pedindo o resgate")
	check(not ms.wants_boss_arg(rescue), "7r não pede boss")
	check(not ms.wants_rescue_arg(PackedStringArray(["--fase=6r"])) and not ms.wants_rescue_arg(PackedStringArray(["--fase=7"])), "6r e 7 não pedem o resgate")
	for args in [["--fase=3"], ["--fase=2b"], ["--fase=xb"]]:
		check(not ms.wants_boss_arg(PackedStringArray(args)), "%s não pede boss" % str(args))
