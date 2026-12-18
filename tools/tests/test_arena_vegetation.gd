extends "res://tools/tests/test_base.gd"
## Testa mato (baixo, sem colisão, posições fixas) e árvores extras (só fora da arena).

const TUNNEL_PLANT_CHECK := 0.25 # folga da conta: o mato fica fora da boca com esta margem

func _initialize() -> void:
	await process_frame
	var a := ArenaVegetation.grass_positions()
	var b := ArenaVegetation.grass_positions()
	check(a.size() == ArenaLayout.GRASS_INSTANCES, "quantidade de mato = GRASS_INSTANCES (%d)" % a.size())
	check(a == b, "duas montagens dão as mesmas posições (semente fixa)")
	var half := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS
	check(a.size() >= 3000, "mato denso (pelo menos 3000 tufos, tem %d)" % a.size())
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
	check(bad_obstacle == 0, "nenhum mato dentro de obstáculo (%d)" % bad_obstacle)
	check(bad_center == 0, "nenhum mato a menos de %.1f m do centro (%d)" % [ArenaVegetation.CENTER_CLEARANCE, bad_center])
	check(bad_range == 0, "todo mato dentro da arena (%d)" % bad_range)

	var t := ArenaVegetation.tree_positions()
	check(t.size() == ArenaLayout.TREES_OUTSIDE, "quantidade de árvores = TREES_OUTSIDE (%d)" % t.size())
	check(t == ArenaVegetation.tree_positions(), "árvores com as mesmas posições sempre")
	var inside := 0
	for p in t:
		if maxf(absf(p.x), absf(p.z)) <= 28.8:
			inside += 1
	check(inside == 0, "toda árvore fica fora da arena (%d dentro)" % inside)

	# V.2: tufos nas manchas, mato nos obstáculos e na barricada
	var in_cover := 0
	for p in a:
		if ArenaLayout.grass_cover(p):
			in_cover += 1
	var share := float(in_cover) / float(a.size())
	check(share >= 0.65, "pelo menos 65%% dos tufos dentro das manchas (%.2f)" % share)
	for o in ArenaLayout.OBSTACLES:
		var og: Dictionary = o["overgrowth"]
		var ring := ArenaVegetation.ring_positions(o)
		var near := 0
		var in_foot := 0
		for p in ring:
			if ArenaLayout.in_footprint(o, p, 0.6):
				near += 1
			if ArenaLayout.in_footprint(o, p, 0.1):
				in_foot += 1
		check(ring.size() >= int(og["ring"]) and near == ring.size(), "%s: %d plantas em volta, todas a até 0,6 m da pegada" % [o["id"], ring.size()])
		check(in_foot == 0, "%s: nenhuma planta na pegada + 0,1 m (%d)" % [o["id"], in_foot])
		var top := ArenaVegetation.top_positions(o)
		if o["id"] == "carro": # o capô e a caçamba são mais baixos que o teto: o mato ficava no ar
			check(top.is_empty(), "carro: sem mato flutuando no capô e na caçamba (%d)" % top.size())
		if int(og["top"]) > 0: # só o container velho tem mato no teto
			var high := 0
			for p in top:
				if p.y > 1.2:
					high += 1
			check(top.size() >= int(og["top"]) and high == top.size(), "%s: %d plantas no teto, todas acima de 1,2 m" % [o["id"], top.size()])
		else:
			check(top.is_empty(), "%s: sem plantas no teto" % o["id"])
	var wall := ArenaVegetation.wall_positions()
	check(wall.size() >= 100, "plantas encostadas na barricada (%d)" % wall.size())
	var wall_bad := 0
	for p in wall:
		if maxf(absf(p.x), absf(p.z)) >= ArenaLayout.HALF_SIZE or maxf(absf(p.x), absf(p.z)) < ArenaLayout.HALF_SIZE - 1.2:
			wall_bad += 1
	check(wall_bad == 0, "plantas da barricada coladas por dentro do muro (%d fora da faixa)" % wall_bad)
	var in_tunnel := 0
	for p in a + wall:
		if ArenaLayout.in_any_tunnel(p, TUNNEL_PLANT_CHECK):
			in_tunnel += 1
	check(in_tunnel == 0, "nenhum mato nem planta de muro dentro de uma boca de túnel (%d)" % in_tunnel)

	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var veg: Node = main.arena.get_node_or_null("Vegetation")
	check(veg != null, "existe o nó Vegetation")
	if veg:
		check(veg.find_children("*", "CollisionObject3D", true, false).is_empty(), "vegetação sem colisão")
		var tops := veg.find_children("*", "MultiMeshInstance3D", true, false)
		check(tops.size() >= 1, "mato é MultiMesh")
		var top_nodes := 0
		for mm in tops:
			if (mm as Node).has_meta("teto"):
				top_nodes += 1
				var roof_h: float = (mm as MultiMeshInstance3D).multimesh.get_aabb().end.y
				var roof_y: float = (mm as Node).get_meta("teto")
				check(roof_h <= roof_y + 0.5 + 0.001, "mato do teto no máximo 0,5 m acima do teto (%.2f, teto %.2f)" % [roof_h, roof_y])
				continue
			var h: float = (mm as MultiMeshInstance3D).multimesh.get_aabb().end.y
			check(h <= ArenaLayout.GRASS_MAX_HEIGHT + 0.001, "mato com no máximo %.1f m (%.2f)" % [ArenaLayout.GRASS_MAX_HEIGHT, h])
			check(h <= ArenaLayout.GRASS_TUFT_MAX_HEIGHT + 0.001, "tufo realista, no máximo %.2f m (%.2f)" % [ArenaLayout.GRASS_TUFT_MAX_HEIGHT, h])
		check(top_nodes >= 1, "existe mato em cima do container")
	main.queue_free()
	await process_frame
	finish()
