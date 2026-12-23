extends "res://tools/tests/test_base.gd"
## Testa a tabela de obstáculos: folgas, colisão por altura (tiro) e nascimento fora deles.

const MODEL_OVER := 0.3 # o que se vê pode passar até isso da colisão
const COLLISION_OVER := 0.5 # e a colisão pode passar até isso do que se vê
const TALL_MODEL_MIN := 1.8
const LOW_MODEL_MAX := 1.25 # o tiro sai a 1,35 m
const CAMO_MATERIAL := "CamoAzul" # camuflado azul-noturno, discreto
const CAMO_MAX_LUM := 0.2
const CAMO_MIN_SPREAD := 0.03 # entre os tons claros e escuros, para o desenho aparecer
const CAMO_MAX_SPREAD := 0.1 # e sem exagero
const CAMO_MIN_BLUE := 0.07 # quanto o azul passa do vermelho
const BULLET_HEIGHT := 1.35 # altura do tiro
const SAMPLE_STEP := 0.1
const MAX_EDGE_SHARE := 0.03
const SAMPLE_REACH := 2 # passos de folga (0,2 m) entre onde se vê e onde o tiro bate

## A lataria da caminhonete usa um camuflado azul-noturno: escuro, azulado e discreto.
func _check_navy_camo(body: Node3D) -> void:
	var mat := _material(body, CAMO_MATERIAL)
	check(mat != null and mat.albedo_texture != null, "caminhonete: a lataria usa o camuflado (material %s)" % CAMO_MATERIAL)
	if mat == null or mat.albedo_texture == null:
		return
	var image := mat.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var lums: Array = []
	var blue := 0.0
	for y in range(0, image.get_height(), 4):
		for x in range(0, image.get_width(), 4):
			var c := image.get_pixel(x, y)
			lums.append(c.get_luminance())
			blue += c.b - c.r
	lums.sort()
	var mean: float = lums.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / lums.size()
	var spread: float = lums[int(lums.size() * 0.9)] - lums[int(lums.size() * 0.1)]
	check(mean <= CAMO_MAX_LUM, "camuflado: escuro (brilho médio %.2f)" % mean)
	check(spread >= CAMO_MIN_SPREAD and spread <= CAMO_MAX_SPREAD, "camuflado: aparece sem exagero (diferença %.2f)" % spread)
	check(blue / lums.size() >= CAMO_MIN_BLUE, "camuflado: azul-noturno (%.3f)" % (blue / lums.size()))

## Faróis e lanternas apagados: sem brilho próprio; o farol é vidro escuro e a lanterna, vermelha.
func _check_lights_off(body: Node3D) -> void:
	var front := _material(body, "FarolApagado")
	var rear := _material(body, "LanternaTraseira")
	check(front != null and not front.emission_enabled and front.albedo_color.get_luminance() < 0.5, "caminhonete: faróis apagados")
	check(rear != null and not rear.emission_enabled and rear.albedo_color.r > 2.0 * maxf(rear.albedo_color.g, rear.albedo_color.b), "caminhonete: lanternas vermelhas e apagadas")

## A .50 fica na caçamba, acima da lataria, com o cano para trás (a traseira do modelo é o -z).
func _check_rear_gun(body: Node3D) -> void:
	var guns := body.find_children("Metralhadora50*", "MeshInstance3D", true, false)
	check(guns.size() == 1, "caminhonete: uma metralhadora .50")
	if guns.size() != 1:
		return
	var gun := guns[0] as MeshInstance3D
	var box: AABB = (body.global_transform.affine_inverse() * gun.global_transform) * gun.get_aabb()
	check(box.position.z < -2.4 and box.end.z < 0.0, ".50: na caçamba, com o cano passando para trás (z %.2f a %.2f)" % [box.position.z, box.end.z])
	check(box.end.y > 1.6, ".50: aparece por cima da lataria (%.2f m)" % box.end.y)

func _material(body: Node3D, wanted: String) -> BaseMaterial3D:
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.resource_name == wanted:
				return mat
	return null

## Nas peças novas, a colisão acompanha o que se vê, ponto a ponto, na planta: nem parede invisível (no vão do L), nem
## buraco que se veja e se atravesse.
func _check_footprint_matches_seen(main: Node, o: Dictionary) -> void:
	var body: Node3D = main.arena.get_node(String(o["id"]))
	var seen := {}
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var faces: PackedVector3Array = (body.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := Vector2(faces[i].x, faces[i].z) / SAMPLE_STEP
			var b := Vector2(faces[i + 1].x, faces[i + 1].z) / SAMPLE_STEP
			var c := Vector2(faces[i + 2].x, faces[i + 2].z) / SAMPLE_STEP
			for x in range(floori(minf(a.x, minf(b.x, c.x))), ceili(maxf(a.x, maxf(b.x, c.x))) + 1):
				for z in range(floori(minf(a.y, minf(b.y, c.y))), ceili(maxf(a.y, maxf(b.y, c.y))) + 1):
					if Geometry2D.point_is_inside_triangle(Vector2(x, z), a, b, c):
						seen[Vector2i(x, z)] = true
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var solid := {}
	var reach_x := ceili((o["size"].x / 2.0 + 0.3) / SAMPLE_STEP)
	var reach_z := ceili((o["size"].z / 2.0 + 0.3) / SAMPLE_STEP)
	for i in range(-reach_x, reach_x + 1):
		for k in range(-reach_z, reach_z + 1):
			var query := PhysicsPointQueryParameters3D.new()
			query.position = body.global_transform * Vector3(i * SAMPLE_STEP, 0.5, k * SAMPLE_STEP)
			query.collision_mask = 1
			if not space.intersect_point(query).is_empty():
				solid[Vector2i(i, k)] = true
	var invisible := _lonely(solid, seen)
	var through := _lonely(seen, solid)
	# as beiradas arredondadas (pneus, cones, retrovisores) deixam passar uns poucos pontos
	check(not seen.is_empty() and invisible <= solid.size() * MAX_EDGE_SHARE, "%s: sem parede invisível na planta (%d de %d)" % [o["id"], invisible, solid.size()])
	check(through <= seen.size() * MAX_EDGE_SHARE, "%s: nada à vista que se atravesse (%d de %d)" % [o["id"], through, seen.size()])

## O que é de cada peça nova: a forma, os materiais, os vãos fechados e os enfeites fora de baixo.
func _check_new_pieces(main: Node) -> void:
	var by_id := {}
	for o in ArenaLayout.OBSTACLES:
		by_id[o["id"]] = o
	for id in ["caminhao", "trincheira", "bloqueio", "pneus"]:
		if not by_id.has(id):
			check(false, "existe a peça " + id)
			return
	check(ArenaLayout.boxes(by_id["trincheira"]).size() == 2, "trincheira: duas caixas, não uma caixa cheia")
	check(ArenaLayout.boxes(by_id["bloqueio"]).size() == 3, "bloqueio: os dois blocos e o vão dos cones")
	var shapes := func(id: String) -> int: return main.arena.get_node(id).find_children("*", "CollisionShape3D", false, false).size()
	check(shapes.call("trincheira") == 2 and shapes.call("bloqueio") == 3, "a colisão tem as mesmas caixas")
	var caminhao: Node3D = main.arena.get_node("caminhao")
	check(by_id["caminhao"]["height"] == "tall" and caminhao.get_meta("mark", "") == "metal", "caminhão: alto, com marca de metal")
	var bloqueio: Node3D = main.arena.get_node("bloqueio")
	check(bloqueio.get_meta("mark", "") == "concrete" and bloqueio.get_meta("surface", "") == "stone", "bloqueio: marca de concreto e poeira")
	# o L por dentro é livre; a quina e os vãos do bloqueio são fechados
	var tr: Dictionary = by_id["trincheira"]
	var at := func(o: Dictionary, x: float, z: float) -> Vector3: return (o["pos"] as Vector3) + Vector3(x, 0, z).rotated(Vector3.UP, deg_to_rad(o["rot_y"]))
	check(not ArenaLayout.is_blocked(at.call(tr, 0.0, 0.0), 0.3), "trincheira: o lado de dentro do L é chão livre")
	check(ArenaLayout.is_blocked(at.call(tr, 1.9, 1.9), 0.0), "trincheira: a quina é fechada")
	var open := 0
	for i in range(-52, 53):
		var x := i * 0.05
		var found := false
		for k in range(-6, 7):
			found = found or ArenaLayout.is_blocked(at.call(by_id["bloqueio"], x, k * 0.05), 0.0)
		open += 0 if found else 1
	check(open == 0, "bloqueio: nenhuma fresta de ponta a ponta (%d)" % open)
	# poucas chamadas de desenho: as pilhas e os cones são uma malha só
	check(main.arena.get_node("pneus").find_children("*", "MeshInstance3D", true, false).size() == 1, "pneus: as 7 pilhas num desenho só")
	check(main.arena.get_node("bloqueio").find_children("Cones*", "MeshInstance3D", true, false).size() == 1, "bloqueio: os 3 cones num desenho só")
	var rain_mat: ShaderMaterial = (main.arena.find_child("Splashes", true, false) as MultiMeshInstance3D).multimesh.mesh.material
	var count := ArenaLayout.TUNNELS.size()
	for o in ArenaLayout.OBSTACLES:
		count += ArenaLayout.boxes(o).size()
	check(rain_mat.get_shader_parameter("block_count") == count and count <= Rain.MAX_BLOCKS, "chuva: conhece as %d caixas (cabem %d)" % [count, Rain.MAX_BLOCKS])
	check(rain_mat.shader.code.contains("blocks[%d]" % Rain.MAX_BLOCKS), "o desenho do respingo tem o mesmo tamanho")
	var under := 0
	for d in ArenaLayout.INSIDE_DECOR:
		for o in ArenaLayout.OBSTACLES.slice(6):
			under += int(ArenaLayout.in_footprint(o, d["pos"], 0.3))
	check(under == 0, "nenhum enfeite do chão embaixo das peças novas (%d)" % under)

## A colisão é do tamanho do que se vê (nas coordenadas do próprio obstáculo, sem o giro).
func _check_collision_matches_model(body: Node3D, o: Dictionary) -> void:
	var box := SoldierRig.local_aabb(body)
	var half := Vector2(o["size"].x, o["size"].z) / 2.0
	var low := Vector2(box.position.x, box.position.z)
	var high := Vector2(box.end.x, box.end.z)
	var fits_model := low.x >= -half.x - MODEL_OVER and low.y >= -half.y - MODEL_OVER and high.x <= half.x + MODEL_OVER and high.y <= half.y + MODEL_OVER
	check(fits_model, "%s: o modelo (%s a %s) cabe na colisão %s" % [o["id"], low, high, half * 2.0])
	var fits_collision := -half.x >= low.x - COLLISION_OVER and -half.y >= low.y - COLLISION_OVER and half.x <= high.x + COLLISION_OVER and half.y <= high.y + COLLISION_OVER
	check(fits_collision, "%s: a colisão %s não sobra além do modelo (%s a %s)" % [o["id"], half * 2.0, low, high])
	if o["height"] == "tall":
		check(box.end.y >= TALL_MODEL_MIN, "%s (alto): se vê alto (%.2f m)" % [o["id"], box.end.y])
	else:
		check(box.end.y <= LOW_MODEL_MAX, "%s (baixo): se vê baixo (%.2f m)" % [o["id"], box.end.y])

## Os triângulos do modelo que passam da altura do tiro, nas coordenadas do obstáculo.
func _high_faces(body: Node3D) -> PackedVector3Array:
	var high := PackedVector3Array()
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var faces: PackedVector3Array = (body.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			if maxf(faces[i].y, maxf(faces[i + 1].y, faces[i + 2].y)) > BULLET_HEIGHT:
				high.append_array(faces.slice(i, i + 3))
	return high

func _seen_above(faces: PackedVector3Array, point: Vector3) -> bool:
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(Vector3(point.x, 4.0, point.z), point, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

## Marca por onde passa o corte de cada triângulo na altura do tiro (chapa fina não tem tampa para ver de cima).
func _mark_slice(faces: PackedVector3Array, seen: Dictionary) -> void:
	for i in range(0, faces.size(), 3):
		var cut: Array[Vector3] = []
		for e in 3:
			var a := faces[i + e]
			var b := faces[i + (e + 1) % 3]
			if (a.y - BULLET_HEIGHT) * (b.y - BULLET_HEIGHT) < 0.0:
				cut.append(a.lerp(b, (BULLET_HEIGHT - a.y) / (b.y - a.y)))
		if cut.size() < 2:
			continue
		var steps := maxi(1, ceili(cut[0].distance_to(cut[1]) / (SAMPLE_STEP / 2.0)))
		for n in steps + 1:
			var at := cut[0].lerp(cut[1], float(n) / steps)
			seen[Vector2i(roundi(at.x / SAMPLE_STEP), roundi(at.z / SAMPLE_STEP))] = true

## Quantos pontos de "a" não têm nenhum ponto de "b" por perto.
func _lonely(a: Dictionary, b: Dictionary) -> int:
	var count := 0
	for cell: Vector2i in a:
		var found := false
		for dx in range(-SAMPLE_REACH, SAMPLE_REACH + 1):
			for dz in range(-SAMPLE_REACH, SAMPLE_REACH + 1):
				if dx * dx + dz * dz <= SAMPLE_REACH * SAMPLE_REACH and b.has(cell + Vector2i(dx, dz)):
					found = true
		if not found:
			count += 1
	return count

## Na altura do tiro, a colisão de uma peça alta acompanha o que se vê: nem parede invisível, nem tiro atravessando.
func _check_bullet_height(main: Node, o: Dictionary) -> void:
	var body: Node3D = main.arena.get_node(String(o["id"]))
	var faces := _high_faces(body)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var reach_x := ceili((o["size"].x / 2.0 + 0.3) / SAMPLE_STEP)
	var reach_z := ceili((o["size"].z / 2.0 + 0.3) / SAMPLE_STEP)
	var seen := {}
	var solid := {}
	_mark_slice(faces, seen)
	for i in range(-reach_x, reach_x + 1):
		for k in range(-reach_z, reach_z + 1):
			var point := Vector3(i * SAMPLE_STEP, BULLET_HEIGHT, k * SAMPLE_STEP)
			if _seen_above(faces, point):
				seen[Vector2i(i, k)] = true
			var query := PhysicsPointQueryParameters3D.new()
			query.position = body.global_transform * point
			query.collision_mask = 1
			if not space.intersect_point(query).is_empty():
				solid[Vector2i(i, k)] = true
	var invisible := _lonely(solid, seen)
	var through := _lonely(seen, solid)
	check(not seen.is_empty() and invisible == 0, "%s: sem parede invisível na altura do tiro (%d de %d pontos sem nada à vista)" % [o["id"], invisible, solid.size()])
	check(through == 0, "%s: o tiro não atravessa o que se vê (%d de %d pontos)" % [o["id"], through, seen.size()])

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await physics_frame
	await physics_frame
	var obs: Array = ArenaLayout.OBSTACLES
	check(obs.size() == 10, "10 obstáculos na tabela (tem %d)" % obs.size())
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "tall").size() == 5, "5 obstáculos altos")
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "low").size() == 5, "5 obstáculos baixos")
	var ids: Array = obs.map(func(o: Dictionary) -> String: return o["id"])
	check(ids == ["carro", "barris", "container", "sacos", "barreira", "caixotes", "caminhao", "trincheira", "bloqueio", "pneus"], "os obstáculos do posto (%s)" % str(ids))
	check(obs[0]["pos"] == Vector3(5, 0, -18) and obs[2]["pos"] == Vector3(-5, 0, 18), "caminhonete e container nos lugares de sempre")
	var car: Node3D = main.arena.get_node("carro")
	_check_navy_camo(car)
	_check_lights_off(car)
	_check_rear_gun(car)

	for o in obs:
		_check_collision_matches_model(main.arena.get_node(String(o["id"])), o)
	for o in obs.slice(6):
		_check_footprint_matches_seen(main, o)
	_check_new_pieces(main)

	# folgas
	for i in obs.size():
		var o: Dictionary = obs[i]
		var p: Vector3 = o["pos"]
		var r := ArenaLayout.footprint_radius(o)
		var wall_gap := ArenaLayout.HALF_SIZE - maxf(absf(p.x), absf(p.z)) - r
		check(wall_gap >= ArenaLayout.WALL_CLEARANCE, "%s: folga do muro %.1f m" % [o["id"], wall_gap])
		for j in range(i + 1, obs.size()):
			var q: Dictionary = obs[j]
			var gap := (o["pos"] as Vector3).distance_to(q["pos"]) - r - ArenaLayout.footprint_radius(q)
			check(gap >= ArenaLayout.WALL_CLEARANCE, "%s e %s: folga %.1f m" % [o["id"], q["id"], gap])
		for l in ArenaLayout.CENTER_LIGHTS:
			var lg := p.distance_to(l) - r
			check(lg >= ArenaLayout.LIGHT_CLEARANCE, "%s longe da luz em %s (%.1f m)" % [o["id"], str(l), lg])

	# tiro na altura de 1,35 m (máscara 1): alto para, baixo deixa passar
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for o in obs:
		var c: Vector3 = o["pos"]
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(-3, 1.35, 0), c + Vector3(3, 1.35, 0), 1)
		var hit := space.intersect_ray(q)
		if o["height"] == "tall":
			check(not hit.is_empty(), "%s (alto): o tiro bate" % o["id"])
		else:
			check(hit.is_empty(), "%s (baixo): o tiro passa por cima" % o["id"])

	for o in obs:
		if o.has("piece") and o["height"] == "tall":
			_check_bullet_height(main, o)

	check(ArenaLayout.is_blocked((obs[0]["pos"] as Vector3), 0.0), "o centro do primeiro obstáculo está bloqueado")
	check(not ArenaLayout.is_blocked(Vector3.ZERO, 0.0), "o centro do mapa não está bloqueado")

	# nascimento
	var bad := 0
	var near := 0
	var spawn_rng := RandomNumberGenerator.new()
	spawn_rng.seed = 5
	for i in 500:
		var p: Vector3 = SpawnPicker.pick(spawn_rng, main.player.global_position, main._is_hidden)["pos"]
		if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			bad += 1
		if p.distance_to(main.player.global_position) <= 13.0:
			near += 1
	check(bad == 0, "nenhum nascimento dentro de obstáculo (%d)" % bad)
	check(near == 0, "todos os nascimentos a mais de 13 m do soldado (%d perto)" % near)

	main.queue_free()
	await process_frame
	finish()
