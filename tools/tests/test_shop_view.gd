extends "res://tools/tests/test_base.gd"
## A tela da loja: cartões, textos, botões, pistola, medidas em 3 resoluções e fechar.
## Rodar com: --fixed-fps 60

# as três do plano e duas janelas baixas, de quando se arrasta a borda
const SIZES := [Vector2(1600, 900), Vector2(1280, 720), Vector2(2560, 1080), Vector2(1280, 600), Vector2(1920, 500)]

var main: Node
var p: Player
var view: ShopView

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame

func _until_open() -> void:
	for i in 60:
		if main.shop_open:
			return
		await _frames(1)

func _ids() -> Array:
	return view.cards.map(func(c: ShopCard) -> String: return c.id)

func _card(id: String) -> ShopCard:
	for c in view.cards:
		if c.id == id:
			return c
	return null

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	p = main.player
	view = main.shop_view
	await _frames(5)
	check(not view.visible, "sem loja, a tela fica escondida")
	await _test_content()
	await _test_clicks()
	await _test_double_click()
	await _test_sizes()
	_test_close()
	main.queue_free()
	await process_frame
	finish()

func _test_content() -> void:
	main.start_at_shop(4)
	await _until_open()
	var shop: Shop = main.shop
	shop.money = 3200
	shop.owned.assign(["rifle", "ak"])
	p.give_primary("ak")
	p.pistol_level = 1
	main.shop_changed.emit()
	check(view.visible and view.mouse_filter == Control.MOUSE_FILTER_STOP, "a loja está na tela e segura o mouse")
	check(_ids() == ["rifle", "shotgun", "ak", "bullpup"], "cartões da loja 4 %s" % [_ids()])
	var states := view.cards.map(func(c: ShopCard) -> String: return c.state)
	check(states == ["equip", "buy", "equipped", "buy"], "estados %s" % [states])
	var texts := view.cards.map(func(c: ShopCard) -> String: return c.button.text)
	check(texts == ["EQUIPAR", "COMPRAR $1.000", "EQUIPADA", "COMPRAR $3.000"], "textos dos botões %s" % [texts])
	check(view.cards.map(func(c: ShopCard) -> bool: return c.is_new) == [false, false, false, true], "NOVO só no bullpup")
	check(view.cards.map(func(c: ShopCard) -> String: return c.power_text) == ["289", "320", "324", "361"], "FORÇA dos cartões")
	check(view.cards.map(func(c: ShopCard) -> String: return c.mag_text) == ["30", "6", "30", "40"], "PENTE dos cartões")
	view.build(SIZES[0]) # sem janela a tela é minúscula: mede no tamanho do desenho
	await _frames(2)
	var fresh := _card("bullpup")
	check(fresh.new_tag != null and fresh.get_global_rect().encloses(fresh.new_tag.get_global_rect()), "a etiqueta NOVO fica dentro do cartão (%s em %s)" % [fresh.new_tag.get_global_rect() if fresh.new_tag != null else "sem etiqueta", fresh.get_global_rect()])
	check(view.money_label.text == "$3.200" and view.subtitle_text == "PRÓXIMA: FASE 4", "dinheiro e subtítulo (%s / %s)" % [view.money_label.text, view.subtitle_text])
	check(view.pistol_button == null and view.pistol_action == "nível 2 chega na loja da fase 7", "pistola: %s" % view.pistol_action)
	check(_card("ak").button.disabled, "EQUIPADA não clica")

	shop.money = 2600
	main.shop_changed.emit()
	var bull := _card("bullpup")
	check(bull.state == "poor" and bull.button.disabled and bull.button.text == "SEM $ SUFICIENTES", "sem dinheiro para o bullpup (%s)" % bull.button.text)

func _test_clicks() -> void:
	var shop: Shop = main.shop
	_card("shotgun").button.pressed.emit()
	check(p.primary == "shotgun" and shop.money == 1600 and _card("shotgun").state == "equipped", "comprou a escopeta no clique (%d)" % shop.money)
	shop.money = 3000
	main.shop_changed.emit()
	var buy: Button = _card("bullpup").button
	buy.pressed.emit()
	buy.pressed.emit()
	check(shop.money == 0 and p.primary == "bullpup", "clique repetido cobra uma vez só (%d)" % shop.money)
	_card("rifle").button.pressed.emit()
	check(p.primary == "rifle" and shop.money == 0, "EQUIPAR volta para a M4 de graça")
	p.pistol_level = 0
	shop.money = 800
	main.shop_changed.emit()
	check(view.pistol_button != null and view.pistol_button.text == "MELHORAR $800", "botão de melhorar")
	view.pistol_button.pressed.emit()
	check(p.pistol_level == 1 and shop.money == 0 and view.pistol_button == null, "melhorou a pistola no clique")
	shop.money = 100
	p.pistol_level = 0
	main.shop_changed.emit()
	check(view.pistol_button.disabled and view.pistol_button.text == "SEM $ SUFICIENTES", "sem dinheiro para melhorar")

## Clique de mouse de verdade (apertar e soltar) num ponto da tela.
func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		get_root().push_input(ev)
		await _frames(1)

## Na loja 7 o nível 2 da pistola abre assim que o 1 é comprado, com o botão no mesmo lugar:
## o segundo clique de um clique duplo não pode cobrar.
func _test_double_click() -> void:
	main.close_shop()
	main.start_at_shop(7)
	await _until_open()
	get_root().size = Vector2i(1600, 900)
	var shop: Shop = main.shop
	shop.money = 2300
	p.pistol_level = 0
	main.shop_changed.emit()
	await _frames(2)
	var at: Vector2 = view.pistol_button.get_global_rect().get_center()
	await _click(at)
	check(p.pistol_level == 1 and shop.money == 1500, "o clique de verdade melhora a pistola (nível %d, $%d)" % [p.pistol_level, shop.money])
	await _frames(6)
	await _click(at)
	check(p.pistol_level == 1 and shop.money == 1500, "o segundo clique de um clique duplo não cobra (nível %d, $%d)" % [p.pistol_level, shop.money])
	await _frames(60)
	await _click(view.pistol_button.get_global_rect().get_center())
	check(p.pistol_level == 2 and shop.money == 0, "um clique depois, com calma, compra o nível 2 (nível %d, $%d)" % [p.pistol_level, shop.money])

func _test_sizes() -> void:
	main.close_shop()
	main.start_at_shop(7)
	var shop: Shop = main.shop
	shop.owned.assign(Weapons.PRIMARIES)
	await _until_open()
	for vs in SIZES:
		view.build(vs)
		await _frames(2)
		var boxes := {"fita": view.title_tape, "dinheiro": view.money_box, "pistola": view.pistol_box, "PRÓXIMA FASE": view.next_button, "subtítulo": view.subtitle_box}
		for c in view.cards:
			boxes[c.id] = c
		check(view.cards.size() == 6, "%s: 6 cartões" % vs)
		var screen := Rect2(Vector2.ZERO, vs)
		var names: Array = boxes.keys()
		for i in names.size():
			var r: Rect2 = (boxes[names[i]] as Control).get_global_rect()
			check(screen.encloses(r), "%s: %s fica dentro da tela %s" % [vs, names[i], r])
			for j in range(i + 1, names.size()):
				var other: Rect2 = (boxes[names[j]] as Control).get_global_rect()
				check(not r.intersects(other), "%s: %s não fica em cima de %s (%s x %s)" % [vs, names[i], names[j], r, other])
	var buttons := view.find_children("*", "Button", true, false)
	check(buttons.size() >= 7, "achou os botões (%d)" % buttons.size())
	check(buttons.all(func(b: Button) -> bool: return b.focus_mode == Control.FOCUS_NONE), "Enter e Espaço não apertam nenhum botão")

func _test_close() -> void:
	view.next_button.pressed.emit()
	check(not view.visible and not main.shop_open, "PRÓXIMA FASE fecha a loja")
