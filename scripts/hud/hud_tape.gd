class_name HudTape
extends RefCounted
## Topo do HUD: fita de quarentena rasgada com INFECTADOS e MORTES, +N com esporos,
## a faixa de mensagens logo abaixo e o aviso grande de onda no meio da tela.

const TILT_DEG := -1.5
const TEETH := 6
## Aviso de onda: sobe um pouco enquanto aparece e some no fim.
const BANNER_RISE := 26.0
const BANNER_FADE := 0.5

## Retângulo da fita, sem a inclinação.
static func tape_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var w := vs.x * 0.42
	return Rect2((vs.x - w) * 0.5, 14.0 * s, w, 46.0 * s)

static func _w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var logic: HudLogic = hud.logic
	var main: Node = hud.main
	var r := tape_rect(vs)
	if hud.player.shoulder:
		r.position.y += 14.0 * s
		r.size.x = minf(r.size.x, 485.0 * s)
		r.position.x = (vs.x - r.size.x) * 0.5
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
	var dash := 10.0 * s
	var gap := 8.0 * s
	for yy in [-hh + 5.0 * s, hh - 5.0 * s]:
		var x := -hw + 14.0 * s
		while x + dash < hw - 14.0 * s:
			hud.draw_line(Vector2(x, yy), Vector2(x + dash, yy), HudStyle.INK, 2.0 * s)
			x += dash + gap

	# ---- conteúdo da fita ----
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var base_y := 10.0 * s # linha de base dos números, em relação ao centro
	if logic.new_record_t > 0.0:
		var size := roundi(24.0 * s)
		HudStyle.text(hud, st, Vector2(-_w(st, "NOVO RECORDE", size) * 0.5, base_y), "NOVO RECORDE", size, HudStyle.INK)
	else:
		var infected: int = main.infected_count()
		var n_inf := "%03d" % infected
		var n_kill := "%03d" % main.kills
		var big := roundi(30.0 * s)
		var small := roundi(18.0 * s)
		var lab := roundi(12.0 * s)
		var mid := roundi(14.0 * s)
		var gap2 := 10.0 * s
		var w_lab1 := _w(lb, "INFECTADOS", lab)
		var w_n1 := _w(st, n_inf, big)
		var w_sep := _w(st, "//", mid)
		var w_lab2 := _w(lb, "MORTES", lab)
		var w_n2 := _w(st, n_kill, small)
		var total := w_lab1 + w_n1 + w_sep + w_lab2 + w_n2 + gap2 * 5
		var x := -total * 0.5
		HudStyle.text(hud, lb, Vector2(x, base_y - 2.0 * s), "INFECTADOS", lab, Color(HudStyle.INK.r, HudStyle.INK.g, HudStyle.INK.b, 0.75))
		x += w_lab1 + gap2
		# número grande: pulo na morte e pulsar quando tem infectados demais
		var p := logic.pulse(infected)
		var mult := 1.0 + 0.25 * (logic.pop_t / HudLogic.POP_TIME)
		var col := HudStyle.DARK_RED
		if p > 0.0:
			var wave := sin(now * TAU * (1.0 + 2.0 * p))
			mult *= 1.0 + 0.08 * wave * p
			col = HudStyle.DARK_RED.lerp(HudStyle.RED, p * (0.5 + 0.5 * wave))
		var bsize := roundi(30.0 * s * mult)
		var bw := _w(st, n_inf, bsize)
		HudStyle.text(hud, st, Vector2(x + (w_n1 - bw) * 0.5, base_y + (bsize - big) * 0.0), n_inf, bsize, col)
		x += w_n1 + gap2
		HudStyle.text(hud, st, Vector2(x, base_y), "//", mid, Color(HudStyle.INK.r, HudStyle.INK.g, HudStyle.INK.b, 0.5))
		x += w_sep + gap2
		HudStyle.text(hud, lb, Vector2(x, base_y - 2.0 * s), "MORTES", lab, Color(HudStyle.INK.r, HudStyle.INK.g, HudStyle.INK.b, 0.75))
		x += w_lab2 + gap2
		HudStyle.text(hud, st, Vector2(x, base_y), n_kill, small, HudStyle.INK)
	hud.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---- +N com esporos ----
	if logic.gain_t > 0.0:
		var k := 1.0 - logic.gain_t / HudLogic.GAIN_TIME
		var a := clampf(logic.gain_t / 0.3, 0.0, 1.0)
		var y0 := r.end.y + 34.0 * s
		var y := y0 - 26.0 * s * k
		var gs := roundi(22.0 * s)
		var txt := "+%d" % logic.gain
		var tw := _w(st, txt, gs)
		HudStyle.text(hud, st, Vector2(c.x - tw * 0.5, y), txt, gs, Color(HudStyle.RED.r, HudStyle.RED.g, HudStyle.RED.b, a))
		var rng := RandomNumberGenerator.new()
		rng.seed = logic.spore_seed
		for i in 5:
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(0.5, 1.0) * 40.0 * s
			var off := Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-8.0, 0.0)) * s
			var pos := Vector2(c.x, y - 8.0 * s) + off + Vector2(cos(ang), sin(ang)) * dist * k
			hud.draw_circle(pos, 2.5 * s, Color(HudStyle.SPORE.r, HudStyle.SPORE.g, HudStyle.SPORE.b, a))

	# ---- número da onda, logo acima da fita ----
	if logic.wave_number > 0:
		var ws := roundi(12.0 * s)
		var wt := "ONDA %02d" % logic.wave_number
		var ww := _w(lb, wt, ws)
		HudStyle.text(hud, lb, Vector2(c.x - ww * 0.5, r.position.y - 4.0 * s), wt, ws, Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, 0.8))

	# ---- faixa de mensagens (uma por vez) ----
	var line: String = logic.strip_text(main.kills, main.best)
	if line != "":
		var my := r.end.y + (42.0 if hud.player.shoulder else 62.0) * s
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

	draw_wave_banner(hud, vs, s)

## Aviso grande no meio da tela: "ONDA 3 / O GRANDÃO" ao começar, "ONDA LIMPA" ao acabar.
static func draw_wave_banner(hud: Hud, vs: Vector2, s: float) -> void:
	var logic: HudLogic = hud.logic
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var mid := vs.x * 0.5
	if logic.wave_banner_t > 0.0:
		var k := 1.0 - logic.wave_banner_t / HudLogic.WAVE_BANNER_TIME
		var a := clampf(logic.wave_banner_t / BANNER_FADE, 0.0, 1.0) * clampf(k / 0.12, 0.0, 1.0)
		var y := vs.y * 0.24 - BANNER_RISE * s * k
		var big := roundi(40.0 * s)
		var small := roundi(14.0 * s)
		var topo := Color(HudStyle.RED.r, HudStyle.RED.g, HudStyle.RED.b, a)
		var sub := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, a * 0.85)
		HudStyle.text(hud, lb, Vector2(0, y - 16.0 * s), "ONDA %d" % logic.wave_number, small, sub, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		HudStyle.text(hud, st, Vector2(0, y + big * 0.8), logic.wave_name, big, topo, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		var lw := minf(vs.x * 0.3, _w(st, logic.wave_name, big) * 0.6)
		hud.draw_line(Vector2(mid - lw, y + big * 1.1), Vector2(mid + lw, y + big * 1.1), Color(HudStyle.RED.r, HudStyle.RED.g, HudStyle.RED.b, a * 0.6), 2.0 * s)
	elif logic.cleared_t > 0.0:
		var a2 := clampf(logic.cleared_t / BANNER_FADE, 0.0, 1.0)
		var y2 := vs.y * 0.24
		HudStyle.text(hud, st, Vector2(0, y2), "ONDA LIMPA", roundi(30.0 * s), Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, a2), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		HudStyle.text(hud, lb, Vector2(0, y2 + 24.0 * s), "PEGUE A MUNIÇÃO · A PRÓXIMA JÁ VEM", roundi(13.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, a2 * 0.8), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
