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
	if _scope_open(player):
		_draw_scope(hud, vs, s)
		return
	_draw_reticle(hud, player, s)

## Luneta aberta: mirando com arma que tem zoom (a sniper), de pé ou agachado.
static func _scope_open(player: Player) -> bool:
	return player.aiming and player.zoom_factor() > 0.0 and not player.dead

## Visão pela luneta: a tela escurece em volta de um círculo, com retículo e marcas de elevação.
static func _draw_scope(hud: Hud, vs: Vector2, s: float) -> void:
	var c := vs * 0.5
	var r: float = minf(vs.x, vs.y) * 0.37
	# anel preto gigante: deixa livre só o círculo do meio
	var ring := vs.length()
	hud.draw_arc(c, r + ring * 0.5, 0.0, TAU, 96, Color(0, 0, 0, 0.97), ring, false)
	hud.draw_arc(c, r, 0.0, TAU, 96, Color(0.05, 0.05, 0.05, 0.9), 3.0 * s, true)
	var line := Color(0.02, 0.02, 0.02, 0.95)
	var thin := 1.6 * s
	hud.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), line, thin)
	hud.draw_line(c - Vector2(0, r), c + Vector2(0, r), line, thin)
	# marcas de elevação embaixo e de vento nos lados
	for i in range(1, 5):
		var d := r * 0.17 * i
		var t := 7.0 * s if i % 2 == 0 else 4.0 * s
		hud.draw_line(c + Vector2(-t, d), c + Vector2(t, d), line, thin)
		hud.draw_line(c + Vector2(d, -t), c + Vector2(d, t), line, thin)
		hud.draw_line(c + Vector2(-d, -t), c + Vector2(-d, t), line, thin)
	hud.draw_circle(c, 2.0 * s, Color(0.6, 0.05, 0.05, 0.95))
	var player: Player = hud.player
	var size := roundi(13.0 * s)
	HudStyle.text(hud, HudStyle.stencil(), c + Vector2(r * 0.52, r * 0.78), "%d" % player.slot_ammo(), size, HudStyle.CREAM)

static func _draw_stamina(hud: Hud, player: Player, s: float) -> void:
	var a: float = hud.logic.stamina_alpha
	if a <= 0.0 or hud.main.cam == null:
		return
	var c: Vector2 = hud.main.cam.unproject_position(player.global_position)
	if player.shoulder:
		c = hud.get_viewport_rect().size * 0.5 + Vector2.DOWN * 30.0 * s
	var r := 24.0 * s
	var from := deg_to_rad(30.0)
	var to := deg_to_rad(150.0)
	_arc(hud, c, r, from, to, Color(1, 1, 1, 0.13 * a), 3.0 * s)
	var col := HudStyle.TIRED if player._sprint_lock else HudStyle.YELLOW
	col.a = a
	_arc(hud, c, r, from, from + (to - from) * clampf(player.stamina / 100.0, 0.0, 1.0), col, 3.0 * s)

static func _draw_reticle(hud: Hud, player: Player, s: float) -> void:
	var m := hud.get_viewport().get_mouse_position()
	if player.shoulder:
		m = hud.get_viewport_rect().size * 0.5
	elif hud.main.auto_aim != null:
		m = hud.main.cam.unproject_position(hud.main.auto_aim)
	var fade := 0.3 if (player.state == "sprint" or player.state == "slide") else 1.0
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	var r := RING_R * s
	var w := 3.0 * s
	var mag: int = player.slot_mag()
	var ammo: int = player.slot_ammo()
	var state := HudLogic.ammo_state(ammo, player.is_reloading() and not player.grenade_slot)
	var cream := Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, fade)
	var red := Color(HudStyle.RED.r, HudStyle.RED.g, HudStyle.RED.b, fade)
	var yellow := Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, fade)

	# anel
	var top := -PI * 0.5
	_arc(hud, m, r, 0.0, TAU, Color(1, 1, 1, 0.13 * fade), w)
	match state:
		"ok":
			_arc(hud, m, r, top, top + TAU * float(ammo) / float(mag), cream, w)
		"low":
			_arc(hud, m, r, top, top + TAU * float(ammo) / float(mag), red, w)
		"reload":
			_arc(hud, m, r, top, top + TAU * clampf(player.reload_progress(), 0.0, 1.0), yellow, w)

	# número da munição (não aparece recarregando)
	if state != "reload":
		var shake := Vector2.ZERO
		if state == "empty":
			shake = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) * s
		var num_col := cream if state == "ok" else red
		var size := roundi(15.0 * s)
		HudStyle.text(hud, st, m + Vector2(32.0 * s, size * 0.35) + shake, str(ammo), size, num_col)
	# avisos embaixo
	var ls := roundi(12.0 * s)
	if state == "empty":
		var falta := "SEM GRANADA" if player.grenade_slot else "SEM MUNIÇÃO"
		HudStyle.text(hud, lb, m + Vector2(-60.0 * s, 40.0 * s), falta, ls, red, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * s)
	elif state == "reload":
		HudStyle.text(hud, lb, m + Vector2(-60.0 * s, 40.0 * s), "RECARREGANDO", ls, yellow, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * s)

	# 4 tracinhos dentro do anel: abrem com a dispersão e com o movimento (mirando, fecham)
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	var gap := clampf(5.0 + player.spread_bonus * 1.0 + (3.0 if moving else 0.0), 5.0, 13.0) * s
	if player.aiming:
		gap *= 0.6
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		hud.draw_line(m + d * gap, m + d * (gap + 5.0 * s), Color(1, 1, 1, 0.9 * fade), 2.0 * s)
	hud.draw_circle(m, 1.6 * s, Color(1, 1, 1, 0.9 * fade))

	# X vermelho de acerto
	if hud._hit_t > 0.0:
		var hc := Color(1, 0.3, 0.25, hud._hit_t / 0.12)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			hud.draw_line(m + d * 6.0 * s, m + d * 13.0 * s, hc, 2.5 * s)
