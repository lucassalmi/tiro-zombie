class_name HudScreens
extends RefCounted
## Telas do HUD: lista de teclas (começo da partida), pausa e morte. O fim do jogo é da cena final (CinemaOverlay).

const SPORE_LINE := "CADA INFECTADO MORTO SOLTA ESPOROS: +2"
const CONTROLS := [
	["WASD", "MOVER"],
	["MOUSE", "MIRAR"],
	["BOTÃO ESQ", "ATIRAR"],
	["SHIFT", "CORRER (ARMA NO PEITO, NÃO ATIRA)"],
	["C / CTRL / ESPAÇO", "DESLIZAR (CORRENDO)"],
	["R", "RECARREGAR"],
	["1 / 2 / 3", "PISTOLA / ARMAS PRINCIPAIS"],
	["G / BOTÃO DIR", "GRANADA"],
	["F", "MOLOTOV / MINA"],
	["ESC", "PAUSA"],
]

static func time_text(sec: float) -> String:
	var total := int(sec)
	return "%d:%02d" % [total / 60, total % 60]

## O que faltava quando o soldado caiu (na luta com o boss, o boss).
static func death_subtitle_of(camp: Campaign, fight: BossFight = null) -> String:
	if camp.state == "rescue":
		return RescueRules.death_text(camp.rescue_left, camp.landed)
	if camp.state == "boss" and fight != null: # com o boss caído, faltam os extras que ele chamou
		return death_subtitle(camp.phase, fight.extras_alive(), fight.missing_title())
	var boss_title := BossFight.title(Phases.boss_of(camp.phase)) if camp.state == "boss" else ""
	return death_subtitle(camp.phase, camp.remaining(), boss_title)

static func death_subtitle(phase: int, remaining: int, boss_title := "") -> String:
	if boss_title != "":
		return "FASE %d · FALTAVA %s" % [phase, boss_title]
	if remaining == 1:
		return "FASE %d · FALTAVA 1 INFECTADO" % phase
	return "FASE %d · FALTAVAM %d INFECTADOS" % [phase, remaining]

## Para onde o Enter leva: uma fase antes (regra no checkpoint.gd).
static func death_footer(phase: int) -> String:
	var back := Checkpoint.retry_phase(phase)
	if back == phase:
		return "ENTER PARA RECOMEÇAR A FASE %d" % phase
	return "ENTER PARA VOLTAR À FASE %d" % back

static func phase_death_lines(kills: int, time: float, best: int) -> Array[String]:
	return ["MORTES  %d" % kills, "TEMPO  %s" % time_text(time), "RECORDE  %s" % HudLogic.record_label(best)]

## Diminui a letra até o texto caber em `width` (a frase longa do resgate e a fita).
static func fit_size(font: Font, text: String, size: int, width: float) -> int:
	while size > 8 and _w(font, text, size) > width:
		size -= 1
	return size

static func _w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var player: Player = hud.player
	if player.dead:
		_draw_death(hud, vs, s)
	elif hud.main.campaign.state == "won" or hud.main.campaign.state == "ending": # o fim é da cena final
		return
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
	HudStyle.text(hud, st, Vector2(x0, y), SPORE_LINE, roundi(16.0 * s), yellow)
	y += 30.0 * s
	var col_w := 0.0
	for row in CONTROLS:
		col_w = maxf(col_w, _w(st, row[0], ks))
	for row in CONTROLS:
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
	for row in CONTROLS:
		var kw := _w(st, row[0], ks)
		HudStyle.text(hud, st, Vector2(mid - 14.0 * s - kw, y), row[0], ks, HudStyle.YELLOW)
		HudStyle.text(hud, lb, Vector2(mid + 14.0 * s, y), row[1], roundi(13.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.9))
		y += 24.0 * s

static func _draw_death(hud: Hud, vs: Vector2, s: float) -> void:
	var main: Node = hud.main
	var camp: Campaign = main.campaign
	_draw_end_title(hud, vs, s, "VOCÊ MORREU", HudStyle.RED)
	var subtitle := death_subtitle_of(camp, _live_fight(main))
	var sub_size := fit_size(HudStyle.stencil(), subtitle, roundi(22.0 * s), vs.x * 0.92)
	HudStyle.text(hud, HudStyle.stencil(), Vector2(0, vs.y * 0.4 + 40.0 * s), subtitle, sub_size, HudStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	var lines := phase_death_lines(main.kills, camp.time, main.record_now())
	_draw_end_lines(hud, vs, s, vs.y * 0.4 + 96.0 * s, lines, death_footer(camp.phase))

static func _live_fight(main: Node) -> BossFight:
	return main.boss_fight if is_instance_valid(main.boss_fight) else null

static func _draw_end_title(hud: Hud, vs: Vector2, s: float, title: String, col: Color) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.55))
	HudStyle.text(hud, HudStyle.stencil(), Vector2(0, vs.y * 0.4), title, roundi(54.0 * s), col, HORIZONTAL_ALIGNMENT_CENTER, vs.x)

## Linhas "NOME  valor" (nome à esquerda do meio, valor à direita) e o rodapé.
static func _draw_end_lines(hud: Hud, vs: Vector2, s: float, y: float, lines: Array[String], footer: String) -> void:
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var mid := vs.x * 0.5
	for line in lines:
		var parts := line.rsplit("  ", true, 1)
		var nw := _w(lb, parts[0], roundi(16.0 * s))
		HudStyle.text(hud, lb, Vector2(mid - 14.0 * s - nw, y), parts[0], roundi(16.0 * s), HudStyle.CREAM)
		HudStyle.text(hud, st, Vector2(mid + 14.0 * s, y + 3.0 * s), parts[1], roundi(22.0 * s), HudStyle.YELLOW)
		y += 36.0 * s
	HudStyle.text(hud, lb, Vector2(0, y + 18.0 * s), footer, roundi(14.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
