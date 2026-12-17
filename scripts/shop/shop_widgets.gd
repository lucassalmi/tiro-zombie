class_name ShopWidgets
extends RefCounted
## Peças que se repetem na tela da loja: caixa, letra, botão pintado, barra, fita do título e desenhos.
## Medidas em `u`: 1% da largura do desenho aprovado (16 px em 1600x900).

const SAND := Color("#D8D0BB") # fundo das fotos das armas
const CARD_BG := Color(0.08, 0.09, 0.07, 0.88)
const DIM := Color(0.03, 0.04, 0.03, 0.55) # o jogo escurecido atrás da loja
const HOVER_LIGHT := 0.15
const TAPE_TILT := -1.6
# pontas rasgadas da fita (fração da largura e da altura)
const TAPE_SHAPE: Array[Vector2] = [Vector2(0.0, 0.10), Vector2(0.04, 0.0), Vector2(1.0, 0.06), Vector2(0.97, 0.50), Vector2(1.0, 0.96), Vector2(0.03, 1.0), Vector2(0.015, 0.55)]

static func px(u: float, k: float) -> int:
	return maxi(1, roundi(u * k))

static func flat(bg: Color, radius := 0, border := 0, border_color := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.border_color = border_color
	return box

## O quadro escuro dos cartões e da faixa da pistola.
static func card_box(u: float) -> StyleBoxFlat:
	var box := flat(CARD_BG, px(u, 0.5), px(u, 0.15), Color(HudStyle.CREAM, 0.18))
	box.set_content_margin_all(px(u, 0.15)) # o conteúdo não cobre a borda
	return box

static func label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Botão de um dos 4 jeitos: "buy" (amarelo), "outline" (contorno creme), "equipped" (contorno verde, não
## clica) e "poor" (cinza, não clica). Nenhum pega o teclado: só o mouse aperta.
static func button(text: String, kind: String, u: float, font_size: int, pad: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = kind == "equipped" or kind == "poor"
	b.add_theme_font_override("font", HudStyle.stencil())
	b.add_theme_font_size_override("font_size", font_size)
	var bg := Color.TRANSPARENT
	var edge := Color.TRANSPARENT
	var ink := HudStyle.CREAM
	match kind:
		"buy":
			bg = HudStyle.YELLOW
			ink = HudStyle.INK
		"outline":
			edge = HudStyle.CREAM
		"equipped":
			edge = HudStyle.SPORE
			ink = HudStyle.SPORE
		"poor":
			bg = Color(HudStyle.CREAM, 0.12)
			ink = Color(HudStyle.CREAM, 0.55)
	var hover := Color(HudStyle.CREAM, 0.14) if bg.a == 0.0 else bg.lightened(HOVER_LIGHT)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill := hover if state == "hover" or state == "pressed" else bg
		var box := flat(fill, px(u, 0.25), px(u, 0.18) if edge.a > 0.0 else 0, edge)
		box.content_margin_left = pad.x
		box.content_margin_right = pad.x
		box.content_margin_top = pad.y
		box.content_margin_bottom = pad.y
		b.add_theme_stylebox_override(state, box)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(color_name, ink)
	return b

## Abre espaço à direita do texto do botão para um desenho do tamanho `icon`.
static func _room_for_icon(b: Button, icon: float) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := b.get_theme_stylebox(state) as StyleBoxFlat
		box.content_margin_right += icon * 1.5

## O sinal de visto depois de EQUIPADA (a letra do HUD não tem o símbolo).
static func add_check(b: Button, u: float) -> void:
	var icon := float(b.get_theme_font_size("font_size")) * 0.7
	var pad := (b.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_right
	_room_for_icon(b, icon)
	b.draw.connect(func() -> void:
		var at := Vector2(b.size.x - pad - icon, b.size.y * 0.5)
		var line := PackedVector2Array([at, at + Vector2(icon * 0.35, icon * 0.35), at + Vector2(icon, -icon * 0.4)])
		b.draw_polyline(line, HudStyle.SPORE, maxf(2.0, u * 0.18), true))

## O triângulo de "seguir" depois de PRÓXIMA FASE.
static func add_arrow(b: Button) -> void:
	var icon := float(b.get_theme_font_size("font_size")) * 0.7
	var pad := (b.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_right
	_room_for_icon(b, icon)
	b.draw.connect(func() -> void:
		var at := Vector2(b.size.x - pad - icon * 0.8, b.size.y * 0.5)
		var tri := PackedVector2Array([at + Vector2(0.0, -icon * 0.5), at + Vector2(icon * 0.8, 0.0), at + Vector2(0.0, icon * 0.5)])
		b.draw_colored_polygon(tri, HudStyle.INK))

## Barra de FORÇA e PENTE, cheia até `ratio`.
static func bar(ratio: float, height: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := flat(Color(HudStyle.CREAM, 0.15), height / 2)
	var fill := flat(HudStyle.CREAM, height / 2)
	c.draw.connect(func() -> void:
		c.draw_style_box(back, Rect2(Vector2.ZERO, c.size))
		c.draw_style_box(fill, Rect2(0.0, 0.0, c.size.x * clampf(ratio, 0.0, 1.0), c.size.y)))
	return c

## A fita amarela torta com o título, no estilo da fita "INFECTADOS".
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
		var points := PackedVector2Array()
		for p in TAPE_SHAPE:
			points.append(p * c.size)
		c.draw_colored_polygon(points, HudStyle.YELLOW)
		var base := (c.size.y - font.get_height(size)) * 0.5 + font.get_ascent(size)
		c.draw_string(font, Vector2(3.0 * u, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, HudStyle.INK))
	return c

## Fundo areia com a foto da arma no meio, sem esticar.
static func photo(id: String, size: Vector2, u: float, pad: float) -> Panel:
	var back := Panel.new()
	back.custom_minimum_size = size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", flat(SAND, px(u, 0.35)))
	var tex := TextureRect.new()
	tex.texture = load(Shop.icon_path(id))
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(tex)
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(pad))
	return back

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
