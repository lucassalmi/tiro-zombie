extends "res://tools/tests/test_base.gd"
## Testa mato (baixo, sem colisão, posições fixas) e árvores extras (só fora da arena).

func _initialize() -> void:
	await process_frame
	var a := ArenaVegetation.grass_positions()
	var b := ArenaVegetation.grass_positions()
	check(a.size() == ArenaLayout.GRASS_INSTANCES, "quantidade de mato = GRASS_INSTANCES (%d)" % a.size())
	check(a == b, "duas montagens dão as mesmas posições (semente fixa)")
	var half := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS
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
		for mm in tops:
			var h: float = (mm as MultiMeshInstance3D).multimesh.get_aabb().end.y
			check(h <= ArenaLayout.GRASS_MAX_HEIGHT + 0.001, "mato com no máximo %.1f m (%.2f)" % [ArenaLayout.GRASS_MAX_HEIGHT, h])
	main.queue_free()
	await process_frame
	finish()
