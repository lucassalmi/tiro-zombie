class_name ShopView
extends Control
## A tela da loja (Vitrine). Lê o estado do jogo e chama as ações do main; não decide regra.
## Cada mudança monta a tela de novo.

const DESIGN_U := 16.0 # 1% da largura do desenho, em 1600x900
const DESIGN_HEIGHT := 56.25 # altura do desenho em u (900 / 16)
const WIDE := 4 # até 4 cartões numa fileira; mais que isso, duas fileiras de 3
const NARROW := 3
# depois de MELHORAR, o botão do próximo nível nasce no mesmo lugar: ignora o segundo clique de um clique duplo
const UPGRADE_GUARD := 0.6
const SLOTS_AT := Vector2(46.9, 2.1) # os quadros das duas armas, entre a fita (e o subtítulo) e o dinheiro
# sem class_name de propósito: o Jogar.bat só lista as classes na primeira vez (cópia já preparada não abriria)
const ShopSlots := preload("res://scripts/shop/shop_slots.gd")
const ShopGear := preload("res://scripts/shop/shop_gear.gd")
const PISTOL_WIDTH := 16.4 # em u
const BACKGROUND := preload("res://assets/ui/shop_background.gdshader")
const SPLAT_CARD := 2 # o respingo de tinta fica num cartão só

var main: Node
var cards: Array[ShopCard] = []
var next_button: Button
var pistol_button: Button # null quando a pistola mostra só texto
var pistol_action := ""
var money_label: Label
var dim: ColorRect # o jogo atrás, pintado
var subtitle_text := ""
var title_tape: Control
var subtitle_box: Control
var money_box: Control
var pistol_box: Control
var slots: ShopSlots # null antes da loja que vende o segundo espaço
var gear: ShopGear # a faixa de baixo: pistola, molotov, mina e colete
var _content: Control
var _upgrade_wait := 0.0

func setup(main_node: Node) -> void:
	main = main_node
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # as fotos encolhidas não serrilham
	visible = false
	main.shop_opened.connect(_open)
	main.shop_changed.connect(_rebuild)
	main.shop_closed.connect(hide)
	get_viewport().size_changed.connect(_rebuild)

func _process(delta: float) -> void:
	_upgrade_wait = maxf(0.0, _upgrade_wait - delta)

func _open() -> void:
	visible = true
	_upgrade_wait = 0.0
	_rebuild()

func _rebuild() -> void:
	if visible:
		build(get_viewport_rect().size)

## Monta a tela inteira para o tamanho vs.
func build(vs: Vector2) -> void:
	position = Vector2.ZERO
	size = vs
	if _content != null:
		_content.queue_free() # nunca free: o build roda dentro do clique de um botão
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	dim = ColorRect.new()
	var paint := ShaderMaterial.new()
	paint.shader = BACKGROUND
	dim.material = paint
	dim.size = vs
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(dim)

	# cabe na largura e na altura: numa janela baixa tudo encolhe junto
	var u := minf(HudStyle.scale_for(vs) * DESIGN_U, minf(vs.x / 100.0, vs.y / DESIGN_HEIGHT))
	var left := (vs.x - 100.0 * u) * 0.5 # em telas mais largas o desenho fica no meio
	_build_title(u, left)
	_build_money(u, left)
	_build_slots(u, left)
	_build_cards(u, left)
	_build_pistol(u, left, vs.y)
	_build_next(u, left, vs.y)

func _build_title(u: float, left: float) -> void:
	title_tape = ShopWidgets.tape(Shop.TITLE, u)
	title_tape.position = Vector2(left + 3.0 * u, 2.6 * u)
	_content.add_child(title_tape)

	var phase: int = main.campaign.phase
	var reward: int = main.shop_reward
	subtitle_text = Shop.subtitle(phase, reward)
	subtitle_box = ShopWidgets.box(false, 0)
	subtitle_box.position = Vector2(left + 3.6 * u, 8.6 * u)
	_content.add_child(subtitle_box)
	var money := "+" + Shop.money_text(reward)
	var parts := subtitle_text.split(money) if reward > 0 else PackedStringArray([subtitle_text])
	for i in parts.size():
		if i > 0: # o dinheiro que entrou, em verde
			subtitle_box.add_child(ShopWidgets.label(money, ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.5), HudStyle.SPORE))
		subtitle_box.add_child(ShopWidgets.label(parts[i], ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.5), Color(HudStyle.CREAM, 0.9)))

func _build_money(u: float, left: float) -> void:
	money_box = ShopWidgets.box(true, 0)
	var small := ShopWidgets.label(Shop.MONEY_LABEL, ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.2), Color(HudStyle.CREAM, 0.75))
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money_box.add_child(small)
	money_label = ShopWidgets.label(Shop.money_text(main.shop.money), HudStyle.stencil(), ShopWidgets.px(u, 3.6), HudStyle.CREAM)
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money_box.add_child(money_label)
	_content.add_child(money_box)
	money_box.position = Vector2(left + 97.0 * u - money_box.get_combined_minimum_size().x, 2.4 * u)

func _build_slots(u: float, left: float) -> void:
	slots = null
	if main.shop.slot_state(main.campaign.phase) == "":
		return
	slots = ShopSlots.new()
	_content.add_child(slots)
	slots.setup(main, u)
	slots.position = Vector2(left + SLOTS_AT.x * u, SLOTS_AT.y * u)

func _build_cards(u: float, left: float) -> void:
	cards.clear()
	var phase: int = main.campaign.phase
	var ids := Shop.for_sale(phase)
	var columns := WIDE if ids.size() <= WIDE else NARROW
	var gap := 1.4 * u
	var width := (94.0 * u - gap * (columns - 1)) / columns
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", roundi(gap))
	grid.add_theme_constant_override("v_separation", roundi(u))
	grid.position = Vector2(left + 3.0 * u, 12.5 * u)
	_content.add_child(grid)
	for id in ids:
		var card := ShopCard.new()
		grid.add_child(card)
		var held: int = main.player.primaries.find(id)
		var number := held + 1 if main.shop.extra_slot else 0
		card.setup(id, main.shop.card_state(id, phase, id if held >= 0 else ""), Shop.is_new(id, phase), width, u, columns == NARROW, number, cards.size() == SPLAT_CARD)
		match card.state:
			"buy":
				card.button.pressed.connect(func() -> void: main.shop_buy(id))
			"equip":
				card.button.pressed.connect(func() -> void: main.shop_equip(id))
		cards.append(card)

## Faixa de baixo. A pistola é sempre do soldado (aqui só melhora); ao lado, os equipamentos.
func _build_pistol(u: float, left: float, height: float) -> void:
	var level: int = main.player.pistol_level
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ShopWidgets.card_box(u))
	panel.custom_minimum_size = Vector2(PISTOL_WIDTH, ShopGear.HEIGHT) * u
	var pad := ShopWidgets.margin(ShopWidgets.px(u, 0.55), ShopWidgets.px(u, 0.5))
	panel.add_child(pad)
	var column := ShopWidgets.box(true, ShopWidgets.px(u, 0.45))
	pad.add_child(column)
	var head := ShopWidgets.box(false, ShopWidgets.px(u, 0.6))
	head.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(head)
	head.add_child(ShopWidgets.photo("pistol", Vector2(5.0, 3.5) * u, u, u * 0.25))
	var names := ShopWidgets.box(true, ShopWidgets.px(u, 0.25))
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	names.add_child(ShopWidgets.label(Weapons.TABLE["pistol"]["name"], ShopWidgets.Paint.bold(), ShopWidgets.px(u, 1.35), HudStyle.CREAM))
	names.add_child(ShopWidgets.label(Shop.pistol_line(level), ShopWidgets.Paint.bold(), ShopWidgets.px(u, 0.95), Color(HudStyle.CREAM, 0.8)))
	var pips := ShopWidgets.box(false, ShopWidgets.px(u, 0.25))
	for i in Weapons.pistol_max_level() + 1:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(1.6, 0.8) * u
		pip.color = HudStyle.SPORE if i <= level else Color(HudStyle.CREAM, 0.2)
		pips.add_child(pip)
	names.add_child(pips)
	column.add_child(_pistol_action(u, level))
	pistol_box = panel
	gear = ShopGear.new()
	_content.add_child(gear)
	gear.setup(main, u, panel)
	gear.position = Vector2(left + 3.0 * u, height - 2.3 * u - gear.get_combined_minimum_size().y)

## Botão de melhorar, ou só o texto quando não há o que vender agora.
func _pistol_action(u: float, level: int) -> Control:
	var state: String = main.shop.pistol_state(level, main.campaign.phase)
	pistol_action = Shop.pistol_action_text(state, level)
	pistol_button = null
	if state == "later" or state == "max":
		var text := ShopWidgets.label(pistol_action, ShopWidgets.Paint.bold(), ShopWidgets.px(u, 0.95), HudStyle.CREAM)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.custom_minimum_size.y = 1.9 * u
		return text
	pistol_button = ShopWidgets.button(pistol_action, "buy" if state == "upgrade" else "poor", u, ShopWidgets.px(u, 0.95), Vector2(u * 0.4, u * 0.32))
	if state == "upgrade":
		pistol_button.pressed.connect(_upgrade_pistol)
	return pistol_button

func _upgrade_pistol() -> void:
	if _upgrade_wait > 0.0:
		return
	_upgrade_wait = UPGRADE_GUARD
	main.shop_upgrade_pistol()

func _build_next(u: float, left: float, height: float) -> void:
	next_button = ShopWidgets.button(Shop.NEXT_BUTTON, "buy", u, ShopWidgets.px(u, 2.2), Vector2(2.6, 1.1) * u)
	ShopWidgets.add_arrow(next_button)
	next_button.pressed.connect(main.close_shop)
	_content.add_child(next_button)
	var need := next_button.get_combined_minimum_size()
	next_button.position = Vector2(left + 97.0 * u - need.x, height - 2.6 * u - need.y)
