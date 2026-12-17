class_name HudAim
extends RefCounted
## Mira com anel de munição (na posição do mouse) e arco de fôlego embaixo do soldado.

const RING_R := 22.0
const BG := Color(1, 1, 1, 0.13)

static func _arc(hud: Hud, c: Vector2, r: float, from: float, to: float, col: Color, w: float) -> void:
	if absf(to - from) < 0.001:
		return
	hud.draw_arc(c, r, from, to, 40, col, w, true)

static func draw(hud: Hud) -> void:
	var player: Player = hud.player
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	_draw_stamina(hud, player, s)
	_draw_reticle(hud, player, s)

static func _draw_stamina(hud: Hud, player: Player, s: float) -> void:
	var a: float = hud.logic.stamina_alpha
	if a <= 0.0 or hud.main.cam == null:
		return
	var c: Vector2 = hud.main.cam.unproject_position(player.global_position)
	var r := 24.0 * s
	var from := deg_to_rad(30.0)
	var to := deg_to_rad(150.0)
	_arc(hud, c, r, from, to, Color(1, 1, 1, 0.13 * a), 3.0 * s)
	var col := HudStyle.TIRED if player._sprint_lock else HudStyle.YELLOW
	col.a = a
	_arc(hud, c, r, from, from + (to - from) * clampf(player.stamina / 100.0, 0.0, 1.0), col, 3.0 * s)

static func _draw_reticle(hud: Hud, player: Player, s: float) -> void:
	var m := hud.get_viewport().get_mouse_position()
	var fade := 0.3 if (player.state == "sprint" or player.state == "slide") else 1.0
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var r := RING_R * s
	var w := 3.0 * s
	var mag: int = Player.WEAPONS[player.weapon]["mag"]
	var ammo: int = player.ammo[player.weapon]
	var state := HudLogic.ammo_state(ammo, player.is_reloading(), mag)
	var cream := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, fade)
	var red := Color(HudStyle.RED.r, HudStyle.RED.g, HudStyle.RED.b, fade)
	var yellow := Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, fade)

	var shells: bool = state == "reload" and Player.WEAPONS[player.weapon]["kind"] == "shotgun" # cartuchos entrando

	# anel
	var top := -PI * 0.5
	_arc(hud, m, r, 0.0, TAU, Color(1, 1, 1, 0.13 * fade), w)
	match state:
		"ok":
			_arc(hud, m, r, top, top + TAU * float(ammo) / float(mag), cream, w)
		"low":
			_arc(hud, m, r, top, top + TAU * float(ammo) / float(mag), red, w)
		"reload":
			var fill := float(ammo) / float(mag) if shells else clampf(player.reload_progress(), 0.0, 1.0)
			_arc(hud, m, r, top, top + TAU * fill, yellow, w)

	# número da munição (recarregando, só o das escopetas, que sobe a cada cartucho)
	if state != "reload" or shells:
		var shake := Vector2.ZERO
		if state == "empty":
			shake = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) * s
		var num_col := yellow if shells else (cream if state == "ok" else red)
		var size := roundi(15.0 * s)
		HudStyle.text(hud, st, m + Vector2(32.0 * s, size * 0.35) + shake, str(ammo), size, num_col)
	# avisos embaixo
	var ls := roundi(12.0 * s)
	if state == "empty":
		HudStyle.text(hud, lb, m + Vector2(-60.0 * s, 40.0 * s), "SEM MUNIÇÃO", ls, red, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * s)
	elif state == "reload":
		HudStyle.text(hud, lb, m + Vector2(-60.0 * s, 40.0 * s), "RECARREGANDO", ls, yellow, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * s)

	# 4 tracinhos dentro do anel: abrem com a dispersão e com o movimento
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	var gap := clampf(5.0 + player.spread_bonus * 1.0 + (3.0 if moving else 0.0), 5.0, 13.0) * s
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		hud.draw_line(m + d * gap, m + d * (gap + 5.0 * s), Color(1, 1, 1, 0.9 * fade), 2.0 * s)
	hud.draw_circle(m, 1.6 * s, Color(1, 1, 1, 0.9 * fade))

	# X vermelho de acerto
	if hud._hit_t > 0.0:
		var hc := Color(1, 0.3, 0.25, hud._hit_t / 0.12)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			hud.draw_line(m + d * 6.0 * s, m + d * 13.0 * s, hc, 2.5 * s)
