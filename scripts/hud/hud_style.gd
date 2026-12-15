class_name HudStyle
extends RefCounted
## Cores, letras e tamanhos do HUD "quarentena". Cada cor tem um significado só.

const CREAM := Color("#EFE9DC") # normal
const YELLOW := Color("#E8B923") # quarentena / algo acontecendo
const RED := Color("#E0433A") # perigo
const DARK_RED := Color("#9C1C14") # número de INFECTADOS
const INK := Color("#1D1604") # texto sobre a fita
const SPORE := Color("#B9C76A") # só os esporos
const TIRED := Color(0.9, 0.5, 0.3) # fôlego travado

const FONT_PATH := "res://assets/fonts/BlackOpsOne-Regular.ttf"

static var _stencil: Font
static var _label: Font

## Letra de estêncil (Black Ops One): só números grandes e títulos.
static func stencil() -> Font:
	if _stencil == null:
		if ResourceLoader.exists(FONT_PATH):
			var f := load(FONT_PATH) as FontFile
			if f:
				var copy := f.duplicate() as FontFile
				copy.fallbacks = [ThemeDB.fallback_font]
				_stencil = copy
		if _stencil == null:
			push_warning("Letra do HUD não encontrada: " + FONT_PATH)
			_stencil = ThemeDB.fallback_font
	return _stencil

## Letra simples com um pouco de espaço entre as letras: rótulos e descrições.
static func label() -> Font:
	if _label == null:
		var v := FontVariation.new()
		v.base_font = ThemeDB.fallback_font
		v.spacing_glyph = 2
		_label = v
	return _label

## Escala dos tamanhos (os valores do plano são para 1600x900).
static func scale_for(vs: Vector2) -> float:
	return clampf(vs.y / 900.0, 0.75, 1.6)

## Texto com sombra preta (60% do alfa) deslocada (2, 2).
static func text(ci: CanvasItem, font: Font, pos: Vector2, t: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	ci.draw_string(font, pos + Vector2(2, 2), t, align, width, size, Color(0, 0, 0, col.a * 0.6))
	ci.draw_string(font, pos, t, align, width, size, col)
