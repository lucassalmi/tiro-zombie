class_name Hud
extends Control
## HUD desenhado por código: placar, vida, stamina, arma/munição, mira.

var main: Node
var player: Player
var font: Font

var _hit_t := 0.0
var _hurt_t := 0.0
var logic := HudLogic.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	logic.start_match()

func flash_hit() -> void:
	_hit_t = 0.12

func flash_hurt() -> void:
	_hurt_t = 0.45

## Mostra de novo a lista de controles (usado quando a abertura termina).
func show_controls() -> void:
	logic.show_controls()

## O jogo avisa a cada zumbi morto (pulo do número, +N e esporos).
func on_kill() -> void:
	logic.on_kill()

func notify(t: String) -> void:
	logic.show_message(t)

func _process(delta: float) -> void:
	_hit_t = max(0.0, _hit_t - delta)
	_hurt_t = max(0.0, _hurt_t - delta)
	if get_tree().paused:
		queue_redraw()
		return
	logic.tick(delta)
	logic.update_weapon(player.weapon)
	logic.update_record(main.kills, main.best)
	logic.update_stamina(player.stamina, delta)
	queue_redraw()

func _text(pos: Vector2, t: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(font, pos + Vector2(2, 2), t, align, width, size, Color(0, 0, 0, col.a * 0.6))
	draw_string(font, pos, t, align, width, size, col)

func _draw() -> void:
	if player == null:
		return
	var vs := get_viewport_rect().size
	var white := Color(0.92, 0.94, 0.96)
	var dim := Color(0.7, 0.75, 0.8, 0.8)

	# dano: vinheta vermelha
	var low: float = clamp(1.0 - player.health / 40.0, 0.0, 1.0) * 0.25
	var hurt_a: float = max(_hurt_t / 0.45 * 0.35, low)
	if hurt_a > 0.0:
		# vinheta suave: faixas finas com transparência caindo para o centro
		var steps := 14
		var th := 9.0
		for i in steps:
			var k := 1.0 - float(i) / steps
			var c := Color(0.7, 0.0, 0.0, hurt_a * k * k * 0.55)
			var o := i * th
			draw_rect(Rect2(o, o, vs.x - 2 * o, th), c)
			draw_rect(Rect2(o, vs.y - o - th, vs.x - 2 * o, th), c)
			draw_rect(Rect2(o, o + th, th, vs.y - 2 * o - 2 * th), c)
			draw_rect(Rect2(vs.x - o - th, o + th, th, vs.y - 2 * o - 2 * th), c)

	# placar (topo)
	_text(Vector2(0, 38), "MORTES %03d     ZUMBIS %03d" % [main.kills, main.alive_count() + main.pending], 26, white, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	_text(Vector2(0, 64), "CADA ZUMBI MORTO = NASCEM +2", 15, dim, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if main.best > 0:
		_text(Vector2(vs.x - 220, 30), "RECORDE %d" % main.best, 15, dim)

	# controles
	if logic.controls_t > 0.0:
		var a: float = clamp(logic.controls_t, 0.0, 1.0)
		var lines := ["WASD  mover", "MOUSE  mirar", "BOTÃO ESQ  atirar", "SHIFT  correr (arma pra cima, não atira)", "C / CTRL / ESPAÇO  deslizar (correndo)", "R  recarregar     1 / 2  pistola / M4", "G ou BOTÃO DIR  granada     ESC  pausa"]
		for i in lines.size():
			_text(Vector2(24, 110 + i * 22), lines[i], 16, Color(white.r, white.g, white.b, a * 0.9))

	# vida (baixo esquerda)
	var hx := 30.0
	var hy := vs.y - 60.0
	_text(Vector2(hx, hy - 8), "VIDA  %d" % int(ceil(player.health)), 15, dim)
	draw_rect(Rect2(hx, hy, 240, 10), Color(0, 0, 0, 0.5))
	var hp_col := Color(0.85, 0.2, 0.2) if player.health < 35.0 else Color(0.85, 0.85, 0.85)
	draw_rect(Rect2(hx, hy, 240 * player.health / player.max_health, 10), hp_col)

	# stamina (baixo centro)
	var sw := 220.0
	var sx := vs.x * 0.5 - sw * 0.5
	var sy := vs.y - 46.0
	_text(Vector2(sx, sy - 8), "STAMINA  %d" % int(player.stamina), 13, dim)
	draw_rect(Rect2(sx, sy, sw, 6), Color(0, 0, 0, 0.5))
	var st_col := Color(0.35, 0.95, 0.85) if not player._sprint_lock else Color(0.9, 0.5, 0.3)
	draw_rect(Rect2(sx, sy, sw * player.stamina / 100.0, 6), st_col)

	# arma (baixo direita)
	var px := vs.x - 330.0
	var py := vs.y - 92.0
	draw_rect(Rect2(px, py, 300, 70), Color(0.03, 0.04, 0.06, 0.65))
	var w: Dictionary = Player.WEAPONS[player.weapon]
	_text(Vector2(px + 14, py + 26), w["name"], 18, white)
	var res: int = player.reserve[player.weapon]
	var res_txt := "∞" if res < 0 else str(res)
	_text(Vector2(px + 14, py + 58), "%d" % player.ammo[player.weapon], 30, Color(1, 0.4, 0.3) if player.ammo[player.weapon] <= 5 else white)
	_text(Vector2(px + 70, py + 58), "/ %s" % res_txt, 18, dim)
	_text(Vector2(px + 150, py + 26), "1 PISTOLA", 13, white if player.weapon == "pistol" else dim)
	_text(Vector2(px + 150, py + 44), "2 M4", 13, white if player.weapon == "rifle" else dim)
	_text(Vector2(px + 150, py + 62), "G GRANADA x%d" % player.grenades, 13, Color(0.6, 1.0, 0.6) if player.grenades > 0 else dim)

	# mira
	var m := get_viewport().get_mouse_position()
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	var gap: float = 8.0 + player.spread_bonus * 3.0 + (6.0 if moving else 0.0)
	var cc := Color(1, 1, 1, 0.9)
	if player.state == "sprint" or player.state == "slide":
		cc = Color(1, 1, 1, 0.3)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(m + d * gap, m + d * (gap + 9.0), cc, 2.0)
	draw_circle(m, 1.6, cc)
	if _hit_t > 0.0:
		var hc := Color(1, 0.3, 0.25, _hit_t / 0.12)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(m + d * 6.0, m + d * 13.0, hc, 2.5)
	if player.is_reloading():
		var p := player.reload_progress()
		_text(m + Vector2(-60, 40), "RECARREGANDO", 13, white, HORIZONTAL_ALIGNMENT_CENTER, 120)
		draw_rect(Rect2(m.x - 40, m.y + 48, 80, 4), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(m.x - 40, m.y + 48, 80 * p, 4), white)
	elif player.ammo[player.weapon] == 0:
		_text(m + Vector2(-60, 40), "SEM MUNIÇÃO", 13, Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 120)

	if logic.message_t > 0.0:
		_text(Vector2(0, vs.y * 0.5 - 120), logic.message, 20, Color(1, 0.9, 0.5, min(1.0, logic.message_t)), HORIZONTAL_ALIGNMENT_CENTER, vs.x)

	# telas
	if player.dead:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.55))
		_text(Vector2(0, vs.y * 0.5 - 40), "VOCÊ MORREU", 54, Color(0.9, 0.2, 0.2), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 10), "Zumbis mortos: %d     Recorde: %d" % [main.kills, main.best], 22, white, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 50), "ENTER para recomeçar", 18, dim, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	elif get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.5))
		_text(Vector2(0, vs.y * 0.5), "PAUSADO", 44, white, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 40), "ESC para voltar", 18, dim, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
