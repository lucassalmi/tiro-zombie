class_name HudCorners
extends RefCounted
## Cantos de baixo: vida em gomos (esquerda) e arma com granadas (direita).

const SEG_W := 18.0
const SEG_H := 12.0
const SEG_STEP := 22.0
const SKEW := 4.4 # inclinação de ~20 graus
const LOW_HEALTH := 35.0

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	_draw_health(hud, vs, s)
	_draw_weapon(hud, vs, s)

static func _seg(hud: Hud, x: float, y: float, frac: float, col: Color, s: float) -> void:
	var w := SEG_W * s
	var h := SEG_H * s
	var k := SKEW * s
	hud.draw_colored_polygon(PackedVector2Array([Vector2(x + k, y), Vector2(x + k + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), Color(1, 1, 1, 0.13))
	if frac > 0.0:
		var f := w * frac
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x + k, y), Vector2(x + k + f, y), Vector2(x + f, y + h), Vector2(x, y + h)]), col)

static func _draw_health(hud: Hud, vs: Vector2, s: float) -> void:
	var player: Player = hud.player
	var x0 := vs.x * 0.035
	var base := vs.y * 0.94
	var y := base - SEG_H * s
	HudStyle.text(hud, HudStyle.label(), Vector2(x0, y - 8.0 * s), "VIDA", roundi(12.0 * s), HudStyle.YELLOW)
	var col := HudStyle.RED if player.health < LOW_HEALTH else HudStyle.CREAM
	var fill := HudLogic.health_fill(player.health, player.max_health)
	for i in fill.size():
		_seg(hud, x0 + i * SEG_STEP * s, y, fill[i], col, s)

static func _draw_weapon(hud: Hud, vs: Vector2, s: float) -> void:
	var player: Player = hud.player
	var logic: HudLogic = hud.logic
	var st := HudStyle.stencil()
	var right := vs.x * (1.0 - 0.035)
	var base := vs.y * 0.94

	# granadas: bolinha com alavanca, da direita para a esquerda (branca = granada na mão)
	var step := 18.0 * s
	var gcol := Color.WHITE if player.grenade_slot else HudStyle.YELLOW
	for i in player.grenades:
		var cx := right - 6.0 * s - i * step
		var cy := base - 6.0 * s
		hud.draw_circle(Vector2(cx, cy), 6.0 * s, gcol)
		hud.draw_rect(Rect2(cx - 1.5 * s, cy - 11.0 * s, 3.0 * s, 6.0 * s), gcol)

	# nome da arma (pisca e cresce na troca) e reserva
	var k := logic.weapon_flash_t / HudLogic.WEAPON_FLASH_TIME
	var mult := 1.0 + 0.4 * k
	var name_size := roundi(20.0 * s * mult)
	var name_col := HudStyle.YELLOW.lerp(Color.WHITE, k)
	var wname: String = player.slot_label()
	var res: int = player.slot_reserve()
	var res_txt := "" if res == -2 else ("∞" if res < 0 else str(res))
	var res_size := roundi(15.0 * s)
	var w_res := st.get_string_size(res_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, res_size).x
	var w_name := st.get_string_size(wname, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var y := base - 26.0 * s
	var xr := right - w_res
	HudStyle.text(hud, st, Vector2(xr, y), res_txt, res_size, Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.65))
	HudStyle.text(hud, st, Vector2(xr - 10.0 * s - w_name, y), wname, name_size, name_col)
