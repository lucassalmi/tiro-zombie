extends "res://tools/tests/test_base.gd"
## Testa as tabelas dos 4 túneis nos muros: onde ficam, para onde olham, a pegada da boca, o buraco no chão,
## a folga até o resto da arena e o "bloqueado" contando as bocas. Sem cena: só as tabelas.

const EPS := 0.001
const OBSTACLE_GAP := 2.0 # folga extra entre a pegada da boca e a de qualquer obstáculo
const POST_GAP := 0.5 # folga entre a boca e o poste de luz do mesmo muro
const CORNER_DISTANCE := 12.0 # a boca fica longe dos 4 cantos do helicóptero
const CORNERS: Array[Vector3] = [Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3(20, 0, -20), Vector3(-20, 0, -20)]
const DECOR_MARGIN := 0.5

func _initialize() -> void:
	var rows := ArenaLayout.TUNNELS
	_test_walls(rows)
	for t in rows:
		_test_direction(t)
		_test_footprint(t)
		_test_hole(t)
		_test_clearance(t)
	_test_decor_outside()
	finish()

func _side(t: Dictionary) -> Vector3:
	var d := ArenaLayout.tunnel_dir(t)
	return Vector3(d.z, 0, -d.x)

## Quatro linhas, uma por muro, todas na face de dentro e longe dos cantos.
func _test_walls(rows: Array[Dictionary]) -> void:
	check(rows.size() == 4, "quatro túneis (%d)" % rows.size())
	var ids := {}
	var walls := {}
	for t in rows:
		ids[t["id"]] = true
		var p: Vector3 = t["pos"]
		var on_x := absf(absf(p.x) - ArenaLayout.HALF_SIZE) < EPS
		var on_z := absf(absf(p.z) - ArenaLayout.HALF_SIZE) < EPS
		check(on_x != on_z, "%s: na face de dentro de um muro só" % t["id"])
		var along := absf(p.z) if on_x else absf(p.x)
		check(along <= ArenaLayout.HALF_SIZE - 8.0, "%s: a 8 m ou mais do canto (%.1f)" % [t["id"], along])
		walls["x%d" % signf(p.x) if on_x else "z%d" % signf(p.z)] = true
	check(ids.size() == 4, "quatro ids diferentes")
	check(walls.size() == 4, "um túnel em cada um dos 4 muros")

func _test_direction(t: Dictionary) -> void:
	var d := ArenaLayout.tunnel_dir(t)
	check(absf(d.length() - 1.0) < EPS, "%s: direção de tamanho 1" % t["id"])
	check(absf(maxf(absf(d.x), absf(d.z)) - 1.0) < EPS, "%s: direção perpendicular ao muro" % t["id"])
	check(d.dot(-(t["pos"] as Vector3)) > 0.0, "%s: a direção aponta para dentro da arena" % t["id"])
	var mouth := ArenaLayout.tunnel_mouth(t)
	check(mouth.distance_to((t["pos"] as Vector3) + d * ArenaLayout.TUNNEL_DEPTH) < EPS, "%s: a boca fica a 3,45 m do muro" % t["id"])

## A pegada cobre o painel e o poço, e só eles.
func _test_footprint(t: Dictionary) -> void:
	var pos: Vector3 = t["pos"]
	var d := ArenaLayout.tunnel_dir(t)
	var side := _side(t)
	var fp := ArenaLayout.tunnel_footprint(t)
	check(ArenaLayout.in_footprint(fp, pos + d * 0.1, 0.0), "%s: perto do muro é pegada" % t["id"])
	check(ArenaLayout.in_footprint(fp, pos + d * 3.4 + side * 1.5, 0.0), "%s: o canto da frente é pegada" % t["id"])
	check(not ArenaLayout.in_footprint(fp, pos + d * 3.5, 0.0), "%s: depois da frente já não é" % t["id"])
	check(not ArenaLayout.in_footprint(fp, pos + d * 1.0 + side * 1.6, 0.0), "%s: ao lado já não é" % t["id"])
	check(ArenaLayout.is_blocked(fp["pos"], 0.0), "%s: o meio da pegada é bloqueado" % t["id"])
	check(not ArenaLayout.is_blocked(ArenaLayout.tunnel_mouth(t) + d * 1.2, 0.0), "%s: 1,2 m na frente da boca é livre" % t["id"])
	check(ArenaLayout.in_any_tunnel(pos + d * 1.0, 0.0), "%s: in_any_tunnel acha a boca" % t["id"])

func _test_hole(t: Dictionary) -> void:
	var pos: Vector3 = t["pos"]
	var d := ArenaLayout.tunnel_dir(t)
	var rect := ArenaLayout.tunnel_hole_rect(t)
	var mid := pos + d * 1.8
	check(rect.has_point(Vector2(mid.x, mid.z)), "%s: o buraco cobre o meio do poço" % t["id"])
	var fp := ArenaLayout.tunnel_footprint(t)
	for corner in [rect.position, rect.position + Vector2(rect.size.x, 0), rect.position + Vector2(0, rect.size.y), rect.end]:
		check(ArenaLayout.in_footprint(fp, Vector3(corner.x, 0, corner.y), 0.0), "%s: o canto do buraco %s fica dentro da pegada" % [t["id"], str(corner)])

## A boca fica longe dos obstáculos, das luzes do meio, dos postes do mesmo muro e dos cantos.
func _test_clearance(t: Dictionary) -> void:
	var fp := ArenaLayout.tunnel_footprint(t)
	var c := Vector2(fp["pos"].x, fp["pos"].z)
	var radius := ArenaLayout.footprint_radius(fp)
	for o in ArenaLayout.OBSTACLES:
		var dist := c.distance_to(Vector2(o["pos"].x, o["pos"].z))
		var need := radius + ArenaLayout.footprint_radius(o) + OBSTACLE_GAP
		check(dist >= need, "%s longe de %s (%.1f de %.1f m)" % [t["id"], o["id"], dist, need])
	for light in ArenaLayout.CENTER_LIGHTS:
		var dist := c.distance_to(Vector2(light.x, light.z))
		check(dist >= radius + ArenaLayout.LIGHT_CLEARANCE, "%s longe da luz em %s (%.1f m)" % [t["id"], str(light), dist])
	var pos: Vector3 = t["pos"]
	var on_x := absf(absf(pos.x) - ArenaLayout.HALF_SIZE) < EPS
	for post in ArenaLayout.POSTS:
		var pp: Vector3 = post["pos"]
		var same_wall := signf(pp.x) == signf(pos.x) and absf(pp.x) > ArenaLayout.HALF_SIZE if on_x else signf(pp.z) == signf(pos.z) and absf(pp.z) > ArenaLayout.HALF_SIZE
		if same_wall:
			var along := absf(pp.z - pos.z) if on_x else absf(pp.x - pos.x)
			check(along >= ArenaLayout.TUNNEL_WIDTH / 2.0 + POST_GAP, "%s longe do poste em %s (%.1f m)" % [t["id"], str(pp), along])
	for corner in CORNERS:
		check(ArenaLayout.tunnel_mouth(t).distance_to(corner) >= CORNER_DISTANCE, "%s a %d m ou mais do canto %s" % [t["id"], int(CORNER_DISTANCE), str(corner)])

func _test_decor_outside() -> void:
	var bad := 0
	for row in ArenaLayout.INSIDE_DECOR:
		if ArenaLayout.in_any_tunnel(row["pos"], DECOR_MARGIN):
			bad += 1
	check(bad == 0, "nenhum enfeite solto dentro de uma boca (%d)" % bad)
