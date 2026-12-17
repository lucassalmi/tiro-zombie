extends "res://tools/tests/test_base.gd"
## Testa a tabela de obstáculos: folgas, colisão por altura (tiro) e nascimento fora deles.

const MODEL_OVER := 0.3 # o que se vê pode passar até isso da colisão
const COLLISION_OVER := 0.5 # e a colisão pode passar até isso do que se vê
const TALL_MODEL_MIN := 1.8
const LOW_MODEL_MAX := 1.25 # o tiro sai a 1,35 m
const CAMO_MATERIAL := "CamoPreto" # o camuflado preto da caminhonete (mesmo desenho da farda, em preto)
const CAMO_MAX_LUM := 0.2
const CAMO_MIN_SPREAD := 0.04 # entre os tons claros e escuros, para o desenho aparecer
const CAMO_MAX_TINT := 0.05 # preto de verdade, sem puxar para o azul ou o vermelho

## A lataria da caminhonete usa um camuflado preto: escuro, sem cor, com mais de um tom.
func _check_black_camo(body: Node3D) -> void:
	var image: Image = null
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mi as MeshInstance3D
		for i in mesh_instance.mesh.get_surface_count():
			var mat := mesh_instance.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.resource_name == CAMO_MATERIAL and mat.albedo_texture != null:
				image = mat.albedo_texture.get_image()
	check(image != null, "caminhonete: a lataria usa o camuflado (material %s)" % CAMO_MATERIAL)
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	var lums: Array[float] = []
	var tint := 0.0
	for y in range(0, image.get_height(), 8):
		for x in range(0, image.get_width(), 8):
			var c := image.get_pixel(x, y)
			lums.append(c.get_luminance())
			tint += c.b - c.r
	lums.sort()
	var mean: float = lums.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / lums.size()
	var spread := lums[int(lums.size() * 0.9)] - lums[int(lums.size() * 0.1)]
	check(mean <= CAMO_MAX_LUM, "camuflado preto: escuro (brilho médio %.2f)" % mean)
	check(spread >= CAMO_MIN_SPREAD, "camuflado preto: dá para ver o desenho (diferença %.2f)" % spread)
	check(absf(tint / lums.size()) <= CAMO_MAX_TINT, "camuflado preto: sem cor (%.3f)" % (tint / lums.size()))

## A colisão é do tamanho do que se vê (nas coordenadas do próprio obstáculo, sem o giro).
func _check_collision_matches_model(body: Node3D, o: Dictionary) -> void:
	var box := SoldierRig._local_aabb(body)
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

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await physics_frame
	await physics_frame
	var obs: Array = ArenaLayout.OBSTACLES
	check(obs.size() == 6, "6 obstáculos na tabela (tem %d)" % obs.size())
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "tall").size() == 4, "4 obstáculos altos")
	check(obs.filter(func(o: Dictionary) -> bool: return o["height"] == "low").size() == 2, "2 obstáculos baixos")
	var ids: Array = obs.map(func(o: Dictionary) -> String: return o["id"])
	check(ids == ["carro", "barris", "container", "sacos", "barreira", "caixotes"], "os obstáculos do posto (%s)" % str(ids))
	check(obs[0]["pos"] == Vector3(5, 0, -18) and obs[2]["pos"] == Vector3(-5, 0, 18), "caminhonete e container nos lugares de sempre")
	_check_black_camo(main.arena.get_node("carro"))

	for o in obs:
		_check_collision_matches_model(main.arena.get_node(String(o["id"])), o)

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

	check(ArenaLayout.is_blocked((obs[0]["pos"] as Vector3), 0.0), "o centro do primeiro obstáculo está bloqueado")
	check(not ArenaLayout.is_blocked(Vector3.ZERO, 0.0), "o centro do mapa não está bloqueado")

	# nascimento
	var bad := 0
	var near := 0
	for i in 500:
		var p: Vector3 = main._pick_spawn_point()
		if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			bad += 1
		if p.distance_to(main.player.global_position) <= 13.0:
			near += 1
	check(bad == 0, "nenhum nascimento dentro de obstáculo (%d)" % bad)
	check(near == 0, "todos os nascimentos a mais de 13 m do soldado (%d perto)" % near)

	main.queue_free()
	await process_frame
	finish()
