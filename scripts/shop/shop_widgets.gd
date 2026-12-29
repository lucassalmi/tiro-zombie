class_name ShopWidgets
extends RefCounted
## Peças que se repetem na tela da loja: caixa, letra, botão pintado, barra, fita do título e desenhos.
## Medidas em `u`: 1% da largura do desenho aprovado (16 px em 1600x900).

const Paint := preload("res://scripts/shop/shop_paint.gd")
const HOVER_LIGHT := 0.15
const TAPE_TILT := -1.6
static func px(u: float, k: float) -> int:
	return maxi(1, roundi(u * k))

static func flat(bg: Color, radius := 0, border := 0, border_color := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.border_color = border_color
	return box

## O quadro escuro dos cartões e da faixa de baixo.
static func card_box(u: float, picked := false) -> StyleBox:
	return Paint.frame(picked, u * 0.3, px(u, 0.15)) # o conteúdo não cobre a borda

static func label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Botão de um dos 4 jeitos: "buy" (pincelada amarela), "outline" (contorno creme), "equipped" (contorno
## verde, não clica) e "poor" (cinza, não clica). Nenhum pega o teclado: só o mouse aperta.
static func button(text: String, kind: String, u: float, font_size: int, pad: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = kind == "equipped" or kind == "poor"
	b.add_theme_font_override("font", Paint.bold())
	b.add_theme_font_size_override("font_size", font_size)
	var ink: Color = {"buy": HudStyle.INK, "outline": HudStyle.CREAM, "equipped": HudStyle.SPORE, "poor": Color(HudStyle.CREAM, 0.6)}[kind]
	var piece := Paint.button_piece(kind, text)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := Paint.style(piece, u * 0.22)
		if state == "hover" or state == "pressed":
			box.modulate_color = Paint.HOVER
		box.content_margin_left = pad.x + u * 0.15 # as pontas da pincelada são gastas
		box.content_margin_right = pad.x + u * 0.15
		box.content_margin_top = pad.y
		box.content_margin_bottom = pad.y
		b.add_theme_stylebox_override(state, box)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(color_name, ink)
	return b

## Abre espaço à direita do texto do botão para um desenho do tamanho `icon`.
static func _room_for_icon(b: Button, icon: float) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := b.get_theme_stylebox(state)
		box.content_margin_right += icon * 1.5

## O sinal de visto depois de EQUIPADA (a letra do HUD não tem o símbolo).
static func add_check(b: Button, u: float) -> void:
	var icon := float(b.get_theme_font_size("font_size")) * 0.7
	var pad := b.get_theme_stylebox("normal").content_margin_right
	_room_for_icon(b, icon)
	b.draw.connect(func() -> void:
		var at := Vector2(b.size.x - pad - icon, b.size.y * 0.5)
		var line := PackedVector2Array([at, at + Vector2(icon * 0.35, icon * 0.35), at + Vector2(icon, -icon * 0.4)])
		b.draw_polyline(line, HudStyle.SPORE, maxf(2.0, u * 0.18), true))

## O triângulo de "seguir" depois de PRÓXIMA FASE.
static func add_arrow(b: Button) -> void:
	var icon := float(b.get_theme_font_size("font_size")) * 0.7
	var pad := b.get_theme_stylebox("normal").content_margin_right
	_room_for_icon(b, icon)
	b.draw.connect(func() -> void:
		var at := Vector2(b.size.x - pad - icon * 0.8, b.size.y * 0.5)
		var tri := PackedVector2Array([at + Vector2(0.0, -icon * 0.5), at + Vector2(icon * 0.8, 0.0), at + Vector2(0.0, icon * 0.5)])
		b.draw_colored_polygon(tri, HudStyle.INK))

const BAR_WHOLE := 0.4 # daqui para cima a pintura da barra entra inteira

## Barra de FORÇA e PENTE, de ponta gasta, cheia até `ratio`.
static func bar(ratio: float, height: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var tall := c.size.y * 1.6 # a tinta passa um pouco da linha
		var top := (c.size.y - tall) * 0.5
		c.draw_texture_rect(Paint.tex("trilho"), Rect2(0.0, top, c.size.x, tall), false)
		var full := clampf(ratio, 0.0, 1.0)
		var paint := Paint.tex("barra")
		c.draw_texture_rect_region(paint, Rect2(0.0, top, c.size.x * full, tall), bar_region(full, paint.get_size())))
	return c

## O pedaço da pintura que a barra usa: inteira, e cortada nas curtas, que espremida demais vira um borrão.
static func bar_region(ratio: float, paint: Vector2) -> Rect2:
	return Rect2(0.0, 0.0, paint.x * minf(1.0, ratio / BAR_WHOLE), paint.y)

## O título numa pincelada larga e torta.
static func tape(text: String, u: float) -> Control:
	var font := HudStyle.stencil()
	var size := px(u, 3.4)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(text_size.x + 6.0 * u, size + 1.7 * u)
	c.pivot_offset = c.size * 0.5
	c.rotation_degrees = TAPE_TILT
	c.draw.connect(func() -> void:
		c.draw_texture_rect(Paint.tex("titulo"), Rect2(Vector2.ZERO, c.size).grow_individual(0.6 * u, 0.4 * u, 0.6 * u, 0.4 * u), false)
		var base := (c.size.y - font.get_height(size)) * 0.5 + font.get_ascent(size)
		c.draw_string(font, Vector2(3.0 * u, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, HudStyle.INK))
	return c

## A tela pintada com a foto da arma no meio, sem esticar. A grande ganha tinta escorrendo embaixo.
static func photo(id: String, size: Vector2, u: float, pad: float) -> Panel:
	var back := Panel.new()
	back.custom_minimum_size = size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := size.y > 5.0 * u
	var canvas := Paint.style("tela" if big else "tela_pequena", u * 0.06)
	if big:
		canvas.expand_margin_bottom = size.y * 70.0 / 330.0
	back.add_theme_stylebox_override("panel", canvas)
	var tex := TextureRect.new()
	tex.texture = load(Shop.icon_path(id))
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(tex)
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(pad))
	return back

## A mesma tela em cinza, para o que não dá para pagar.
static func grey_canvas(photo_panel: Panel) -> void:
	var canvas := photo_panel.get_theme_stylebox("panel").duplicate() as StyleBoxTexture
	canvas.texture = Paint.tex("tela_cinza")
	photo_panel.add_theme_stylebox_override("panel", canvas)

## O respingo preto no canto de uma tela.
static func splat(photo_panel: Panel, u: float) -> void:
	var drop := TextureRect.new()
	drop.texture = Paint.tex("respingo")
	drop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_panel.add_child(drop)
	drop.anchor_left = 0.56
	drop.anchor_right = 0.98
	drop.anchor_top = 0.45
	drop.anchor_bottom = 1.15

static func margin(x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", x)
	m.add_theme_constant_override("margin_right", x)
	m.add_theme_constant_override("margin_top", y)
	m.add_theme_constant_override("margin_bottom", y)
	return m

static func box(vertical: bool, separation: int) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", separation)
	return b
