extends "res://tools/tests/test_base.gd"
## A tela da loja: cartões, textos, botões, pistola, medidas em 3 resoluções e fechar.
## Rodar com: --fixed-fps 60

# as três do plano e duas janelas baixas, de quando se arrasta a borda
const SIZES := [Vector2(1600, 900), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1080), Vector2(1280, 600), Vector2(1920, 500)]

const ShopSlots := preload("res://scripts/shop/shop_slots.gd")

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
	await _test_slots()
	await _test_slot_sizes()
	await _test_replace()
	await _test_gear()
	await _test_vest_squares()
	_test_bars()
	await _test_motion_cut()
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
	check(view.pistol_button == null and view.pistol_action == "nível 2 na loja da fase 7", "pistola: %s" % view.pistol_action)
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
		for id in view.gear.panels:
			boxes[id] = view.gear.panels[id]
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

## Os quadros "ARMA 1" e "ARMA 2": quando aparecem, o que mostram e o clique.
func _test_slots() -> void:
	var shop: Shop = main.shop
	main.close_shop()
	main.start_at_shop(2)
	await _until_open()
	check(view.slots == null, "antes da loja da fase 3 não há quadros")
	main.close_shop()
	main.start_at_shop(3)
	await _until_open()
	shop.extra_slot = false
	shop.owned.assign(["rifle"])
	p.set_primaries(["rifle"])
	shop.money = 900
	main.shop_changed.emit()
	await _frames(2)
	check(view.slots != null and view.slots.boxes.size() == 2, "dois quadros na loja 3")
	check(_texts(view.slots.boxes[0]) == ["ARMA 1", "TECLA 2", "M4"], "quadro 1: %s" % [_texts(view.slots.boxes[0])])
	check(_texts(view.slots.boxes[1]) == ["ARMA 2", "TECLA 3", "LEVE MAIS UMA", "2 principais + a pistola"], "quadro 2 à venda: %s" % [_texts(view.slots.boxes[1])])
	check(view.slots.buy_button.disabled and view.slots.buy_button.text == "SEM $ SUFICIENTES", "sem dinheiro o botão fica apagado")
	check(not view.slots.is_picked(0) and not view.slots.is_picked(1), "com um espaço só, nenhum quadro é marcado")
	check(_card("rifle").button.text == "EQUIPADA", "sem o espaço o cartão diz EQUIPADA")
	shop.money = 3000
	main.shop_changed.emit()
	await _frames(2)
	check(view.slots.buy_button.text == "COMPRAR $1.000" and not view.slots.buy_button.disabled, "botão de comprar o espaço")
	await _click(view.slots.buy_button.get_global_rect().get_center())
	await _frames(2)
	check(shop.extra_slot and shop.money == 2000 and shop.slot == 1, "o clique compra o espaço (%d)" % shop.money)
	check(view.slots.buy_button == null and view.slots.is_picked(1) and not view.slots.is_picked(0), "o quadro 2 fica escolhido")
	check(_texts(view.slots.boxes[1]) == ["ARMA 2", "TECLA 3", "ESCOLHA UMA ARMA"], "quadro 2 vazio: %s" % [_texts(view.slots.boxes[1])])
	check(_card("rifle").button.text == "ARMA 1" and _card("rifle").button.disabled, "a M4 vira ARMA 1 (%s)" % _card("rifle").button.text)
	_card("ak").button.pressed.emit()
	await _frames(2)
	check(_texts(view.slots.boxes[1]) == ["ARMA 2", "TROCAR ESTA", "AK-47"], "quadro 2 com a AK: %s" % [_texts(view.slots.boxes[1])])
	check(_card("ak").button.text == "ARMA 2" and _card("ak").state == "equipped" and _card("rifle").button.text == "ARMA 1", "os cartões dizem o espaço")
	await _click(view.slots.boxes[0].get_global_rect().get_center())
	await _frames(2)
	check(shop.slot == 0 and view.slots.is_picked(0) and not view.slots.is_picked(1), "clicar no quadro 1 o escolhe (%d)" % shop.slot)
	await _click(view.slots.boxes[1].get_global_rect().get_center())
	await _frames(2)
	check(shop.slot == 1 and view.slots.is_picked(1), "e no 2")
	var buttons := view.find_children("*", "Button", true, false)
	check(buttons.all(func(b: Button) -> bool: return b.focus_mode == Control.FOCUS_NONE), "Enter e Espaço não apertam os quadros")

## Os textos escritos dentro de um quadro, na ordem.
func _texts(box: Control) -> Array:
	return box.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)

## Nada sai da tela nem se cobre com os nomes mais compridos nos dois espaços e 6 cartões.
func _test_slot_sizes() -> void:
	var shop: Shop = main.shop
	main.close_shop()
	main.start_at_shop(7)
	await _until_open()
	shop.owned.assign(Weapons.PRIMARIES)
	shop.money = 14500
	main.shop_reward = 4000 # o subtítulo mais comprido
	var cases := [
		["combate e bullpup grande", true, ["shotgun_combat", "bullpup_big"]],
		["bullpup grande e combate", true, ["bullpup_big", "shotgun_combat"]],
		["espaço vazio", true, ["shotgun_combat"]],
		["à venda", false, ["shotgun_combat"]],
	]
	for case in cases:
		shop.extra_slot = case[1]
		shop.slot = 0
		p.set_primaries(case[2])
		for vs in SIZES:
			view.build(vs)
			await _frames(2)
			var u := minf(HudStyle.scale_for(vs) * ShopView.DESIGN_U, minf(vs.x / 100.0, vs.y / ShopView.DESIGN_HEIGHT))
			var who := "%s, %s" % [case[0], vs]
			var boxes := {"fita": view.title_tape, "dinheiro": view.money_box, "pistola": view.pistol_box, "PRÓXIMA FASE": view.next_button, "subtítulo": view.subtitle_box, "quadro 1": view.slots.boxes[0], "quadro 2": view.slots.boxes[1]}
			for c in view.cards:
				boxes[c.id] = c
			check(view.cards.size() == 6, "%s: 6 cartões" % who)
			for id in view.gear.panels:
				boxes[id] = view.gear.panels[id]
			var cards_end: float = view.cards.reduce(func(low: float, c: ShopCard) -> float: return maxf(low, c.get_global_rect().end.y), 0.0)
			check(view.gear.get_global_rect().position.y - cards_end >= 0.5 * u, "%s: folga entre os cartões e a faixa (%.1f de %.1f)" % [who, view.gear.get_global_rect().position.y - cards_end, 0.5 * u])
			var screen := Rect2(Vector2.ZERO, vs)
			var names: Array = boxes.keys()
			for i in names.size():
				var r: Rect2 = (boxes[names[i]] as Control).get_global_rect()
				check(screen.encloses(r), "%s: %s fica dentro da tela %s" % [who, names[i], r])
				for j in range(i + 1, names.size()):
					var other: Rect2 = (boxes[names[j]] as Control).get_global_rect()
					check(not r.intersects(other), "%s: %s não fica em cima de %s (%s x %s)" % [who, names[i], names[j], r, other])
			for i in 2:
				var box: Control = view.slots.boxes[i]
				var r := box.get_global_rect()
				# o quadro não pode esticar para caber um texto
				check(r.size.x <= ShopSlots.SIZE.x * u + 1.0 and r.size.y <= ShopSlots.SIZE.y * u + 1.0, "%s: o quadro %d não estica (%s, u %.2f)" % [who, i + 1, r.size, u])
				var inside: Array[Node] = box.find_children("*", "Label", true, false)
				if i == 1 and view.slots.buy_button != null:
					inside.append(view.slots.buy_button)
				for t: Control in inside:
					check(r.encloses(t.get_global_rect()), "%s: \"%s\" dentro do quadro %d (%s em %s)" % [who, t.get("text"), i + 1, t.get_global_rect(), r])
	shop.extra_slot = false

## Com os dois espaços cheios, fica claro qual arma sai: o quadro escolhido diz "TROCAR ESTA".
func _test_replace() -> void:
	var shop: Shop = main.shop
	main.close_shop()
	main.start_at_shop(4)
	await _until_open()
	for case in [[0, ["bullpup", "ak"], "rifle"], [1, ["rifle", "bullpup"], "ak"]]:
		var slot: int = case[0]
		shop.extra_slot = true
		shop.owned.assign(["rifle", "ak"])
		p.set_primaries(["rifle", "ak"])
		shop.slot = 1 - slot
		shop.money = 3000
		main.shop_changed.emit()
		await _frames(2)
		await _click(view.slots.boxes[slot].get_global_rect().get_center())
		await _frames(2)
		var other := 1 - slot
		check(_texts(view.slots.boxes[slot])[1] == "TROCAR ESTA", "o quadro %d, escolhido, diz TROCAR ESTA: %s" % [slot + 1, _texts(view.slots.boxes[slot])])
		check(_texts(view.slots.boxes[other])[1] == Shop.slot_key(other), "o outro continua com a tecla: %s" % [_texts(view.slots.boxes[other])])
		for i in 2:
			var pick: Button = view.slots.pick_buttons[i]
			check(pick.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND and pick.get_global_rect().grow(2.0).encloses(view.slots.boxes[i].get_global_rect()), "o quadro %d inteiro é clicável, com a mão" % (i + 1))
		_card("bullpup").button.pressed.emit()
		await _frames(2)
		check(p.primaries == Array(case[1], TYPE_STRING, &"", null), "com o espaço %d escolhido, a Bullpup troca só ele (%s)" % [slot + 1, str(p.primaries)])
		check(shop.owned.has(case[2]) and _card(case[2]).state == "equip" and _card(case[2]).button.text == "EQUIPAR", "a substituída continua comprada: %s" % _card(case[2]).button.text)
		_card(case[2]).button.pressed.emit()
		await _frames(2)
		check(p.primaries == (["rifle", "ak"] as Array[String]) and shop.money == 0, "e volta de graça (%s, $%d)" % [str(p.primaries), shop.money])
	p.set_primaries(["rifle"])
	shop.slot = 1
	main.shop_changed.emit()
	await _frames(2)
	check(_texts(view.slots.boxes[1]) == ["ARMA 2", "TECLA 3", "ESCOLHA UMA ARMA"] and _texts(view.slots.boxes[0])[1] == "TECLA 2", "com o espaço vazio escolhido ninguém diz TROCAR ESTA")
	shop.extra_slot = false
	shop.slot = 0

## Molotov, mina e colete: três quadros ao lado da pistola, só com foto, nome, quadradinhos e botões.
func _test_gear() -> void:
	var shop: Shop = main.shop
	main.close_shop()
	main.start_at_shop(4)
	await _until_open()
	shop.stock = {"molotov": 0, "mina": 0}
	shop.carried = ""
	p.armor = 0.0
	shop.money = 1100
	main.shop_changed.emit()
	await _frames(2)
	var gear: Control = view.gear
	check(gear.panels.keys() == ["molotov", "mina", "colete"], "três quadros %s" % [gear.panels.keys()])
	check(_texts(gear.panels["molotov"]) == ["MOLOTOV"], "sem texto explicando: %s" % [_texts(gear.panels["molotov"])])
	check(gear.buy_buttons["molotov"].text == "COMPRAR $250" and gear.buy_buttons["colete"].text == "COMPRAR $500", "preços")
	check(not gear.carry_buttons.has("molotov"), "sem nenhum, não há LEVAR")
	gear.buy_buttons["molotov"].pressed.emit()
	await _frames(2)
	gear = view.gear
	check(shop.money == 850 and shop.stock["molotov"] == 1 and shop.carried == "molotov", "comprou o molotov no clique")
	check(_texts(gear.panels["molotov"]) == ["MOLOTOV", "TECLA F"], "o levado diz a tecla: %s" % [_texts(gear.panels["molotov"])])
	check(gear.carry_buttons["molotov"].text == "LEVANDO" and gear.carry_buttons["molotov"].disabled, "LEVANDO")
	gear.buy_buttons["mina"].pressed.emit()
	await _frames(2)
	gear = view.gear
	check(shop.carried == "mina" and gear.carry_buttons["molotov"].text == "LEVAR" and not gear.carry_buttons["molotov"].disabled, "comprar a mina passa a levá-la")
	await _click_after_frames(gear.carry_buttons["molotov"])
	gear = view.gear
	check(shop.carried == "molotov", "LEVAR troca (%s)" % shop.carried)
	gear.buy_buttons["colete"].pressed.emit()
	await _frames(2)
	gear = view.gear
	check(p.armor == 50.0 and shop.money == 50 and gear.buy_buttons["colete"].text == "CHEIO" and gear.buy_buttons["colete"].disabled, "vestiu o colete (%s)" % gear.buy_buttons["colete"].text)
	check(gear.buy_buttons["mina"].disabled and gear.buy_buttons["mina"].text == "SEM $ SUFICIENTES", "sem dinheiro")
	shop.stock = {"molotov": 3, "mina": 3}
	shop.money = 9000
	p.armor = 20.0
	main.shop_changed.emit()
	for vs in SIZES:
		view.build(vs)
		await _frames(2)
		gear = view.gear
		var right := 0.0
		for id in gear.panels:
			var r: Rect2 = gear.panels[id].get_global_rect()
			right = maxf(right, r.end.x)
			for c: Control in gear.panels[id].find_children("*", "Button", true, false) + gear.panels[id].find_children("*", "Label", true, false):
				check(r.encloses(c.get_global_rect()), "%s: \"%s\" dentro do quadro %s" % [vs, c.get("text"), id])
		check(right < view.next_button.get_global_rect().position.x, "%s: a faixa acaba antes do PRÓXIMA FASE" % vs)
	check(gear.buy_buttons["molotov"].text == "CHEIO", "com 3, CHEIO")
	shop.money = 100
	shop.stock = {"molotov": 1, "mina": 1}
	shop.carried = "molotov"
	main.shop_changed.emit()
	for vs in SIZES:
		view.build(vs)
		await _frames(2)
		var u := minf(HudStyle.scale_for(vs) * ShopView.DESIGN_U, minf(vs.x / 100.0, vs.y / ShopView.DESIGN_HEIGHT))
		for id in ["molotov", "mina"]:
			var width: float = view.gear.panels[id].get_global_rect().size.x
			check(width <= view.gear.WIDTHS[id] * u + 1.0, "%s: o quadro %s não estica sem dinheiro (%.0f de %.0f)" % [vs, id, width, view.gear.WIDTHS[id] * u])
	check(view.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "as fotos pequenas usam os mipmaps")

## Quantos quadradinhos estão pintados no quadro do equipamento (4,5 = quatro inteiros e um pela metade).
func _painted_squares(id: String) -> float:
	var painted := 0.0
	var square := 0.0
	for c: ColorRect in view.gear.panels[id].find_children("*", "ColorRect", true, false):
		square = maxf(square, c.size.x)
		if c.color == HudStyle.SPORE:
			painted += c.size.x
	return snappedf(painted / square, 0.1)

## Colete quase cheio não pode parecer cheio: a loja ainda cobra $500 por ele.
func _test_vest_squares() -> void:
	var shop: Shop = main.shop
	shop.money = 9000
	shop.stock = {"molotov": 2, "mina": 0}
	var want := {0.0: 0.0, 1.0: 0.5, 10.0: 1.0, 25.0: 2.5, 40.0: 4.0, 41.0: 4.5, 45.0: 4.5, 49.0: 4.5, 49.9: 4.5, 50.0: 5.0}
	for armor: float in want:
		p.armor = armor
		main.shop_changed.emit()
		await _frames(2)
		var squares := _painted_squares("colete")
		check(squares == want[armor], "colete com %.1f: %.1f quadradinhos pintados (esperado %.1f)" % [armor, squares, want[armor]])
		var full: bool = view.gear.buy_buttons["colete"].text == "CHEIO"
		check((squares == 5.0) == full, "colete com %.1f: os 5 cheios só com o botão CHEIO (%s)" % [armor, view.gear.buy_buttons["colete"].text])
	check(_painted_squares("molotov") == 2.0 and _painted_squares("mina") == 0.0, "2 molotovs: 2 quadradinhos inteiros (%.1f); sem mina, nenhum (%.1f)" % [_painted_squares("molotov"), _painted_squares("mina")])

## Barra curta (o PENTE de 6 da escopeta) corta a pintura em vez de espremê-la, senão vira um bloco borrado.
func _test_bars() -> void:
	var paint := Vector2(480, 40)
	for ratio: float in [0.4, 0.5, 0.67, 1.0]:
		check(ShopWidgets.bar_region(ratio, paint) == Rect2(Vector2.ZERO, paint), "barra em %.2f: a pintura inteira, como sempre" % ratio)
	for ratio: float in [0.02, 0.1, 0.13, 0.3]:
		var part := ShopWidgets.bar_region(ratio, paint)
		check(part.position == Vector2.ZERO and part.size.y == paint.y, "barra em %.2f: começa na ponta esquerda e tem a altura toda" % ratio)
		check(is_equal_approx(part.size.x / ratio, paint.x / 0.4), "barra em %.2f: não espreme mais que a de 0,4 (usa %.0f de 480)" % [ratio, part.size.x])

## Loja abrindo com a garrafa ou a mina ainda na mão: nada se gasta nem se duplica.
func _test_motion_cut() -> void:
	var shop: Shop = main.shop
	for kind in [["molotov", "throw", "mina"], ["mina", "place", "molotov"]]:
		main.close_shop()
		main.start_phase(4)
		main.pending = 0
		await _frames(40)
		shop.stock = {"molotov": 0, "mina": 0}
		shop.stock[kind[2]] = 2
		shop.carried = kind[0]
		p.gear = kind[0]
		p.gear_count = 3
		if kind[1] == "throw":
			p._start_throw("molotov")
		else:
			p.state = "place"
			p._place_t = 0.0
			p._threw = false
		main.open_shop()
		shop.carry(kind[2])
		main.close_shop()
		await _frames(60)
		check(shop.stock[kind[0]] == 3 and p.gear == kind[2] and p.gear_count == 2,
			"%s cortado pela loja: nada some nem dobra (posto %s, na mão %s %d)" % [kind[0], shop.stock, p.gear, p.gear_count])

func _click_after_frames(b: Button) -> void:
	await _frames(2)
	await _click(b.get_global_rect().get_center())
	await _frames(2)
