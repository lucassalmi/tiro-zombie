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
const MARGIN_X := 0.035
const BASE_Y := 0.94
const ICON_STEP := 18.0 # granadas e equipamentos, da direita para a esquerda
const ICON_SIZE := Vector2(12.0, 17.0)
const GEAR_GAP := 8.0 # entre as granadas e o equipamento
const VEST_SEGMENTS := 5
const VEST_LIFT := 24.0 # o colete fica acima da palavra VIDA
const VEST_COLOR := Color("#93AFC0")

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	_draw_health(hud, vs, s)
	_draw_armor(hud, vs, s)
	_draw_weapon(hud, vs, s)
	_draw_gear(hud, vs, s)

## Os lugares dos ícones do canto direito (granadas e, depois delas, o equipamento).
static func grenade_rects(vs: Vector2, count: int) -> Array[Rect2]:
	return _icon_rects(vs, 0.0, count)

static func gear_rects(vs: Vector2, grenades: int, count: int) -> Array[Rect2]:
	var skip := grenades * ICON_STEP + (GEAR_GAP if grenades > 0 else 0.0)
	return _icon_rects(vs, skip, count)

static func _icon_rects(vs: Vector2, skip: float, count: int) -> Array[Rect2]:
	var s := HudStyle.scale_for(vs)
	var right := vs.x * (1.0 - MARGIN_X) - skip * s
	var out: Array[Rect2] = []
	for i in count:
		out.append(Rect2(Vector2(right - ICON_SIZE.x * s - i * ICON_STEP * s, vs.y * BASE_Y - ICON_SIZE.y * s), ICON_SIZE * s))
	return out

static func health_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var top := vs.y * BASE_Y - (SEG_H + 20.0) * s # conta a palavra VIDA
	return Rect2(vs.x * MARGIN_X, top, (10 * SEG_STEP + SKEW) * s, (SEG_H + 20.0) * s)

static func armor_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var top := vs.y * BASE_Y - (SEG_H + VEST_LIFT + SEG_H) * s
	return Rect2(vs.x * MARGIN_X, top, (VEST_SEGMENTS * SEG_STEP + SKEW) * s, SEG_H * s)

static func name_rect(vs: Vector2, wname: String, res_txt: String) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var width := weapon_width(vs, wname, res_txt)
	var height := NAME_SIZE * (1.0 + NAME_FLASH) * s
	return Rect2(vs.x * (1.0 - MARGIN_X) - width, vs.y * BASE_Y - 26.0 * s - height, width, height)

static func _draw_armor(hud: Hud, vs: Vector2, s: float) -> void:
	var armor: float = hud.player.armor
	if armor <= 0.0:
		return
	var r := armor_rect(vs)
	HudStyle.text(hud, HudStyle.label(), Vector2(r.position.x, r.position.y - 8.0 * s), "COLETE", roundi(12.0 * s), VEST_COLOR)
	var each: float = Shop.GEAR[Shop.VEST]["max"] / float(VEST_SEGMENTS)
	for i in VEST_SEGMENTS:
		_seg(hud, r.position.x + i * SEG_STEP * s, r.position.y, clampf(armor / each - i, 0.0, 1.0), VEST_COLOR, s)

## Garrafinhas (molotov) ou disquinhos (mina), só quando há algum.
static func _draw_gear(hud: Hud, vs: Vector2, s: float) -> void:
	var player: Player = hud.player
	if player.gear == "" or player.gear_count <= 0:
		return
	for r in gear_rects(vs, player.grenades, player.gear_count):
		var c := r.get_center()
		if player.gear == "mina":
			hud.draw_circle(Vector2(c.x, r.end.y - 6.0 * s), 6.0 * s, HudStyle.YELLOW)
			hud.draw_circle(Vector2(c.x, r.end.y - 6.0 * s), 2.0 * s, HudStyle.INK)
		else:
			hud.draw_rect(Rect2(c.x - 4.0 * s, r.end.y - 11.0 * s, 8.0 * s, 11.0 * s), HudStyle.YELLOW)
			hud.draw_rect(Rect2(c.x - 1.5 * s, r.position.y + 2.0 * s, 3.0 * s, 5.0 * s), HudStyle.YELLOW)
			hud.draw_circle(Vector2(c.x + 1.0 * s, r.position.y + 1.5 * s), 2.0 * s, HudStyle.RED)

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
