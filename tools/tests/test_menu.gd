extends "res://tools/tests/test_base.gd"
## Testa a tela de escolha de mapa: os cartões, as teclas, o sinal de escolha
## e que o jogo monta o mapa que foi escolhido.

func _key(menu: MapMenu, code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	menu._input(e)

func _initialize() -> void:
	await process_frame
	GameInput.setup()

	# ---- a tela por si ----
	var menu := MapMenu.new()
	get_root().add_child(menu)
	await process_frame
	check(menu._ids.size() == ArenaLayout.MAP_IDS.size(), "um cartão por mapa (%d)" % menu._ids.size())
	for i in menu._ids.size():
		var r := menu.card_rect(i)
		check(r.size.x > 0.0 and r.size.y > 0.0, "cartão %d tem tamanho" % i)
		if i > 0:
			check(r.position.x >= menu.card_rect(i - 1).end.x, "cartão %d não cobre o anterior" % i)
		var info := ArenaLayout.map_info(menu._ids[i])
		check(String(info["nome"]).length() > 3 and String(info["linha"]).length() > 3, "%s tem nome e descrição na tela" % menu._ids[i])

	# setas e números trocam o cartão marcado
	menu._index = 0
	_key(menu, KEY_D)
	check(menu._index == 1, "a seta para a direita vai para o segundo mapa")
	_key(menu, KEY_A)
	check(menu._index == 0, "a seta para a esquerda volta")
	_key(menu, KEY_2)
	check(menu._index == 1, "a tecla 2 marca o segundo mapa")
	_key(menu, KEY_1)
	check(menu._index == 0, "a tecla 1 marca o primeiro mapa")

	# ENTER manda o mapa marcado
	# (lambda em GDScript copia variável local: o resultado vem numa lista)
	var escolhido: Array[String] = []
	menu.chosen.connect(func(id: String) -> void: escolhido.append(id))
	menu._index = 1
	_key(menu, KEY_ENTER)
	check(escolhido == [menu._ids[1]], "ENTER manda o mapa marcado (%s)" % str(escolhido))
	menu.queue_free()
	await process_frame

	# ---- o jogo monta o mapa escolhido ----
	var antes := Main.chosen_map
	Main.chosen_map = "mercado"
	var m1: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(m1)
	await process_frame
	check(m1.needs_menu() == false, "fora da cena do jogo, não pergunta o mapa")
	check(ArenaLayout.map_id() == "mercado", "montou o estacionamento (%s)" % ArenaLayout.map_id())
	check(m1.player.global_position.distance_to(ArenaLayout.spawn_point()) < 0.01, "o soldado nasce no ponto do mapa")
	m1.queue_free()
	await process_frame

	Main.chosen_map = "base"
	var m2: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(m2)
	await process_frame
	check(ArenaLayout.map_id() == "base", "montou a base militar (%s)" % ArenaLayout.map_id())
	check(m2.player.global_position.distance_to(ArenaLayout.spawn_point()) < 0.01, "o soldado nasce no ponto do mapa")
	m2.queue_free()
	await process_frame

	Main.chosen_map = antes
	ArenaLayout.use(antes)
	finish()
