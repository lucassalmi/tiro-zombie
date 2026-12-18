class_name CinemaOverlay
extends CanvasLayer
## As faixas pretas, o branco, o escuro e o texto do fim da cena final (por cima do HUD). Levado do `_overlay` e do `EndCard`
## da prévia. O texto do fim roda no tempo real: a câmera lenta do bombardeio não o atrasa.

const LAYER := 50
const END_SECOND := 0.8 # "VOCÊ SOBREVIVEU" aparece logo depois de "VOCÊ FOI RESGATADO"
const HINT_AFTER := 3.0 # a dica aparece tanto tempo depois que a segunda frase fica inteira
const END_DIM := 0.55 # a arena escurecida embaixo do texto, igual à tela de morte
const WHITE_OPEN := Vector2(0.3, 1.5) # o branco abre entre estes segundos do fim
const TEXT_IN := Vector2(0.6, 1.4) # a primeira frase aparece entre estes
const HINT_FADE := 0.5
const FIRST_SIZE := 36.0
const SECOND_SIZE := 64.0
const HINT_SIZE := 15.0
const TEXT_Y := 0.4 # da altura da tela
const FIRST_LIFT := 68.0

const FIRST_LINE := "VOCÊ FOI RESGATADO"
const SECOND_LINE := "VOCÊ SOBREVIVEU"
const HINT_LINE := "ENTER PARA JOGAR DE NOVO"

var bars := 0.0 # 0 a 1: o quanto as faixas já entraram
var white := 0.0
var dim := 0.0
var first := 0.0 # quanto já apareceu de cada frase, de 0 a 1
var second := 0.0
var hint := 0.0

var _canvas: Control
var _ending := false
var _e := 0.0 # segundos reais desde o `show_end`

func _init() -> void:
	layer = LAYER

func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)

func set_bars(k: float) -> void:
	bars = clampf(k, 0.0, 1.0)

func set_white(a: float) -> void:
	white = clampf(a, 0.0, 1.0)

func set_dim(a: float) -> void:
	dim = clampf(a, 0.0, 1.0)

## O fim começa: o branco abre e aparecem as duas frases e, depois, a dica. As faixas somem junto com o branco.
func show_end() -> void:
	_ending = true
	_e = 0.0
	set_white(1.0)
	_apply_end()

## Verdadeiro só depois que a dica aparece.
func enter_ready() -> bool:
	return _ending and _e >= hint_at()

static func hint_at() -> float:
	return TEXT_IN.y + END_SECOND + HINT_AFTER

func _process(delta: float) -> void:
	if _ending:
		_e += delta / maxf(Engine.time_scale, 0.001)
		_apply_end()
	if _canvas != null:
		_canvas.queue_redraw()

func _apply_end() -> void:
	set_white(1.0 - smoothstep(WHITE_OPEN.x, WHITE_OPEN.y, _e))
	bars = 0.0
	first = smoothstep(TEXT_IN.x, TEXT_IN.y, _e)
	second = smoothstep(TEXT_IN.x + END_SECOND, TEXT_IN.y + END_SECOND, _e)
	hint = clampf((_e - hint_at()) / HINT_FADE, 0.0, 1.0)
	if _e >= hint_at():
		hint = maxf(hint, 0.001)
	set_dim(END_DIM * first)

func _draw_all() -> void:
	var vs := _canvas.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	if dim > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, dim))
	var bar_h := vs.y * Intro.BAR_FRAC * bars
	if bar_h > 0.0:
		var black := Color(0, 0, 0, 1.0 - white) # o branco por cima do preto deixava duas faixas cinza
		_canvas.draw_rect(Rect2(0, 0, vs.x, bar_h), black)
		_canvas.draw_rect(Rect2(0, vs.y - bar_h, vs.x, bar_h), black)
	if white > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, vs), Color(1, 1, 1, white))
	if not _ending:
		return
	var st := HudStyle.stencil()
	var cream := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, first)
	HudStyle.text(_canvas, st, Vector2(0, vs.y * TEXT_Y - FIRST_LIFT * s), FIRST_LINE, roundi(FIRST_SIZE * s), cream, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	var yellow := Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, second)
	HudStyle.text(_canvas, st, Vector2(0, vs.y * TEXT_Y), SECOND_LINE, roundi(SECOND_SIZE * s), yellow, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if hint > 0.0:
		var hint_col := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, hint * 0.7)
		HudStyle.text(_canvas, HudStyle.label(), Vector2(0, vs.y * TEXT_Y + 56.0 * s), HINT_LINE, roundi(HINT_SIZE * s), hint_col, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
