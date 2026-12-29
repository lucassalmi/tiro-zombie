class_name ShopCard
extends PanelContainer
## O cartão de uma arma principal: foto, nome, FORÇA, PENTE e o botão. Só mostra; quem decide é o Shop.

# medidas em u: [foto, nome, rótulo, barra, letra do botão, margem lateral, margem em pé, folga do botão]
const BIG := [10.5, 1.9, 1.05, 0.7, 1.35, 1.2, 1.0, 0.55]
const SMALL := [5.6, 1.35, 0.9, 0.45, 1.05, 1.0, 0.5, 0.35]
const OFF_ALPHA := 0.45 # textos e barras do cartão sem dinheiro
const GREY_SHADER := "res://assets/ui/cinza.gdshader"

var id := ""
var state := "" # o do Shop.card_state
var is_new := false
var power_text := ""
var mag_text := ""
var button: Button
var new_tag: Label # null quando a arma não é a novidade da loja
var slot_number := 0 # 1 ou 2: em qual espaço a arma levada está (0 = só há um espaço)

func setup(gun_id: String, card_state: String, new_here: bool, width: float, u: float, compact: bool, number := 0, splattered := false) -> void:
	slot_number = number
	id = gun_id
	state = card_state
	is_new = new_here
	var m: Array = SMALL if compact else BIG
	var w: Dictionary = Weapons.TABLE[id]
	power_text = str(Weapons.power(id))
	mag_text = str(w["mag"])
	custom_minimum_size = Vector2(width, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", ShopWidgets.card_box(u))

	var column := ShopWidgets.box(true, 0)
	add_child(column)
	var photo := ShopWidgets.photo(id, Vector2(0, u * m[0]), u, u * (0.5 if compact else 1.0))
	column.add_child(photo)
	if splattered:
		ShopWidgets.splat(photo, u)
	if is_new:
		new_tag = _new_tag(u)
		photo.add_child(new_tag)

	var pad := ShopWidgets.margin(ShopWidgets.px(u, m[5]), ShopWidgets.px(u, m[6]))
	column.add_child(pad)
	var body := ShopWidgets.box(true, ShopWidgets.px(u, 0.25))
	pad.add_child(body)
	var texts := ShopWidgets.box(true, ShopWidgets.px(u, 0.2))
	body.add_child(texts)
	texts.add_child(ShopWidgets.label(w["name"], ShopWidgets.Paint.bold(), ShopWidgets.px(u, m[1]), HudStyle.CREAM))
	_add_stat(texts, Shop.POWER_LABEL, power_text, float(Weapons.power(id)) / Weapons.max_power(), u, m)
	_add_stat(texts, Shop.MAG_LABEL, mag_text, float(w["mag"]) / Weapons.max_mag(), u, m)

	var kind: String = {"equipped": "equipped", "equip": "outline", "buy": "buy", "poor": "poor"}[state]
	button = ShopWidgets.button(Shop.card_button_text(state, id, slot_number), kind, u, ShopWidgets.px(u, m[4]), Vector2(u * 1.1, u * m[7]))
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(button)
	if state == "equipped":
		ShopWidgets.add_check(button, u)
	if state == "poor": # cartão apagado: foto sem cor, textos e barras fracos
		texts.modulate.a = OFF_ALPHA
		var grey := ShaderMaterial.new()
		grey.shader = load(GREY_SHADER)
		(photo.get_child(0) as TextureRect).material = grey
		ShopWidgets.grey_canvas(photo)

## Rótulo à esquerda, número à direita e a barra embaixo.
func _add_stat(into: Control, title: String, value: String, ratio: float, u: float, m: Array) -> void:
	var line := ShopWidgets.box(false, 0)
	var size := ShopWidgets.px(u, m[2])
	var left := ShopWidgets.label(title, ShopWidgets.Paint.bold(), size, Color(HudStyle.CREAM, 0.8))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	line.add_child(ShopWidgets.label(value, ShopWidgets.Paint.bold(), size, Color(HudStyle.CREAM, 0.8)))
	into.add_child(line)
	into.add_child(ShopWidgets.bar(ratio, ShopWidgets.px(u, m[3])))

## A etiqueta vermelha torta no canto da foto.
func _new_tag(u: float) -> Label:
	var tag := ShopWidgets.label(Shop.NEW_TAG, ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.1), Color.WHITE)
	var box := ShopWidgets.Paint.style("vermelho", u * 0.15)
	box.content_margin_left = u * 0.7
	box.content_margin_right = u * 0.7
	box.content_margin_top = u * 0.2
	box.content_margin_bottom = u * 0.2
	tag.add_theme_stylebox_override("normal", box)
	# presa no canto de cima à direita: cresce para a esquerda, qualquer que seja a largura do texto
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.offset_right = -u
	tag.offset_left = -u
	tag.offset_top = u * 0.7
	tag.resized.connect(func() -> void: tag.pivot_offset = tag.size * 0.5)
	tag.rotation_degrees = 4.0
	return tag
