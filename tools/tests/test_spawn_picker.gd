extends "res://tools/tests/test_base.gd"
## Testa quem escolhe onde o infectado nasce (SpawnPicker): perto da boca de um túnel e fora da tela, com mais chance
## nos túneis mais perto do soldado, e as saídas quando nenhum túnel serve. Sem cena: o "fora da tela" é de mentira.

const SEEDS := 200
const DRAWS := 2000
const FAR_PASS := 15.0 # no teste "nenhum túnel serve", o quadrado do meio onde se esconde
const EPS := 0.001

func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r

func _always() -> Callable:
	return func(_p: Vector3) -> bool: return true

func _never() -> Callable:
	return func(_p: Vector3) -> bool: return false

func _initialize() -> void:
	_test_spot_rules()
	_test_more_chance_near()
	_test_middle()
	_test_only_where_unseen()
	_test_moving_soldier()
	_test_no_tunnel_serves()
	_test_nothing_off_screen()
	_test_same_seed()
	_test_weight()
	finish()

func _share(soldier: Vector3, hidden: Callable) -> Array[float]:
	var count: Array[int] = [0, 0, 0, 0]
	var rng := _rng(7)
	for i in DRAWS:
		var spot := SpawnPicker.pick(rng, soldier, hidden)
		count[spot["tunnel"]] += 1
	var out: Array[float] = []
	for c in count:
		out.append(float(c) / DRAWS)
	return out

func _tunnel_index(id: String) -> int:
	for i in ArenaLayout.TUNNELS.size():
		if ArenaLayout.TUNNELS[i]["id"] == id:
			return i
	return -1

## Todo ponto sai do anel de 2 a 8 m da boca, para o lado de dentro, e passa nas regras do ponto.
func _test_spot_rules() -> void:
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	var bad := {"tunnel": 0, "inside": 0, "blocked": 0, "near": 0, "ring": 0, "facing": 0}
	for s in SEEDS:
		var spot := SpawnPicker.pick(_rng(s), Vector3.ZERO, _always())
		var p: Vector3 = spot["pos"]
		if spot["tunnel"] < 0:
			bad["tunnel"] += 1
			continue
		var t: Dictionary = ArenaLayout.TUNNELS[spot["tunnel"]]
		bad["inside"] += 0 if absf(p.x) <= limit and absf(p.z) <= limit else 1
		bad["blocked"] += 1 if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN) else 0
		bad["near"] += 1 if Vector2(p.x, p.z).length() < SpawnPicker.MIN_SOLDIER_DISTANCE else 0
		var from_mouth := p - ArenaLayout.tunnel_mouth(t)
		var dist := from_mouth.length()
		bad["ring"] += 0 if dist >= SpawnPicker.RING_MIN - EPS and dist <= SpawnPicker.RING_MAX + EPS else 1
		bad["facing"] += 0 if from_mouth.dot(ArenaLayout.tunnel_dir(t)) >= -EPS else 1
	for k in bad:
		check(bad[k] == 0, "em %d sementes: %s fora da regra (%d)" % [SEEDS, k, bad[k]])

func _test_more_chance_near() -> void:
	var share := _share(Vector3(-20, 0, -20), _always())
	var north := share[_tunnel_index("tunel_norte")]
	var west := share[_tunnel_index("tunel_oeste")]
	check(north + west >= 0.7, "perto do canto noroeste: norte e oeste dão pelo menos 70%% (%.0f%%)" % ((north + west) * 100.0))
	check(share[_tunnel_index("tunel_sul")] > 0.02 and share[_tunnel_index("tunel_leste")] > 0.02, "e sul e leste ainda aparecem (%.1f%% e %.1f%%)" % [share[_tunnel_index("tunel_sul")] * 100.0, share[_tunnel_index("tunel_leste")] * 100.0])

func _test_middle() -> void:
	var share := _share(Vector3.ZERO, _always())
	for i in share.size():
		check(share[i] >= 0.18 and share[i] <= 0.32, "no meio, %s fica entre 18%% e 32%% (%.1f%%)" % [ArenaLayout.TUNNELS[i]["id"], share[i] * 100.0])

func _test_only_where_unseen() -> void:
	var south_side := func(p: Vector3) -> bool: return p.z > 0.0
	var north_draws := 0
	var wrong_side := 0
	for s in 300:
		var spot := SpawnPicker.pick(_rng(s), Vector3.ZERO, south_side)
		if spot["tunnel"] == _tunnel_index("tunel_norte"):
			north_draws += 1
		if (spot["pos"] as Vector3).z <= 0.0:
			wrong_side += 1
	check(north_draws == 0, "só nasce onde não se vê: nenhum sorteio no túnel do norte (%d)" % north_draws)
	check(wrong_side == 0, "e todo ponto fica do lado escondido (%d fora)" % wrong_side)

## A subida leva ~0,8 s: com o soldado andando, o ponto tem que continuar fora da tela quando a câmera chegar lá.
## A tela de mentira é uma caixa em volta do soldado (8,6 m para o norte, 10,7 m para os lados, 10 m para o sul).
func _screen_box(center: Vector3) -> Callable:
	return func(p: Vector3) -> bool: return absf(p.x - center.x) > 10.7 or p.z < center.z - 8.6 or p.z > center.z + 10.0

func _test_moving_soldier() -> void:
	var north: Dictionary = ArenaLayout.TUNNELS[_tunnel_index("tunel_norte")]
	var soldier := ArenaLayout.tunnel_mouth(north) + ArenaLayout.tunnel_dir(north) * 11.0
	for speed in [4.8, 7.8]: # andando e correndo, para a boca
		var velocity := ArenaLayout.tunnel_dir(north) * -float(speed)
		var later := _screen_box(soldier + velocity * SpawnPicker.RISE_LOOKAHEAD)
		var now := _screen_box(soldier)
		var shown := 0
		var from_north := 0
		for s in 400:
			var spot := SpawnPicker.pick(_rng(s), soldier, now, velocity)
			var p: Vector3 = spot["pos"]
			if spot["tunnel"] >= 0:
				shown += 0 if later.call(p) else 1
				from_north += 1 if spot["tunnel"] == _tunnel_index("tunel_norte") else 0
		check(shown == 0, "soldado a %.1f m/s para a boca: nenhum ponto aparece na tela antes da subida acabar (%d de 400)" % [speed, shown])
		check(from_north < 400, "e a boca para onde ele corre não fica como única fonte (%d de 400 vieram dela)" % from_north)
	# parado, nada muda: a mesma semente dá o mesmo ponto com e sem a velocidade zero
	var a := SpawnPicker.pick(_rng(5), soldier, _screen_box(soldier))
	var b := SpawnPicker.pick(_rng(5), soldier, _screen_box(soldier), Vector3.ZERO)
	check(a["pos"] == b["pos"] and a["tunnel"] == b["tunnel"], "parado, o ponto é o mesmo de antes")

## Nenhum anel serve (todos longe do quadrado onde se esconde): o ponto vem de qualquer lugar fora da tela.
func _test_no_tunnel_serves() -> void:
	var soldier := Vector3(25, 0, 25)
	var hidden := func(p: Vector3) -> bool: return absf(p.x) < FAR_PASS and absf(p.z) < FAR_PASS
	for s in 20:
		var spot := SpawnPicker.pick(_rng(s), soldier, hidden)
		var p: Vector3 = spot["pos"]
		check(spot["tunnel"] == -1, "semente %d: nenhum túnel serve, o ponto não é de túnel" % s)
		check(hidden.call(p) and Vector2(p.x - soldier.x, p.z - soldier.z).length() >= SpawnPicker.MIN_SOLDIER_DISTANCE and not ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN), "semente %d: escondido, a 13 m ou mais e fora dos obstáculos" % s)

## Nada fora da tela: volta sem travar, com a regra de antes.
func _test_nothing_off_screen() -> void:
	for s in 20:
		var spot := SpawnPicker.pick(_rng(s), Vector3.ZERO, _never())
		var p: Vector3 = spot["pos"]
		check(spot["tunnel"] == -1, "semente %d: sem lugar escondido, o ponto não é de túnel" % s)
		check(Vector2(p.x, p.z).length() >= SpawnPicker.MIN_SOLDIER_DISTANCE and not ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN), "semente %d: a 13 m ou mais e fora dos obstáculos" % s)

func _test_same_seed() -> void:
	var a := SpawnPicker.pick(_rng(99), Vector3(3, 0, 4), _always())
	var b := SpawnPicker.pick(_rng(99), Vector3(3, 0, 4), _always())
	check(a["pos"] == b["pos"] and a["tunnel"] == b["tunnel"], "a mesma semente dá o mesmo ponto")

func _test_weight() -> void:
	var t: Dictionary = ArenaLayout.TUNNELS[0]
	var mouth := ArenaLayout.tunnel_mouth(t)
	var at := func(meters: float) -> float: return SpawnPicker.tunnel_weight(mouth + ArenaLayout.tunnel_dir(t) * meters, t)
	check(is_equal_approx(at.call(4.0), at.call(8.0)), "a 4 m pesa igual a 8 m (a chance para de crescer)")
	check(is_equal_approx(at.call(16.0), at.call(8.0) / 4.0), "a 16 m pesa um quarto do de 8 m")
