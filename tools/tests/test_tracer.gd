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
	# o rastro da brasa dura 0,28 s depois de chegar (chegou há ~0,01 s)
	t.advance(0.19)
	check(t.is_active(), "rastro ainda aceso aos 0,2 s")
	t.advance(0.1)
	check(not t.is_active(), "traço inativo depois do rastro sumir (0,3 s)")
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

	# fino, estilo brasa (pedido do Lucas, 23/12); a pistola fica abaixo da escopeta por escolha dele, não pelo calibre
	var rs: Dictionary = Tracer.STYLES["rifle"]
	var ps: Dictionary = Tracer.STYLES["pistol"]
	check(float(rs["bolt_len"]) / float(rs["bolt_width"]) >= 60.0, "M4: traço bem mais comprido que largo")
	check(float(ps["bolt_len"]) / float(ps["bolt_width"]) >= 40.0, "pistola: traço bem mais comprido que largo")
	var order: Array = ["pistol", "pellet", "rifle", "rifle_762", "rifle_big"]
	for i in order.size() - 1:
		check(float(Tracer.STYLES[order[i]]["bolt_width"]) < float(Tracer.STYLES[order[i + 1]]["bolt_width"]), "%s mais fino que %s" % [order[i], order[i + 1]])
	check(float(ps["trail_width"]) <= float(Tracer.STYLES["pellet"]["trail_width"]), "pistola: rastro não passa o da escopeta")
	check(float(rs["bolt_width"]) >= 0.028 and float(rs["bolt_width"]) <= 0.036 and float(rs["bolt_len"]) >= 4.0, "M4: traço fino com cauda longa")
	check(float(Tracer.STYLES["cine"]["bolt_width"]) <= 0.11, "cinemática: fino também")
	for s in Tracer.STYLES:
		check(float(Tracer.STYLES[s]["trail_width"]) < float(Tracer.STYLES[s]["bolt_width"]), "rastro mais fino que a cabeça (%s)" % s)
	check(Weapons.TABLE["ak"]["tracer"] == "rifle_762", "AK tem o traço do 7,62")
	check(Weapons.TABLE["bullpup"]["tracer"] == "rifle_762" and Weapons.TABLE["bullpup"]["sound"] == "bullpup", "Bullpup normal: traço da AK, som próprio (pedido do Lucas, 20/12)")
	# a Bullpup Grande é a arma mais forte: o traço dela é o maior de todos os da mão do soldado (pedido do usuário)
	check(Weapons.TABLE["bullpup_big"]["tracer"] == "rifle_big", "Bullpup Grande tem o traço próprio")
	var big: Dictionary = Tracer.STYLES["rifle_big"]
	for other_style in ["rifle", "rifle_762", "pistol", "pellet"]:
		check(float(big["bolt_len"]) > float(Tracer.STYLES[other_style]["bolt_len"]), "mais comprido que o traço " + other_style)
	check(float(big["bolt_width"]) <= 0.055, "Bullpup Grande: maior, mas não grossa")
	# a brasa: um desenho só para os dois, e o brilho do estilo multiplica a cabeça
	var head_mat: ShaderMaterial = t._head_mat
	var trail_mat: ShaderMaterial = t._trail_mat
	check(head_mat.shader == trail_mat.shader, "cabeça e rastro usam o mesmo desenho")
	# a fita é somada por cima da cena e é 3x mais larga que o risco: com a neblina aparecia uma faixa cinza em volta
	var mode := head_mat.shader.code.get_slice("render_mode", 1).get_slice(";", 0)
	check(mode.contains("fog_disabled"), "o traço não recebe a neblina do cenário (render_mode:%s)" % mode)
	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "rifle_big", false)
	check(is_equal_approx(float(head_mat.get_shader_parameter("glow")), float(big["glow"])), "o brilho do estilo vai para a cabeça")

	t.launch(Vector3.ZERO, Vector3(0, 0, -10), "cine", true)
	check(is_equal_approx(t._light.light_energy, 3.0), "cinemática: a luz do tiro continua como era")

	_test_follow(t)
	t.queue_free()
	other.queue_free()
	await process_frame
	finish()

## Nos primeiros FOLLOW_TIME s o começo do traço anda com a boca da arma; o ponto de chegada não muda.
func _test_follow(t: Tracer) -> void:
	var tip := Node3D.new()
	get_root().add_child(tip)
	var start := Vector3(0, 1.35, 0)
	var goal := Vector3(0, 1.35, -22)
	tip.position = start
	_calls = 0
	t.launch(start, goal, "rifle", true, _on_arrive, tip)
	tip.position = Vector3(0.2, 1.3, 0.1)
	t.advance(0.01)
	check(t._from.distance_to(tip.position) < 0.001, "o começo do traço segue a boca")
	check((t._from + t._dir * t._dist).distance_to(goal) < 0.001, "a ponta final não muda")
	tip.position = Vector3(0.3, 1.3, 0.2)
	t.advance(0.02)
	check(t._from.distance_to(tip.position) < 0.001, "ainda segue aos 0,03 s")
	var last := tip.position
	tip.position = Vector3(2, 1.3, 2)
	t.advance(0.02)
	check(t._from.distance_to(last) < 0.001, "depois de 0,04 s para de seguir")
	t.advance(0.2)
	t.advance(0.01)
	check(_calls == 1 and is_equal_approx(t.head_distance(), t._dist), "chega uma vez só, no alvo (%d)" % _calls)
	t.advance(1.0)

	# alvo perto: chega no primeiro avanço e o rastro ainda acompanha a boca
	tip.position = start
	_calls = 0
	t.launch(start, Vector3(0, 1.35, -1), "rifle", false, _on_arrive, tip)
	t.advance(0.01)
	tip.position = Vector3(0, 1.35, 0.3)
	t.advance(0.01)
	check(t._from.distance_to(tip.position) < 0.001 and is_equal_approx(t.head_distance(), 1.3), "rastro já chegado: começo na boca, ponta no alvo")
	check(_calls == 1, "e a chegada não é chamada de novo")
	tip.position = Vector3(0, 1.35, -0.9) # o cano passou do ponto em que sobraria um risco
	t.advance(0.01)
	check(t._from.distance_to(Vector3(0, 1.35, 0.3)) < 0.001, "boca colada no alvo: o começo fica onde estava")
	t.advance(1.0)

	# safe_start escolheu outro ponto: não segue
	tip.position = start
	var other_start := Vector3(0, 1.35, -0.5)
	t.launch(other_start, goal, "rifle", true, Callable(), tip)
	tip.position = Vector3(1, 1.35, 0)
	t.advance(0.01)
	check(t._from == other_start, "traço que não nasceu na boca não segue")

	# reaproveitado sem nó, não segue o antigo
	tip.position = start
	t.launch(start, goal, "rifle", true, Callable(), tip)
	t.launch(start, goal, "rifle", true)
	tip.position = Vector3(1, 1.35, 0)
	t.advance(0.01)
	check(t._from == start, "reuso sem nó não segue o antigo")

	# nó tirado da árvore ou liberado no meio
	tip.position = start
	t.launch(start, goal, "rifle", true, Callable(), tip)
	get_root().remove_child(tip)
	t.advance(0.01)
	check(t._from == start, "boca fora da árvore: fica onde está")
	tip.free()
	t.advance(0.01)
	check(t._from == start and t.is_active(), "boca liberada: fica onde está")
	t.advance(1.0)
