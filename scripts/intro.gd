class_name Intro
extends Node
## Abertura da história do fungo (~20 s): a câmera voa sobre a arena, o texto aparece
## letra por letra entre faixas de cinema e a câmera desce até o soldado.
## O main.gd só decide quando ela toca; aqui fica o que se vê e o pulo.

signal finished

const DURATION := 20.0
const BLOCKS := [
	{"start": 0.8, "end": 7.0, "lines": [
		"Dia 41. O fungo tomou a cidade, as pessoas já não são mais as mesmas.",
		"Seu posto base da quarentena caiu, e você está sozinho."]},
	{"start": 7.0, "end": 13.5, "lines": [
		"Cada infectado que morre solta esporos.",
		"E cada esporo solto no ar chama mais atenção ainda dos infectados por perto."]},
	{"start": 13.5, "end": 20.0, "lines": [
		"O resgate está vindo.",
		"Se prepare, recarregue suas armas, esteja atento e sobreviva."]},
]
const SKIP_HINT := "qualquer tecla para pular"

const FONT_PATH := "res://assets/fonts/BlackOpsOne-Regular.ttf"
const CREAM := Color("#EFE9DC")
const TEXT_SIZE := 26
const HINT_SIZE := 14
const TYPE_SPEED := 40.0 # letras por segundo
const BLACK_HOLD := 0.8 # tela toda preta até aqui
const FADE_END := 1.6 # acaba de clarear aqui
const BAR_FRAC := 0.11 # faixa de cinema: parte da altura da tela
const BAR_OUT := 0.8 # as faixas saem nos últimos segundos
const SKIP_BAR_OUT := 0.3 # faixas saem em 0,3 s no pulo
const TEXT_FADE := 0.6
const HINT_AT := 1.5

# Caminho da câmera (a arena tem 56 x 56 m)
const CAM_A := Vector3(-22, 26, 24)
const CAM_B := Vector3(4, 24, 24)
const CAM_C := Vector3(20, 20, 14)
const T_B := 7.0
const T_C := 13.5

class Overlay extends Control:
	var intro: Intro
	func _draw() -> void:
		if intro:
			intro.paint(self)

var main: Node
var t := 0.0 # tempo da cena em segundos (as ferramentas de print mexem aqui)
var _done := false
var _skipped := false
var _out_t := 0.0 # tempo desde o pulo (para as faixas saírem)
var _bars_at_skip := 1.0
var _overlay: Overlay
var _font: Font
var _paras: Dictionary = {} # "bloco:linha:largura" -> TextParagraph

func _ready() -> void:
	_font = ThemeDB.fallback_font
	if ResourceLoader.exists(FONT_PATH):
		var f: Font = load(FONT_PATH)
		if f:
			_font = f
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Overlay.new()
	_overlay.intro = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_overlay)
	_apply_cam()

func _process(delta: float) -> void:
	if _done:
		_out_t += delta
		if _out_t >= SKIP_BAR_OUT:
			queue_free()
		else:
			_overlay.queue_redraw()
		return
	t += delta
	if t >= DURATION:
		_finish()
		return
	_apply_cam()
	_overlay.queue_redraw()

func _input(event: InputEvent) -> void:
	if _done:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton or event is InputEventJoypadButton:
		pressed = event.pressed
	if pressed:
		get_viewport().set_input_as_handled()
		skip()

## Pula a abertura: o jogo volta na hora e as faixas saem em 0,3 s.
func skip() -> void:
	if _done:
		return
	_skipped = true
	_bars_at_skip = _bars_k()
	_finish()

func _finish() -> void:
	_done = true
	finished.emit() # o main põe a câmera na posição normal
	if not _skipped:
		queue_free() # fim natural: as faixas já saíram
	else:
		_overlay.queue_redraw()

func _apply_cam() -> void:
	if main and main.cam and main.player:
		main.cam.global_transform = _cam_at(t)

# ---------------- câmera ----------------

## Posição e direção da câmera no tempo `at` (em segundos da abertura).
func _cam_at(at: float) -> Transform3D:
	var pl: Vector3 = main.player.global_position
	var pos: Vector3
	var look: Vector3
	if at < T_B:
		pos = CAM_A.lerp(CAM_B, at / T_B)
		look = Vector3.ZERO
	elif at < T_C:
		var k := (at - T_B) / (T_C - T_B)
		pos = CAM_B.lerp(CAM_C, k)
		look = Vector3.ZERO.lerp(pl, smoothstep(0.0, 1.0, k))
	else:
		var k := smoothstep(0.0, 1.0, clampf((at - T_C) / (DURATION - T_C), 0.0, 1.0))
		pos = CAM_C.lerp(pl + main.CAM_OFFSET, k)
		look = pl
	return Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)

# ---------------- visual ----------------

## 0 = sem faixas, 1 = faixas inteiras.
func _bars_k() -> float:
	if _skipped:
		return _bars_at_skip * clampf(1.0 - _out_t / SKIP_BAR_OUT, 0.0, 1.0)
	var k_in := clampf((t - BLACK_HOLD) / (FADE_END - BLACK_HOLD), 0.0, 1.0)
	var k_out := clampf((DURATION - t) / BAR_OUT, 0.0, 1.0)
	return smoothstep(0.0, 1.0, minf(k_in, k_out))

func _para(key: String, text: String, width: float) -> TextParagraph:
	var k := "%s:%d" % [key, int(width)]
	if not _paras.has(k):
		var p := TextParagraph.new()
		p.alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.width = width
		p.add_string(text, _font, TEXT_SIZE)
		_paras[k] = p
	return _paras[k]

func _shadowed(c: Control, pos: Vector2, s: String, size: int, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(_font, pos + Vector2(2, 2), s, align, width, size, Color(0, 0, 0, col.a))
	c.draw_string(_font, pos, s, align, width, size, col)

func paint(c: Control) -> void:
	var vs := c.size
	var bar_h := vs.y * BAR_FRAC * _bars_k()
	if not _skipped:
		# preto inicial que clareia
		var black := 1.0 - smoothstep(BLACK_HOLD, FADE_END, t)
		if black > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, black))
		_paint_text(c, vs)
		if t > HINT_AT:
			var a := clampf((t - HINT_AT) / 0.5, 0.0, 1.0) * 0.5
			var hy := vs.y - vs.y * BAR_FRAC * 0.5 + HINT_SIZE * 0.35
			_shadowed(c, Vector2(0, hy), SKIP_HINT, HINT_SIZE, Color(CREAM.r, CREAM.g, CREAM.b, a), vs.x - 24.0, HORIZONTAL_ALIGNMENT_RIGHT)
	c.draw_rect(Rect2(0, 0, vs.x, bar_h), Color.BLACK)
	c.draw_rect(Rect2(0, vs.y - bar_h, vs.x, bar_h), Color.BLACK)

func _paint_text(c: Control, vs: Vector2) -> void:
	for bi in BLOCKS.size():
		var blk: Dictionary = BLOCKS[bi]
		if t < blk["start"] or t >= blk["end"]:
			continue
		var width := vs.x * 0.8
		var local := t - float(blk["start"])
		var alpha := clampf((float(blk["end"]) - t) / TEXT_FADE, 0.0, 1.0)
		var lines: Array = blk["lines"]
		# mede o bloco inteiro para o texto não pular de lugar enquanto aparece
		var paras: Array[TextParagraph] = []
		var total_h := 0.0
		for li in lines.size():
			var p := _para("%d:%d" % [bi, li], lines[li], width)
			paras.append(p)
			total_h += p.get_size().y
		var gap := 10.0
		total_h += gap * (lines.size() - 1)
		var y := vs.y - vs.y * BAR_FRAC - 30.0 - total_h
		var line_t := local # tempo de digitação da linha atual
		for li in lines.size():
			var p: TextParagraph = paras[li]
			var shown := int(maxf(line_t, 0.0) * TYPE_SPEED)
			line_t -= float(String(lines[li]).length()) / TYPE_SPEED # a próxima linha começa quando esta termina
			var col := Color(CREAM.r, CREAM.g, CREAM.b, alpha)
			var ly := y
			for i in p.get_line_count():
				var rng: Vector2i = p.get_line_range(i)
				var ls := p.get_line_size(i)
				var base := ly + p.get_line_ascent(i)
				if shown > rng.x:
					var s := String(lines[li]).substr(rng.x, mini(shown, rng.y) - rng.x)
					if s != "":
						# a posição vem da linha inteira, então o texto não anda enquanto aparece
						var x := (vs.x - ls.x) * 0.5
						_shadowed(c, Vector2(x, base), s, TEXT_SIZE, col)
				ly += ls.y
			y += p.get_size().y + gap
