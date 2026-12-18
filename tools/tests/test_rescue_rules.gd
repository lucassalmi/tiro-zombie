extends "res://tools/tests/test_base.gd"
## As regras do resgate (sem cena): canto sorteado, textos da fita e da morte, a campanha no resgate, os 4 cantos e o 7r.

func _initialize() -> void:
	_test_corner()
	_test_tape()
	_test_death()
	_test_campaign()
	_test_other_phases()
	_test_args()
	_test_heli_corners()
	finish()

func _test_corner() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in ArenaLayout.HELI_CORNERS.size():
		var seen := {}
		var never_same := true
		for i in 400:
			var c := RescueRules.pick_corner(rng, ArenaLayout.HELI_CORNERS[k]["mast"])
			seen[c] = true
			never_same = never_same and c != k
		check(never_same, "o canto %d nunca sai com o soldado em cima dele" % k)
		check(seen.size() == 3, "os outros 3 cantos saem todos (%d)" % seen.size())

func _rescue_camp() -> Campaign:
	var c := Campaign.new()
	c.start(7)
	c.skip_to_rescue()
	return c

func _test_tape() -> void:
	var c := _rescue_camp()
	for left in [60.0, 58.5]:
		c.rescue_left = left
		check(RescueRules.tape_text(c) == "", "com %.1f s a fita mostra 250/250" % left)
	c.rescue_left = 57.9
	check(RescueRules.tape_text(c) == "RESGATE · 0:58", "57,9 s é 0:58")
	c.rescue_left = 22.2
	check(RescueRules.tape_text(c) == "RESGATE · 0:23", "22,2 s é 0:23, igual à tela de morte")
	c.rescue_left = 0.4
	check(RescueRules.tape_text(c) == "RESGATE · 0:01", "0,4 s é 0:01")
	c.land()
	check(RescueRules.tape_text(c) == "CORRA PARA O HELICÓPTERO", "pousado, corra")
	var f := Campaign.new()
	check(RescueRules.tape_text(f) == "", "fora do resgate, vazio")

func _test_death() -> void:
	check(RescueRules.death_text(22.2, false) == "RESGATE · FALTAVAM 23s", "faltavam 23s")
	check(RescueRules.death_text(0.5, false) == "RESGATE · FALTAVA 1s", "faltava 1s")
	check(RescueRules.death_text(0.0, false) == "RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO", "tempo zero")
	check(RescueRules.death_text(30.0, true) == "RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO", "pousado")

func _test_campaign() -> void:
	var c := Campaign.new()
	c.start(7)
	c.phase_kills = 249
	check(c.on_kill() == "rescue" and c.state == "rescue", "o 250º abre o resgate")
	check(is_equal_approx(c.rescue_left, 60.0) and not c.landed, "60 s e ainda no ar")
	check(HudTape.row_numbers(c) == [7, 250, 250], "a fita fica 7, 250, 250")
	check(c.on_kill() == "rescue_kill" and c.phase_kills == 250, "depois, rescue_kill sem mexer na fase")
	var called := c.called
	check(c.take(12) == 12 and c.called == called and c.rescue_called == 12, "take(12) chama 12 e não mexe no called da fase")
	var total := 12
	while true:
		var k := c.take(2)
		if k == 0:
			break
		total += k
	check(total == RescueRules.TOTAL and c.take(2) == 0, "o total para em 450 (%d)" % total)
	var t := c.time
	c.tick(70.0)
	check(c.rescue_left == 0.0 and is_equal_approx(c.time, t + 70.0), "o relógio do resgate não passa de 0 e o tempo conta")
	c.start_ending()
	check(c.state == "ending" and c.take(2) == 0, "ending não chama ninguém")
	c.finish()
	check(c.state == "won" and c.take(2) == 0, "won também não")
	c.start(7)
	check(c.rescue_left == 0.0 and c.rescue_called == 0 and not c.landed, "start zera o resgate")

func _test_other_phases() -> void:
	for n in range(1, 7):
		var c := Campaign.new()
		c.start(n)
		c.phase_kills = c.goal() - 1
		var ev := c.on_kill()
		var want := "boss" if Phases.boss_of(n) != "" else "phase_done"
		check(ev == want, "fase %d continua fechando com %s" % [n, want])

func _test_args() -> void:
	var ms: GDScript = load("res://scripts/main.gd")
	var a := PackedStringArray(["--fase=7r"])
	check(ms.parse_phase_arg(a) == 7, "7r é a fase 7")
	check(ms.has_phase_arg(a), "7r é uma partida de teste")
	check(ms.wants_rescue_arg(a), "7r pede o resgate")
	check(not ms.wants_rescue_arg(PackedStringArray(["--fase=6r"])), "6r não")
	check(not ms.wants_rescue_arg(PackedStringArray(["--fase=7"])), "7 não")
	check(not ms.wants_boss_arg(a), "7r não pede boss")

func _test_heli_corners() -> void:
	check(ArenaLayout.HELI_CORNERS.size() == 4, "4 cantos")
	var yaws := [135.0, -135.0, -45.0, 45.0]
	for i in 4:
		check(absf(ArenaLayout.HELI_CORNERS[i]["yaw_deg"] - yaws[i]) < 0.01, "giro do canto %d" % i)
		var m: Vector3 = ArenaLayout.HELI_CORNERS[i]["mast"]
		var want := rad_to_deg(atan2(signf(m.z), -signf(m.x)))
		check(absf(wrapf(ArenaLayout.HELI_CORNERS[i]["yaw_deg"] - want, -180.0, 180.0)) < 0.01, "o giro do canto %d vem da regra" % i)
	var rest := ArenaLayout.heli_rest(0)
	check(rest.origin.is_equal_approx(Vector3(18.94, 0, 18.94)), "heli_rest(0) no mastro")
