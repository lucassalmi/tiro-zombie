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
		"Seu posto avançado da quarentena caiu, e você está sozinho."]},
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

# Rádio: a fala é uma transmissão (clique, chiado, estalos, squelch) e tem selo na tela
const SEAL_TEXT := "TRANSMISSÃO — CANAL 7" # a bolinha vermelha na frente é desenhada
const SEAL_SIZE := 14
const SEAL_RED := Color("#D33A2F")
const CLICK_DB := -6.0
const HISS_DB := -18.0
const CRACKLE_DB := -10.0
const SQUELCH_DB := -8.0
const HISS_DELAY := 0.1 # o chiado começa um pouco depois do clique
const HISS_FADE := 0.15
const CRACKLE_MIN := 0.6
const CRACKLE_MAX := 1.6
const GLITCH_TIME := 0.08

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
var skip_lock := 0.0 # logo depois do JOGAR do menu nada pula a abertura
var _done := false
var _skipped := false
var _out_t := 0.0 # tempo desde o pulo (para as faixas saírem)
var _bars_at_skip := 1.0
var _overlay: Overlay
var _font: Font
var _paras: Dictionary = {} # "bloco:linha:largura" -> TextParagraph
var _hiss: AudioStreamPlayer
var _hiss_k := 0.0 # volume do chiado (0 a 1, sobe em HISS_FADE)
var _glitch := 0.0 # tempo que ainda falta do tremido do texto
var _prev_t := 0.0
var _next_crackle := 0.0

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
	_hiss = AudioStreamPlayer.new()
	_hiss.bus = "Master"
	var hs: AudioStream = main.sfx.pick("radio_hiss") if main and main.sfx else null
	if hs:
		hs = hs.duplicate()
		if hs is AudioStreamOggVorbis:
			hs.loop = true
		_hiss.stream = hs
	add_child(_hiss)
	_apply_cam()

func _process(delta: float) -> void:
	if _done:
		_out_t += delta
		if _out_t >= SKIP_BAR_OUT:
			queue_free()
		else:
			_overlay.queue_redraw()
		return
	skip_lock = maxf(0.0, skip_lock - delta)
	t += delta
	_glitch = maxf(0.0, _glitch - delta)
	_radio_events(_prev_t, minf(t, DURATION))
	_prev_t = minf(t, DURATION)
	_update_hiss(delta)
	if t >= DURATION:
		_finish()
		return
	_apply_cam()
	_overlay.queue_redraw()

# ---------------- rádio ----------------

## Verdadeiro entre o clique e o squelch de um bloco.
func is_transmitting() -> bool:
	if _done:
		return false
	for blk in BLOCKS:
		if t >= float(blk["start"]) and t < float(blk["end"]) - TEXT_FADE:
			return true
	return false

func _radio_events(from: float, to: float) -> void:
	if not main or not main.sfx or to <= from:
		return
	for blk in BLOCKS:
		var s: float = blk["start"]
		var e: float = float(blk["end"]) - TEXT_FADE
		if from < s and to >= s:
			main.sfx.play("radio_click", CLICK_DB, 0.04)
			_next_crackle = s + randf_range(CRACKLE_MIN, CRACKLE_MAX)
		if from < e and to >= e:
			main.sfx.play("radio_squelch", SQUELCH_DB, 0.04)
			_hiss_k = 0.0 # o chiado corta seco
	# estalos enquanto transmite
	if is_transmitting() and to >= _next_crackle:
		main.sfx.play("radio_crackle", CRACKLE_DB, 0.1)
		_glitch = GLITCH_TIME
		_next_crackle = to + randf_range(CRACKLE_MIN, CRACKLE_MAX)

func _hiss_wanted() -> bool:
	for blk in BLOCKS:
		if t >= float(blk["start"]) + HISS_DELAY and t < float(blk["end"]) - TEXT_FADE:
			return not _done
	return false

func _update_hiss(delta: float) -> void:
	if _hiss.stream == null:
		return
	if _hiss_wanted():
		_hiss_k = minf(1.0, _hiss_k + delta / HISS_FADE)
	else:
		_hiss_k = 0.0
	if _hiss_k <= 0.0:
		if _hiss.playing:
			_hiss.stop()
		return
	_hiss.volume_db = HISS_DB + linear_to_db(_hiss_k)
	if not _hiss.playing:
		_hiss.play()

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
		if skip_lock <= 0.0:
			skip()

## Pula a abertura: o jogo volta na hora e as faixas saem em 0,3 s.
func skip() -> void:
	if _done:
		return
	_skipped = true
	_bars_at_skip = _bars_k()
	if is_transmitting() and main and main.sfx:
		main.sfx.play("radio_squelch", SQUELCH_DB, 0.04)
	_finish()

func _finish() -> void:
	_done = true
	_hiss_k = 0.0
	if _hiss.playing:
		_hiss.stop()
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
		var gx := randf_range(-2.0, 2.0) if _glitch > 0.0 else 0.0
		if _glitch > 0.0:
			alpha *= 0.6
		if is_transmitting():
			_paint_seal(c, vs, blk, y - SEAL_SIZE - 8.0)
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
						var x := (vs.x - ls.x) * 0.5 + gx
						_shadowed(c, Vector2(x, base), s, TEXT_SIZE, col)
				ly += ls.y
			y += p.get_size().y + gap

## Selo "● TRANSMISSÃO — CANAL 7" e as barrinhas de sinal, acima do texto.
func _paint_seal(c: Control, vs: Vector2, blk: Dictionary, y: float) -> void:
	var s: float = blk["start"]
	var e: float = float(blk["end"]) - TEXT_FADE
	var a := clampf(minf((t - s) / 0.15, (e - t) / 0.15), 0.0, 1.0)
	if a <= 0.0:
		return
	var x0 := vs.x * 0.1
	var x1 := vs.x * 0.9
	if int(t * 4.0) % 2 == 0: # 2 piscadas por segundo
		c.draw_circle(Vector2(x0 + 5.0, y - SEAL_SIZE * 0.3), 5.0, Color(SEAL_RED.r, SEAL_RED.g, SEAL_RED.b, a))
	_shadowed(c, Vector2(x0 + 18.0, y), SEAL_TEXT, SEAL_SIZE, Color(CREAM.r, CREAM.g, CREAM.b, a))
	# 5 barrinhas de sinal, alturas novas a cada ~0,12 s
	var step := int(t / 0.12)
	for i in 5:
		var h := 3.0 + 11.0 * fposmod(absf(sin(float(step * 5 + i) * 12.9898) * 43758.5453), 1.0)
		var bx := x1 - (5 - i) * 7.0
		c.draw_rect(Rect2(bx, y - h, 4.0, h), Color(CREAM.r, CREAM.g, CREAM.b, a * 0.9))
