class_name HudScreens
extends RefCounted
## Telas do HUD: lista de teclas (começo da partida), pausa e morte.

const SPORE_LINE := "A HORDA VEM EM ONDAS PELAS BRECHAS DO MURO"
const CONTROLS := [
	["WASD", "MOVER"],
	["MOUSE", "MIRAR"],
	["BOTÃO ESQ", "ATIRAR"],
	["BOTÃO DIR", "MIRAR FIRME (LUNETA NA SNIPER)"],
	["SHIFT", "CORRER (ARMA PRA CIMA, NÃO ATIRA)"],
	["CTRL", "AGACHAR (SÓ ASSIM PEGA NOS CACHORROS)"],
	["ESPAÇO", "PULAR"],
	["C", "DESLIZAR (CORRENDO)"],
	["R", "RECARREGAR"],
	["1 2 3 4", "UZI / M4 / CALIBRE 12 / SNIPER"],
	["5 OU G", "GRANADA (BOTÃO ESQ ARREMESSA)"],
	["ESC", "PAUSA"],
]

## Troca a descrição de uma tecla (pela tecla, não pela posição na lista).
static func _retitle(rows: Array, key: String, text: String) -> void:
	for i in rows.size():
		if rows[i][0] == key:
			rows[i] = [key, text]
			return

static func _controls(hud: Hud) -> Array:
	if not hud.player.shoulder:
		return CONTROLS
	var keys := CONTROLS.duplicate()
	_retitle(keys, "MOUSE", "GIRAR A CÂMERA E MIRAR")
	_retitle(keys, "CTRL", "AGACHAR E FIRMAR A MIRA")
	return keys

static func death_lines(max_infected: int, kills: int, best: int) -> Array[String]:
	return ["MÁXIMO DE INFECTADOS  %d" % max_infected, "MORTES  %d" % kills, "RECORDE  %d" % best]

## Linhas da tela de morte, com a onda em que o soldado caiu.
static func death_lines_wave(wave: int, max_infected: int, kills: int, best: int) -> Array[String]:
	var out: Array[String] = ["ONDA  %d" % wave]
	out.append_array(death_lines(max_infected, kills, best))
	return out

static func _w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var player: Player = hud.player
	if player.dead:
		_draw_death(hud, vs, s)
	elif hud.get_tree().paused:
		_draw_pause(hud, vs, s)
	elif hud.logic.controls_t > 0.0:
		_draw_controls(hud, s)

## Lista de teclas à esquerda, com a frase da história em cima.
static func _draw_controls(hud: Hud, s: float) -> void:
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var a := clampf(hud.logic.controls_t, 0.0, 1.0)
	var yellow := Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, a)
	var cream := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, a * 0.9)
	var ks := roundi(15.0 * s)
	var x0 := 24.0 * s
	var y := 110.0 * s
	var line := "RODOVIA 209   /   SOBREVIVA ÀS ONDAS" if hud.player.shoulder else SPORE_LINE
	HudStyle.text(hud, st, Vector2(x0, y), line, roundi(16.0 * s), yellow)
	y += 30.0 * s
	var col_w := 0.0
	for row in _controls(hud):
		col_w = maxf(col_w, _w(st, row[0], ks))
	for row in _controls(hud):
		HudStyle.text(hud, st, Vector2(x0, y), row[0], ks, yellow)
		HudStyle.text(hud, lb, Vector2(x0 + col_w + 16.0 * s, y), row[1], roundi(13.0 * s), cream)
		y += 24.0 * s

static func _draw_pause(hud: Hud, vs: Vector2, s: float) -> void:
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	hud.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.5))
	HudStyle.text(hud, st, Vector2(0, vs.y * 0.3), "PAUSADO", roundi(44.0 * s), HudStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	HudStyle.text(hud, lb, Vector2(0, vs.y * 0.3 + 30.0 * s), "ESC PARA VOLTAR", roundi(14.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# lista de teclas centralizada: tecla à esquerda do meio, descrição à direita
	var ks := roundi(15.0 * s)
	var y := vs.y * 0.3 + 90.0 * s
	var mid := vs.x * 0.5
	for row in _controls(hud):
		var kw := _w(st, row[0], ks)
		HudStyle.text(hud, st, Vector2(mid - 14.0 * s - kw, y), row[0], ks, HudStyle.YELLOW)
		HudStyle.text(hud, lb, Vector2(mid + 14.0 * s, y), row[1], roundi(13.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.9))
		y += 24.0 * s

static func _draw_death(hud: Hud, vs: Vector2, s: float) -> void:
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	hud.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.55))
	HudStyle.text(hud, st, Vector2(0, vs.y * 0.4), "VOCÊ MORREU", roundi(54.0 * s), HudStyle.RED, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	var main: Node = hud.main
	var y := vs.y * 0.4 + 56.0 * s
	var mid := vs.x * 0.5
	for line in death_lines_wave(hud.logic.wave_number, main.max_infected, main.kills, main.best):
		var parts := line.rsplit("  ", true, 1)
		var nw := _w(lb, parts[0], roundi(16.0 * s))
		HudStyle.text(hud, lb, Vector2(mid - 14.0 * s - nw, y), parts[0], roundi(16.0 * s), HudStyle.CREAM)
		HudStyle.text(hud, st, Vector2(mid + 14.0 * s, y + 3.0 * s), parts[1], roundi(22.0 * s), HudStyle.YELLOW)
		y += 36.0 * s
	HudStyle.text(hud, lb, Vector2(0, y + 18.0 * s), "ENTER PARA RECOMEÇAR", roundi(14.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
