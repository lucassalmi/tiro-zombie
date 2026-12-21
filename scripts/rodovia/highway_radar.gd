class_name HighwayRadar
extends RefCounted
## Radar local. A parte de cima aponta sempre para a direção da câmera.

const RANGE := 38.0
const RADIUS := 82.0
const ROAD := Color("#384652")
const RAMP := Color("#2e3943")
const GRID := Color(0.80, 0.90, 1.0, 0.18)
const BRIDGE := [Vector2(-10, HighwayEnds.NORTH), Vector2(10, HighwayEnds.NORTH), Vector2(10, HighwayEnds.SOUTH), Vector2(-10, HighwayEnds.SOUTH)]
const STORE := [Vector2(-33, 94), Vector2(-21, 94), Vector2(-21, 111), Vector2(-33, 111)]
const NORTH := [Vector2(0,-71), Vector2(95,-65), Vector2(148,-41), Vector2(120,-37), Vector2(85,-50), Vector2(0,-55)]
const SOUTH := [Vector2(0,69), Vector2(61,67), Vector2(106,53), Vector2(140,38), Vector2(161,46), Vector2(107,69), Vector2(66,84), Vector2(0,87)]
const FREEWAY := [Vector2(HighwayEnds.WEST, 2), Vector2(HighwayEnds.EAST, 2), Vector2(HighwayEnds.EAST, 46), Vector2(HighwayEnds.WEST, 46)]

static func draw(hud: Hud) -> void:
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var center := Vector2(vs.x - 110.0 * s, 108.0 * s)
	var r := RADIUS * s
	var pos := hud.player.global_position
	var yaw := hud.player.shoulder.yaw
	var view := Transform2D(yaw, Vector2.ZERO).scaled(Vector2.ONE * (r / RANGE))
	view.origin = center - view * Vector2(pos.x, pos.z)
	hud.draw_circle(center, r + 3.0 * s, Color(0.025, 0.045, 0.062, 0.91), true, -1, true)
	var edge := PackedVector2Array()
	for i in 48:
		edge.append(center + Vector2.UP.rotated(TAU * i / 48.0) * r)
	# Sob o viaduto só as duas pistas da via expressa interessam.
	for sign_x in [-1, 1]:
		_road(hud, edge, view, FREEWAY, ROAD if pos.y < -4.0 else RAMP, Vector2(1, sign_x))
		if pos.y >= -4.0 or absf(pos.x) > 48.0:
			_road(hud, edge, view, NORTH, ROAD, Vector2(sign_x, 1))
			_road(hud, edge, view, SOUTH, ROAD, Vector2(sign_x, 1))
	if pos.y >= -4.0:
		_road(hud, edge, view, STORE, Color("#67747d"))
		_road(hud, edge, view, BRIDGE, ROAD)

	hud.draw_circle(center, r * 0.5, GRID, false, s, true)
	hud.draw_circle(center, r, HudMinimap.BORDER, false, 1.6 * s, true)
	for i in 12:
		var dir := Vector2.UP.rotated(yaw + TAU * i / 12.0)
		hud.draw_line(center + dir * (r - 5 * s), center + dir * r, GRID, 2.0 * s)
	var north := center + Vector2.UP.rotated(yaw) * (r + 11 * s)
	HudStyle.text(hud, HudStyle.stencil(), north + Vector2(-8, 5) * s, "N", roundi(14 * s), HudStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 16 * s)
	var cone := PackedVector2Array([center])
	var half_angle := atan(tan(deg_to_rad(hud.player.shoulder.fov * 0.5)) * vs.aspect())
	for i in 17:
		cone.append(center + Vector2.UP.rotated(half_angle * (i / 8.0 - 1.0)) * r)
	hud.draw_colored_polygon(cone, Color(0.5, 0.85, 1.0, 0.15))

	for child in hud.main.world.get_children():
		if child is Pickup:
			var p: Vector2 = view * Vector2(child.position.x, child.position.z)
			if center.distance_to(p) < r and absf(child.position.y - pos.y) < 4.0:
				hud.draw_circle(p, 3.2 * s, HudMinimap.ITEM_COLOR)
	for node in hud.get_tree().get_nodes_in_group("zombies"):
		var enemy := node as Zombie
		var location := enemy.global_position
		var delta := location.y - pos.y
		var dot: Dictionary = HudMinimap.DOTS[enemy.kind]
		var p := view * Vector2(location.x, location.z)
		p = center + (p - center).limit_length(r - 6.0 * s)
		var size := (float(dot.r) + 1.5) * s
		hud.draw_circle(p, size + s, Color("#10151a"), true, -1, true)
		hud.draw_circle(p, size, dot.cor, true, -1, true)
		if absf(delta) > 3.5:
			var tip := p + Vector2.UP * signf(delta) * (size + 5 * s)
			var back := tip + Vector2.DOWN * signf(delta) * 3 * s
			hud.draw_polyline(PackedVector2Array([back + Vector2.LEFT * size, tip, back + Vector2.RIGHT * size]), HudStyle.CREAM, 2 * s, true)
	hud.draw_colored_polygon(PackedVector2Array([center + Vector2.UP * 9 * s,
		center + Vector2(6, 6) * s, center + Vector2.DOWN * 3 * s, center + Vector2(-6, 6) * s]), Color.WHITE)

static func _road(hud: Hud, edge: PackedVector2Array, view: Transform2D, points: Array, color: Color, mirror := Vector2.ONE) -> void:
	var road := PackedVector2Array()
	for p in points:
		road.append(view * (p * mirror))
	for part in Geometry2D.intersect_polygons(edge, road):
		if part.size() >= 3:
			hud.draw_colored_polygon(part, color)
