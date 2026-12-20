extends "res://tools/tests/test_base.gd"
## Testa o traço de fogo (Tracer): tempo de voo, chegada, cauda atrás do cano, estilos e luz.

var _calls := 0

func _on_arrive() -> void:
	_calls += 1

func _initialize() -> void:
	await process_frame
	var t := Tracer.new()
	get_root().add_child(t)
	await process_frame

	t.launch(Vector3(0, 1.35, 0), Vector3(0, 1.35, -22), "rifle", true, _on_arrive)
	check(absf(t.travel_time() - 0.1) < 0.005, "rifle, 22 m: voo de ~0,1 s (%.3f)" % t.travel_time())
	t.advance(0.05)
	check(absf(t.head_distance() - 11.0) < 0.2, "meio do caminho: cabeça a ~11 m (%.2f)" % t.head_distance())
	check(t.is_active(), "traço ativo no meio do voo")
	check(_calls == 0, "callback ainda não chamado no meio do voo")
	t.advance(0.06)
	check(_calls == 1, "callback chamado uma vez na chegada")
	check(is_equal_approx(t.head_distance(), 22.0), "cabeça parou no alvo")
	t.advance(0.2)
	check(not t.is_active(), "traço inativo depois do rastro sumir")
	check(not t.visible, "traço invisível depois de acabar")
	check(_calls == 1, "callback continua com 1 chamada")

	_calls = 0
	t.launch(Vector3(0, 1.35, 0), Vector3(0, 1.35, -20), "pistol", true, _on_arrive)
	check(absf(t.travel_time() - 0.1) < 0.005, "pistola, 20 m: voo de ~0,1 s (%.3f)" % t.travel_time())
	t.advance(1.0)

	t.launch(Vector3(0, 1.35, 0), Vector3(0, 1.35, -0.5), "rifle", true)
	t.advance(0.001)
	check(t.tail_distance() >= 0.0, "alvo a 0,5 m: cauda não passa para trás do cano")
	t.advance(1.0)

	_calls = 0
	t.launch(Vector3(1, 1.35, 1), Vector3(1, 1.35, 1), "rifle", true, _on_arrive)
	check(t.travel_time() == 0.0, "from == to: tempo de voo zero")
	t.advance(0.016)
	check(_calls == 1, "from == to: callback já no primeiro avanço")
	t.advance(1.0)

	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "pistol", true)
	var other := Tracer.new()
	get_root().add_child(other)
	other.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", true)
	check(t.style == "pistol", "traço da pistola mantém o estilo mesmo com outro de rifle lançado depois")
	check(other.style == "rifle", "o outro traço é de rifle")

	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", false)
	check(not t.has_light(), "use_light falso: sem luz")
	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", true)
	check(t.has_light(), "use_light verdadeiro: com luz")

	# estilo do vídeo: risco reto, fino, comprido, creme-pêssego
	var rs: Dictionary = Tracer.STYLES["rifle"]
	var ps: Dictionary = Tracer.STYLES["pistol"]
	check(float(rs["bolt_len"]) / float(rs["bolt_width"]) >= 60.0, "M4: traço bem mais comprido que largo")
	check(float(ps["bolt_len"]) / float(ps["bolt_width"]) >= 40.0, "pistola: traço bem mais comprido que largo")
	check(float(rs["bolt_width"]) <= 0.055 and float(rs["bolt_width"]) >= 0.04 and float(rs["bolt_len"]) >= 4.0, "M4: traço fino com cauda longa (pedido do Lucas, 20/12)")
	check(float(ps["bolt_width"]) >= 0.035 and float(ps["bolt_width"]) < float(Tracer.STYLES["pellet"]["bolt_width"]) and float(ps["trail_width"]) <= float(Tracer.STYLES["pellet"]["trail_width"]), "pistola: mais fina que a escopeta (pedido do Lucas, 20/12)")
	# a AK é mais grossa que a M4; a pistola fica abaixo da escopeta por escolha do Lucas (não segue o calibre)
	check(Weapons.TABLE["ak"]["tracer"] == "rifle_762", "AK tem o traço do 7,62")
	var w762: float = Tracer.STYLES.get("rifle_762", {}).get("bolt_width", 0.0)
	check(w762 > float(rs["bolt_width"]), "AK mais grossa que a M4")
	check(Weapons.TABLE["bullpup"]["tracer"] == "rifle_762" and Weapons.TABLE["bullpup"]["sound"] == "bullpup", "Bullpup normal: traço da AK, som próprio (pedido do Lucas, 20/12)")
	check(float(Tracer.STYLES["pellet"]["bolt_width"]) >= 0.045 and float(Tracer.STYLES["pellet"]["bolt_width"]) <= 0.05, "escopeta: ~14 cm na tela (pedido do Lucas, 20/12)")
	# a Bullpup Grande é a arma mais forte: o traço dela é o maior de todos os da mão do soldado (pedido do usuário)
	check(Weapons.TABLE["bullpup_big"]["tracer"] == "rifle_big", "Bullpup Grande tem o traço próprio")
	var big: Dictionary = Tracer.STYLES.get("rifle_big", {})
	for other_style in ["rifle", "rifle_762", "pistol", "pellet"]:
		var o: Dictionary = Tracer.STYLES[other_style]
		check(float(big.get("bolt_width", 0.0)) > float(o["bolt_width"]) and float(big.get("bolt_len", 0.0)) > float(o["bolt_len"]), "maior que o traço " + other_style)
	check(float(big.get("bolt_width", 0.0)) <= 0.085, "Bullpup Grande: maior, mas não grossa")
	check(Tracer.HEAD_EDGE.g >= 0.6 * Tracer.HEAD_EDGE.r, "borda pêssego, não vermelho fogo")

	t.queue_free()
	other.queue_free()
	await process_frame
	finish()
