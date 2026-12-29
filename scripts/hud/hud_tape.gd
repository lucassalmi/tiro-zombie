class_name HudTape
extends RefCounted
## Topo do HUD: fita de quarentena rasgada com "FASE N // INFECTADOS 036/070", esporos a cada morte
## e a faixa de mensagens logo abaixo.

const TILT_DEG := -1.5
const TEETH := 6
const LABEL_SIZE := 18.0 # "FASE N" e "INFECTADOS"
const GOAL_SIZE := 20.0 # o "/070"
const SHARP := 2.0 # letra desenhada no dobro e reduzida: inclinada, continua nítida

static var _bold: Font

## Letra dos rótulos da fita: a simples, engrossada para ler no amarelo.
static func label_font() -> Font:
	if _bold == null:
		var v := FontVariation.new()
		v.base_font = ThemeDB.fallback_font
		v.variation_embolden = 0.7
		v.spacing_glyph = 1
		_bold = v
	return _bold

## Texto na fita: tinta escura no amarelo, sem sombra (escura atrás de escura parece imagem dupla).
static func _ink(hud: Hud, font: Font, pos: Vector2, t: String, size: int, col := HudStyle.INK) -> void:
	hud.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col, TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND,
		TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, SHARP)

## Retângulo da fita, sem a inclinação.
static func tape_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var w := vs.x * 0.42
	return Rect2((vs.x - w) * 0.5, 14.0 * s, w, 46.0 * s)

static func _w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## Largura da linha "FASE N // INFECTADOS 036/070" dentro da fita.
static func row_width(vs: Vector2, phase: int, phase_kills: int, goal: int) -> float:
	var s := HudStyle.scale_for(vs)
	var st := HudStyle.stencil()
	var lb := label_font()
	var lab := roundi(LABEL_SIZE * s)
	return _w(lb, "FASE %d" % phase, lab) + _w(st, "//", roundi(LABEL_SIZE * s)) + _w(lb, "INFECTADOS", lab) \
		+ _w(st, "%03d" % phase_kills, roundi(30.0 * s)) + _w(st, "/%03d" % goal, roundi(GOAL_SIZE * s)) + 32.0 * s

## O tamanho da letra do texto do resgate na fita: o do número grande de sempre, diminuindo até caber em 90% da fita.
static func rescue_size(vs: Vector2, text: String) -> int:
	var s := HudStyle.scale_for(vs)
	return HudScreens.fit_size(HudStyle.stencil(), text, roundi(30.0 * s), tape_rect(vs).size.x * 0.9)

## Números da linha da fita: [fase, kills, total]. Depois de fechar uma fase, ela fica completa.
static func row_numbers(camp: Campaign) -> Array[int]:
	if camp.done_phase > 0 and camp.state != "fight":
		var g: int = Phases.get_phase(camp.done_phase)["goal"]
		return [camp.done_phase, g, g]
	return [camp.phase, camp.phase_kills, camp.goal()]

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var logic: HudLogic = hud.logic
	var main: Node = hud.main
	var camp: Campaign = main.campaign
	var r := tape_rect(vs)
	var c := r.get_center()
	var now := Time.get_ticks_msec() / 1000.0

	# ---- a fita (girada no centro dela) ----
	hud.draw_set_transform(c, deg_to_rad(TILT_DEG), Vector2.ONE)
	var hw := r.size.x * 0.5
	var hh := r.size.y * 0.5
	var d := 4.0 * s
	var pts := PackedVector2Array()
	for i in range(TEETH + 1): # ponta direita, de cima para baixo: dentes de serra
		pts.append(Vector2(hw + (d if i % 2 == 1 else -d), -hh + r.size.y * i / TEETH))
	for i in range(TEETH, -1, -1): # ponta esquerda, de baixo para cima
		pts.append(Vector2(-hw + (-d if i % 2 == 1 else d), -hh + r.size.y * i / TEETH))
	hud.draw_colored_polygon(pts, HudStyle.YELLOW)
	pts.append(pts[0])
	hud.draw_polyline(pts, HudStyle.YELLOW, 1.5 * s, true) # beira lisa: inclinada, ela fazia degraus
	var dash := 10.0 * s
	var gap := 8.0 * s
	for yy in [-hh + 5.0 * s, hh - 5.0 * s]:
		var x := -hw + 14.0 * s
		while x + dash < hw - 14.0 * s:
			hud.draw_line(Vector2(x, yy), Vector2(x + dash, yy), HudStyle.INK, 2.0 * s, true)
			x += dash + gap

	# ---- conteúdo da fita ----
	var st := HudStyle.stencil()
	var lb := label_font()
	var base_y := 10.0 * s # linha de base dos números, em relação ao centro
	var rescue_line := RescueRules.tape_text(camp)
	if rescue_line != "":
		var rsize := rescue_size(vs, rescue_line)
		_ink(hud, st, Vector2(-_w(st, rescue_line, rsize) * 0.5, base_y), rescue_line, rsize)
	elif logic.banner_on():
		var size := roundi(30.0 * s)
		var banner := "FASE %d" % camp.phase
		_ink(hud, st, Vector2(-_w(st, banner, size) * 0.5, base_y), banner, size)
	else:
		var row := row_numbers(camp)
		var t_phase := "FASE %d" % row[0]
		var n_kill := "%03d" % row[1]
		var t_goal := "/%03d" % row[2]
		var big := roundi(30.0 * s)
		var small := roundi(GOAL_SIZE * s)
		var lab := roundi(LABEL_SIZE * s)
		var sp := 10.0 * s # os espaços daqui têm que somar o mesmo que em row_width
		var x := -row_width(vs, row[0], row[1], row[2]) * 0.5
		_ink(hud, lb, Vector2(x, base_y - 2.0 * s), t_phase, lab)
		x += _w(lb, t_phase, lab) + sp
		_ink(hud, st, Vector2(x, base_y - 2.0 * s), "//", lab, Color(HudStyle.INK, 0.6))
		x += _w(st, "//", lab) + sp
		_ink(hud, lb, Vector2(x, base_y - 2.0 * s), "INFECTADOS", lab)
		x += _w(lb, "INFECTADOS", lab) + sp
		# número grande: pulo na morte e pulsar quando tem infectado vivo demais na arena
		var p := logic.pulse(main.alive_count())
		var mult := 1.0 + 0.25 * (logic.pop_t / HudLogic.POP_TIME)
		var col := HudStyle.DARK_RED
		if p > 0.0:
			var wave := sin(now * TAU * (1.0 + 2.0 * p))
			mult *= 1.0 + 0.08 * wave * p
			col = HudStyle.DARK_RED.lerp(HudStyle.RED, p * (0.5 + 0.5 * wave))
		var w_n := _w(st, n_kill, big)
		var bsize := roundi(30.0 * s * mult)
		_ink(hud, st, Vector2(x + (w_n - _w(st, n_kill, bsize)) * 0.5, base_y), n_kill, bsize, col)
		x += w_n + 2.0 * s
		_ink(hud, st, Vector2(x, base_y), t_goal, small)
	hud.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---- esporos da morte ----
	if logic.gain_t > 0.0:
		var k := 1.0 - logic.gain_t / HudLogic.GAIN_TIME
		var a := clampf(logic.gain_t / 0.3, 0.0, 1.0)
		var y := r.end.y + 34.0 * s - 26.0 * s * k
		var rng := RandomNumberGenerator.new()
		rng.seed = logic.spore_seed
		for i in 5:
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(0.5, 1.0) * 40.0 * s
			var off := Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-8.0, 0.0)) * s
			var pos := Vector2(c.x, y - 8.0 * s) + off + Vector2(cos(ang), sin(ang)) * dist * k
			hud.draw_circle(pos, 2.5 * s, Color(HudStyle.SPORE.r, HudStyle.SPORE.g, HudStyle.SPORE.b, a))

	# ---- faixa de mensagens (uma por vez) ----
	var break_left := camp.break_t if camp.state == "break" else 0.0
	var line: String = logic.phase_strip(camp.phase, camp.remaining(), camp.goal(), main.hint_best(), break_left)
	if line != "":
		var my := r.end.y + 62.0 * s
		if logic.message_t > 0.0:
			var ms := roundi(16.0 * s)
			var col2 := logic.message_color
			var al := clampf(logic.message_t / 0.3, 0.0, 1.0)
			col2.a = al
			var mw := _w(st, line, ms)
			HudStyle.text(hud, st, Vector2(c.x - mw * 0.5, my), line, ms, col2)
		else:
			var ls := roundi(12.0 * s)
			var lw := _w(lb, line, ls)
			HudStyle.text(hud, lb, Vector2(c.x - lw * 0.5, my), line, ls, Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.7))
