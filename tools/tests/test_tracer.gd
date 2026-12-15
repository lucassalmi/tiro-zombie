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

	# estilo do vídeo: risco fino, comprido, ondulado, creme-pêssego
	var rs: Dictionary = Tracer.STYLES["rifle"]
	var ps: Dictionary = Tracer.STYLES["pistol"]
	check(float(rs["bolt_len"]) / float(rs["bolt_width"]) >= 60.0, "M4: traço bem mais comprido que largo")
	check(float(ps["bolt_len"]) / float(ps["bolt_width"]) >= 40.0, "pistola: traço bem mais comprido que largo")
	check(float(ps["bolt_width"]) > float(rs["bolt_width"]), "pistola mais grossa que a M4")
	check(Tracer.WAVE_AMPLITUDE <= 0.1, "ondulação pequena (%.3f m)" % Tracer.WAVE_AMPLITUDE)
	check(Tracer.HEAD_EDGE.g >= 0.6 * Tracer.HEAD_EDGE.r, "borda pêssego, não vermelho fogo")
	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", false)
	var seed_a := t.wave_seed
	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", false)
	check(t.wave_seed != seed_a, "cada tiro sorteia uma curva diferente")
	var seeds := {}
	for i in 20:
		t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle", false)
		seeds[t.wave_seed] = true
	check(seeds.size() >= 15, "rajada de 20 tiros dá curvas variadas (%d)" % seeds.size())

	t.queue_free()
	other.queue_free()
	await process_frame
	finish()
