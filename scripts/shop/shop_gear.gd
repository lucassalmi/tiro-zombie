extends HBoxContainer
## A faixa de baixo da loja: a pistola e, ao lado, molotov, mina e colete. Só foto, nome, quadradinhos e
## botões; no que vai à fase, "TECLA F". Só mostra; quem decide é o main.

const GAP := 0.8
const HEIGHT := 7.4
const WIDTHS := {"molotov": 15.6, "mina": 15.6, "colete": 13.6} # em u
const PHOTO := Vector2(3.7, 3.5)
const VEST_PIPS := 5
const BUTTON_FONT := 0.95
const TIGHT_FONT := 0.74 # "SEM $ SUFICIENTES" ao lado de LEVAR ou LEVANDO

var panels := {} # id -> PanelContainer
var buy_buttons := {}
var carry_buttons := {} # só molotov e mina, e só quando há algum

func setup(main: Node, u: float, pistol: Control) -> void:
	add_theme_constant_override("separation", roundi(u * GAP))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pistol)
	for id in Shop.GEAR:
		if main.shop.gear_state(id, _have(main, id), main.campaign.phase) != "":
			_build(main, id, u)

func _have(main: Node, id: String) -> float:
	return main.player.armor if id == Shop.VEST else float(main.shop.stock[id])

func _build(main: Node, id: String, u: float) -> void:
	var carried: bool = main.shop.carried == id
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ShopWidgets.card_box(u, carried))
	panel.custom_minimum_size = Vector2(WIDTHS[id], HEIGHT) * u
	add_child(panel)
	panels[id] = panel
	var pad := ShopWidgets.margin(ShopWidgets.px(u, 0.55), ShopWidgets.px(u, 0.5))
	panel.add_child(pad)
	var column := ShopWidgets.box(true, ShopWidgets.px(u, 0.45))
	pad.add_child(column)

	var head := ShopWidgets.box(false, ShopWidgets.px(u, 0.6))
	head.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(head)
	head.add_child(ShopWidgets.photo(id, PHOTO * u, u, u * 0.25))
	var names := ShopWidgets.box(true, ShopWidgets.px(u, 0.25))
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	names.add_child(ShopWidgets.label(id.to_upper(), ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.35), HudStyle.CREAM))
	if carried:
		names.add_child(ShopWidgets.label(Shop.GEAR_KEY, ShopWidgets.Paint.bold(), ShopWidgets.px(u, BUTTON_FONT), HudStyle.YELLOW))
	var have := _have(main, id)
	var total: int = VEST_PIPS if id == Shop.VEST else Shop.GEAR[id]["max"]
	names.add_child(_pips(u, have * total / Shop.GEAR[id]["max"], total, 0.95 if id == Shop.VEST else 1.6))

	var row := ShopWidgets.box(false, ShopWidgets.px(u, 0.4))
	column.add_child(row)
	var state: String = main.shop.gear_state(id, have, main.campaign.phase)
	var tight := state == "poor" and id != Shop.VEST and have > 0
	var font: float = TIGHT_FONT if tight else BUTTON_FONT
	var buy := _button(u, Shop.gear_button_text(state, id), "buy" if state == "buy" else "poor", font)
	if state == "buy":
		buy.pressed.connect(func() -> void: main.shop_buy_gear(id))
	row.add_child(buy)
	buy_buttons[id] = buy
	if id != Shop.VEST and have > 0:
		var carry := _button(u, Shop.CARRYING if carried else Shop.CARRY, "equipped" if carried else "outline", font)
		if not carried:
			carry.pressed.connect(func() -> void: main.shop_carry_gear(id))
		row.add_child(carry)
		carry_buttons[id] = carry

func _button(u: float, text: String, kind: String, font: float) -> Button:
	var pad := u * (0.4 if font == BUTTON_FONT else 0.1)
	var b := ShopWidgets.button(text, kind, u, ShopWidgets.px(u, font), Vector2(pad, u * 0.32))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

## O quadradinho começado fica pela metade: colete quase cheio não pode parecer cheio, que a loja ainda cobra.
func _pips(u: float, filled: float, total: int, width: float) -> Control:
	var pips := ShopWidgets.box(false, ShopWidgets.px(u, 0.25))
	for i in total:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(width, 0.8) * u
		pip.color = HudStyle.SPORE if filled >= i + 1 else Color(HudStyle.CREAM, 0.2)
		if filled > i and filled < i + 1:
			var half := ColorRect.new()
			half.color = HudStyle.SPORE
			half.anchor_right = 0.5
			half.anchor_bottom = 1.0
			pip.add_child(half)
		pips.add_child(pip)
	return pips
