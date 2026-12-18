extends "res://tools/tests/test_base.gd"
## Testa o mato: baixo, sem colisão, posições fixas, dentro do pátio e fora das peças.

func _initialize() -> void:
	await process_frame
	ArenaLayout.use("base")
	check(ArenaLayout.has_vegetation(), "a base militar tem mato")
	var a := ArenaVegetation.grass_positions()
	var b := ArenaVegetation.grass_positions()
	check(a.size() == ArenaLayout.GRASS_INSTANCES, "quantidade de mato = GRASS_INSTANCES (%d)" % a.size())
	check(a == b, "duas montagens dão as mesmas posições (semente fixa)")
	var half := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS

	# mato em manchas: o chão é dividido em quadrados de 4 m; os mais cheios têm bem mais que a média
	var cells := {}
	for p in a:
		var k := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
		cells[k] = int(cells.get(k, 0)) + 1
	var densest := 0
	for k in cells:
		densest = maxi(densest, cells[k])
	var mean := float(a.size()) / float(cells.size())
	check(densest > mean * 2.0, "mato em manchas (quadrado mais cheio %d, média %.1f)" % [densest, mean])

	var bad_obstacle := 0
	var bad_center := 0
	var bad_range := 0
	for p in a:
		if ArenaLayout.is_blocked(p, 0.3):
			bad_obstacle += 1
		if Vector2(p.x, p.z).length() < ArenaVegetation.CENTER_CLEARANCE:
			bad_center += 1
		if maxf(absf(p.x), absf(p.z)) > half:
			bad_range += 1
	check(bad_obstacle == 0, "nenhum mato dentro de peça (%d)" % bad_obstacle)
	check(bad_center == 0, "nenhum mato a menos de %.1f m do centro (%d)" % [ArenaVegetation.CENTER_CLEARANCE, bad_center])
	check(bad_range == 0, "todo mato dentro da arena (%d)" % bad_range)

	var in_cover := 0
	for p in a:
		if ArenaLayout.grass_cover(p):
			in_cover += 1
	var share := float(in_cover) / float(a.size())
	check(share >= 0.45, "boa parte dos tufos fica dentro das manchas (%.2f)" % share)

	# plantas em volta da base de cada peça com colisão
	for o in ArenaLayout.obstacles():
		var ring := ArenaVegetation.ring_positions(o)
		var near := 0
		var in_foot := 0
		for p in ring:
			if ArenaLayout.in_footprint(o, p, ArenaVegetation.RING_FAR):
				near += 1
			if ArenaLayout.in_footprint(o, p, ArenaVegetation.RING_NEAR):
				in_foot += 1
		check(ring.size() == ArenaVegetation.ring_count(o) and near == ring.size(),
			"%s: %d plantas em volta, todas junto da pegada" % [o["id"], ring.size()])
		check(in_foot == 0, "%s: nenhuma planta dentro da pegada (%d)" % [o["id"], in_foot])

	var wall := ArenaVegetation.wall_positions()
	check(wall.size() >= 100, "plantas encostadas no muro (%d)" % wall.size())
	var wall_bad := 0
	for p in wall:
		if maxf(absf(p.x), absf(p.z)) >= ArenaLayout.HALF_SIZE or maxf(absf(p.x), absf(p.z)) < ArenaLayout.HALF_SIZE - 1.2:
			wall_bad += 1
	check(wall_bad == 0, "plantas do muro coladas por dentro (%d fora da faixa)" % wall_bad)

	# o mapa do mercado é asfalto puro: não monta mato nenhum
	ArenaLayout.use("mercado")
	check(not ArenaLayout.has_vegetation(), "o estacionamento não tem mato")
	check(ArenaLayout.grass_patches().is_empty(), "o estacionamento não tem manchas de grama")

	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var veg: Node = main.arena.vegetation
	check(veg != null, "existe o nó Vegetation")
	if veg:
		check(veg.find_children("*", "CollisionObject3D", true, false).is_empty(), "vegetação sem colisão")
		var tufos := veg.find_children("*", "MultiMeshInstance3D", true, false)
		check(tufos.size() >= 1, "mato é MultiMesh")
		for mm in tufos:
			var h: float = (mm as MultiMeshInstance3D).multimesh.get_aabb().end.y
			check(h <= ArenaLayout.GRASS_MAX_HEIGHT + 0.001, "mato com no máximo %.1f m (%.2f)" % [ArenaLayout.GRASS_MAX_HEIGHT, h])
			check(h <= ArenaLayout.GRASS_TUFT_MAX_HEIGHT + 0.001, "tufo realista, no máximo %.2f m (%.2f)" % [ArenaLayout.GRASS_TUFT_MAX_HEIGHT, h])
	main.queue_free()
	await process_frame
	finish()
