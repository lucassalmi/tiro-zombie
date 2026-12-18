extends "res://tools/tests/test_base.gd"
## Os 4 cantos do pouso (sem cena): a porta vira para o meio, a pegada cabe e não encosta em nada, a porta é livre
## e o bloqueio do pouso vale só enquanto está pousado.

const DOOR := Vector3(3.2, 0.0, -0.4) # o ponto no chão em frente à porta (a const dele é do Helicopter, Tarefa 5)
const DOOR_FREE_LENGTH := 6.0
const PROP_MARGIN := 0.5
const WALL_GAP := 0.4
const ROTOR_RADIUS := 7.45
const POST_GAP := 1.0

func _initialize() -> void:
	ArenaLayout.clear_temp_blocks()
	for i in ArenaLayout.HELI_CORNERS.size():
		_test_corner(i)
	_test_temp_block()
	finish()

func _footprint_samples(xf: Transform3D, grow: float) -> Array[Vector3]:
	var r := ArenaLayout.HELI_FOOTPRINT.grow(grow)
	var out: Array[Vector3] = []
	var x := r.position.x
	while x <= r.end.x + 0.001:
		var z := r.position.y
		while z <= r.end.y + 0.001:
			out.append(xf * Vector3(x, 0.0, z))
			z += 0.25
		x += 0.25
	return out

func _test_corner(i: int) -> void:
	var xf := ArenaLayout.heli_rest(i)
	var mast: Vector3 = ArenaLayout.HELI_CORNERS[i]["mast"]
	var door_dir := (xf.basis * Vector3.RIGHT).normalized()
	check(door_dir.dot((-mast).normalized()) > 0.7, "canto %d: a porta vira para o meio" % i)

	for c in ArenaLayout.heli_outline(xf):
		check(absf(c.x) <= ArenaLayout.HALF_SIZE - WALL_GAP and absf(c.z) <= ArenaLayout.HALF_SIZE - WALL_GAP, "canto %d: a pegada fica a 0,4 m do muro (%s)" % [i, str(c)])

	var touched := 0
	for s in _footprint_samples(xf, PROP_MARGIN):
		if ArenaLayout.is_blocked(s, 0.0):
			touched += 1
	check(touched == 0, "canto %d: a pegada (+0,5 m) não encosta em obstáculo nem túnel (%d pontos)" % [i, touched])
	var grown := ArenaLayout.HELI_FOOTPRINT.grow(PROP_MARGIN)
	for post in ArenaLayout.POSTS:
		var local: Vector3 = xf.affine_inverse() * (post["pos"] as Vector3)
		check(not grown.has_point(Vector2(local.x, local.z)), "canto %d: a pegada não encosta no poste %s" % [i, str(post["pos"])])
		var d := Vector2((post["pos"] as Vector3).x - mast.x, (post["pos"] as Vector3).z - mast.z).length()
		check(d - ROTOR_RADIUS >= POST_GAP, "canto %d: o disco da hélice fica a 1 m do poste (%.2f)" % [i, d - ROTOR_RADIUS])
	for light in ArenaLayout.CENTER_LIGHTS:
		var local: Vector3 = xf.affine_inverse() * light
		check(not grown.has_point(Vector2(local.x, local.z)), "canto %d: a pegada não cobre a luz do meio %s" % [i, str(light)])

	var blocked := 0
	var d := 0.0
	while d <= DOOR_FREE_LENGTH:
		var p: Vector3 = xf * DOOR + door_dir * d
		if ArenaLayout.is_blocked(p, 0.5):
			blocked += 1
		d += 0.5
	check(blocked == 0, "canto %d: a porta e os 6 m na frente dela são livres (%d bloqueados)" % [i, blocked])

func _test_temp_block() -> void:
	ArenaLayout.add_temp_block(ArenaLayout.heli_rest(0), ArenaLayout.HELI_FOOTPRINT)
	check(ArenaLayout.is_blocked(ArenaLayout.HELI_CORNERS[0]["mast"], 0.0), "pousado: o mastro do canto 0 fica bloqueado")
	for i in range(1, 4):
		check(not ArenaLayout.is_blocked(ArenaLayout.HELI_CORNERS[i]["mast"], 0.0), "o mastro do canto %d não" % i)
	ArenaLayout.clear_temp_blocks()
	for i in 4:
		check(not ArenaLayout.is_blocked(ArenaLayout.HELI_CORNERS[i]["mast"], 0.0), "limpo: o mastro do canto %d livre" % i)
