class_name HudCorners
extends RefCounted
## Cantos de baixo: vida em gomos (esquerda) e arma com granadas (direita).

const SEG_W := 18.0
const SEG_H := 12.0
const SEG_STEP := 22.0
const SKEW := 4.4 # inclinação de ~20 graus
const LOW_HEALTH := 35.0
const NAME_SIZE := 20.0
const NAME_FLASH := 0.4 # o quanto o nome cresce no pisca da troca
const RES_SIZE := 15.0
const NAME_GAP := 10.0 # entre o nome e a reserva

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
	if player.god: # TEMPORÁRIO: sai junto com o modo imortal
		var vida_w := HudStyle.label().get_string_size("VIDA ", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(12.0 * s)).x
		HudStyle.text(hud, HudStyle.label(), Vector2(x0 + vida_w, y - 8.0 * s), "IMORTAL", roundi(12.0 * s), HudStyle.RED)
	var col := HudStyle.RED if player.health < LOW_HEALTH else HudStyle.CREAM
	var fill := HudLogic.health_fill(player.health, player.max_health)
	for i in fill.size():
		_seg(hud, x0 + i * SEG_STEP * s, y, fill[i], col, s)

static func _text_width(text: String, size: float) -> float:
	return HudStyle.stencil().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size)).x

## O que o nome (no tamanho do pisca) e a reserva ocupam no canto.
static func weapon_width(vs: Vector2, wname: String, res_txt: String) -> float:
	var s := HudStyle.scale_for(vs)
	return _text_width(wname, NAME_SIZE * s * (1.0 + NAME_FLASH)) + NAME_GAP * s + _text_width(res_txt, RES_SIZE * s)

static func _draw_weapon(hud: Hud, vs: Vector2, s: float) -> void:
	var player: Player = hud.player
	var logic: HudLogic = hud.logic
	var st := HudStyle.stencil()
	var right := vs.x * (1.0 - 0.035)
	var base := vs.y * 0.94

	# granadas: bolinha com alavanca, da direita para a esquerda
	var step := 18.0 * s
	for i in player.grenades:
		var cx := right - 6.0 * s - i * step
		var cy := base - 6.0 * s
		hud.draw_circle(Vector2(cx, cy), 6.0 * s, HudStyle.YELLOW)
		hud.draw_rect(Rect2(cx - 1.5 * s, cy - 11.0 * s, 3.0 * s, 6.0 * s), HudStyle.YELLOW)

	# nome da arma (pisca e cresce na troca) e reserva
	var k := logic.weapon_flash_t / HudLogic.WEAPON_FLASH_TIME
	var name_size := roundi(NAME_SIZE * s * (1.0 + NAME_FLASH * k))
	var name_col := HudStyle.YELLOW.lerp(Color.WHITE, k)
	var wname: String = Player.WEAPONS[player.weapon]["name"]
	var res: int = player.reserve[player.weapon]
	var res_txt := "∞" if res < 0 else str(res)
	var res_size := roundi(RES_SIZE * s)
	var w_res := _text_width(res_txt, res_size)
	var w_name := _text_width(wname, name_size)
	var y := base - 26.0 * s
	var xr := right - w_res
	HudStyle.text(hud, st, Vector2(xr, y), res_txt, res_size, Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.65))
	HudStyle.text(hud, st, Vector2(xr - NAME_GAP * s - w_name, y), wname, name_size, name_col)
