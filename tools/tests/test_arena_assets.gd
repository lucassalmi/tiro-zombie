extends "res://tools/tests/test_base.gd"
## Testa as tabelas de modelos da arena: arquivos existem e estão creditados, posições coerentes, sem colisão.

const ARENA_MODELS_DIR := "res://assets/models/arena"
const CREDITS_LATER: Array[String] = ["caminhao_militar.glb", "TrafficCone_1.gltf", "Wheels_Stack.gltf"]

func _tables() -> Dictionary:
	return {
		"OBSTACLES": ArenaLayout.OBSTACLES,
		"POSTS": ArenaLayout.POSTS,
		"OUTSIDE": ArenaLayout.OUTSIDE,
		"INSIDE_DECOR": ArenaLayout.INSIDE_DECOR,
	}

func _model_height(path: String, scale: float) -> float:
	var ps: PackedScene = load(path)
	var inst: Node = ps.instantiate()
	var acc: Array = []
	_collect(inst, Transform3D.IDENTITY, acc)
	inst.free()
	var top := 0.0
	for a in acc:
		top = maxf(top, (a as AABB).end.y)
	return top * scale

func _collect(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		acc.append(t * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		_collect(c, t, acc)

func _initialize() -> void:
	await process_frame
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	var tables := _tables()
	for tname in tables:
		var rows: Array = tables[tname]
		check(rows.size() > 0, "%s tem linhas" % tname)
		for row in rows.reduce(func(all: Array, r: Dictionary) -> Array: return all + r.get("looks", [r]), []):
			if row.has("piece"):
				check(PostoKit.PIECES.has(row["piece"]), "%s: peça existe (%s)" % [tname, row["piece"]])
				continue
			var m: String = row.get("model", "")
			check(m != "" and ResourceLoader.exists(m), "%s: modelo existe (%s)" % [tname, m])

	var dir := DirAccess.open(ARENA_MODELS_DIR)
	check(dir != null, "pasta assets/models/arena existe")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".gltf") or f.ends_with(".glb"):
				# o dono pediu para os créditos ficarem para o fim: estes entram no CREDITS.txt quando ele abrir o assunto
				check(credits.contains(f) or f in CREDITS_LATER, "%s aparece em CREDITS.txt" % f)

	for row in ArenaLayout.OUTSIDE:
		var p: Vector3 = row["pos"]
		check(maxf(absf(p.x), absf(p.z)) > 28.8, "OUTSIDE fora da arena: %s" % str(p))
	for row in ArenaLayout.POSTS:
		var p: Vector3 = row["pos"]
		check(maxf(absf(p.x), absf(p.z)) >= 28.0, "POSTS na linha do muro ou fora: %s" % str(p))
	var flickers := ArenaLayout.POSTS.filter(func(r: Dictionary) -> bool: return r["flicker"])
	check(flickers.size() == 1, "exatamente 1 poste piscando (%d)" % flickers.size())
	for row in ArenaLayout.INSIDE_DECOR:
		var h := _model_height(row["model"], row["scale"])
		check(h <= 0.3 + 0.001, "prop solto baixo (%s: %.2f m)" % [str(row["model"]).get_file(), h])
	# nenhuma dessas tabelas cria colisão
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var decor_root: Node = main.arena.get_node_or_null("Decor")
	check(decor_root != null, "existe o nó Decor com a decoração")
	if decor_root:
		check(decor_root.find_children("*", "CollisionObject3D", true, false).is_empty(), "decoração sem colisão")
		check(decor_root.get_child_count() >= ArenaLayout.OUTSIDE.size() + ArenaLayout.INSIDE_DECOR.size(), "a decoração foi montada")
	main.queue_free()
	await process_frame
	finish()
