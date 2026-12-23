extends HBoxContainer
## Os quadros "ARMA 1" e "ARMA 2" no alto da loja: o que se leva em cada espaço, qual está escolhido
## para as compras e, sem o segundo, o botão que o vende. Só mostra; quem decide é o main.

const SIZE := Vector2(16.0, 9.4) # cada quadro, em u
const GAP := 0.8
const PHOTO_HEIGHT := 4.6

var boxes: Array[PanelContainer] = []
var buy_button: Button # null quando o segundo espaço já é do soldado
var pick_buttons: Array[Button] = [] # um por quadro, só com o segundo espaço
var _picked := -1 # o quadro com a borda amarela (-1 = nenhum: só há um espaço)
var _full := false # os dois espaços têm arma: a do escolhido é a que sai numa compra

func setup(main: Node, u: float) -> void:
	add_theme_constant_override("separation", roundi(u * GAP))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var owns_slot: bool = main.shop.extra_slot
	_picked = main.shop.slot if owns_slot else -1
	_full = main.player.primaries.size() == Player.MAX_PRIMARIES
	for i in Player.MAX_PRIMARIES:
		var box := _box(i, u)
		var column: VBoxContainer = box.get_child(0).get_child(0)
		var held: Array[String] = main.player.primaries
		if i == 1 and not owns_slot:
			_offer(main, column, u)
		elif i < held.size():
			column.add_child(ShopWidgets.photo(held[i], Vector2(0, u * PHOTO_HEIGHT), u, u * 0.4))
			column.add_child(_centered(Weapons.TABLE[held[i]]["name"], HudStyle.stencil(), ShopWidgets.px(u, 1.08), HudStyle.CREAM))
		else:
			var empty := _centered(Shop.SLOT_EMPTY, HudStyle.stencil(), ShopWidgets.px(u, 1.15), Color(HudStyle.CREAM, 0.7))
			empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			column.add_child(empty)
		if owns_slot:
			pick_buttons.append(_pick_button(main, i, u))
			box.add_child(pick_buttons[i])

func is_picked(i: int) -> bool:
	return i == _picked

## O quadro escuro com o cabeçalho "ARMA n ... TECLA n+1" (ou "TROCAR ESTA").
func _box(i: int, u: float) -> PanelContainer:
	var box := PanelContainer.new()
	var style := ShopWidgets.card_box(u)
	if i == _picked:
		style.border_color = HudStyle.YELLOW
		style.set_border_width_all(ShopWidgets.px(u, 0.2))
	box.add_theme_stylebox_override("panel", style)
	box.custom_minimum_size = SIZE * u
	add_child(box)
	boxes.append(box)
	var pad := ShopWidgets.margin(ShopWidgets.px(u, 0.45), ShopWidgets.px(u, 0.4))
	box.add_child(pad)
	var column := ShopWidgets.box(true, ShopWidgets.px(u, 0.2))
	pad.add_child(column)
	var header := ShopWidgets.box(false, 0)
	var title := ShopWidgets.label(Shop.slot_title(i), HudStyle.label(), ShopWidgets.px(u, 1.0), HudStyle.YELLOW if i == _picked else Color(HudStyle.CREAM, 0.85))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var replaces := _full and i == _picked
	header.add_child(ShopWidgets.label(Shop.SLOT_REPLACE if replaces else Shop.slot_key(i), HudStyle.label(), ShopWidgets.px(u, 0.85), HudStyle.YELLOW if replaces else Color(HudStyle.CREAM, 0.55)))
	column.add_child(header)
	return box

## O segundo quadro antes da compra.
func _offer(main: Node, column: VBoxContainer, u: float) -> void:
	column.add_child(ShopWidgets.label(Shop.SLOT_OFFER, HudStyle.stencil(), ShopWidgets.px(u, 1.08), HudStyle.CREAM))
	column.add_child(ShopWidgets.label(Shop.SLOT_OFFER_LINE, HudStyle.label(), ShopWidgets.px(u, 0.9), Color(HudStyle.CREAM, 0.8)))
	var state: String = main.shop.slot_state(main.campaign.phase)
	buy_button = ShopWidgets.button(Shop.slot_button_text(state), state, u, ShopWidgets.px(u, 1.1), Vector2(u * 0.9, u * 0.45))
	buy_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	buy_button.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	if state == "buy":
		buy_button.pressed.connect(func() -> void: main.shop_buy_slot())
	column.add_child(buy_button)

## Botão transparente por cima do quadro inteiro: clicar escolhe o espaço.
func _pick_button(main: Node, i: int, u: float) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var clear := ShopWidgets.flat(Color.TRANSPARENT)
	for state in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, clear)
	b.add_theme_stylebox_override("hover", ShopWidgets.flat(Color(HudStyle.CREAM, 0.08), ShopWidgets.px(u, 0.5)))
	b.pressed.connect(func() -> void: main.shop_pick_slot(i))
	return b

func _centered(text: String, font: Font, size: int, color: Color) -> Label:
	var l := ShopWidgets.label(text, font, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
