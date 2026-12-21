extends "res://tools/tests/test_base.gd"
## Testa os modelos dos mapas: todo arquivo citado existe, os da pasta arena estão creditados,
## os postes ficam na linha do muro e a decoração não cria colisão.

const ARENA_MODELS_DIR := "res://assets/models/arena"

func _initialize() -> void:
	await process_frame
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")

	for id in ArenaLayout.MAP_IDS:
		ArenaLayout.use(String(id))
		var tabelas := {"pecas": ArenaLayout.pieces(), "postes": ArenaLayout.posts(), "cenario": ArenaLayout.scenery()}
		for nome in tabelas:
			for row in tabelas[nome]:
				var m: String = row["modelo"]
				check(m != "" and ArenaProps.exists(m), "%s/%s: modelo existe (%s)" % [id, nome, m])
		# postes na linha do muro
		for row in ArenaLayout.posts():
			var p: Vector3 = row["pos"]
			check(maxf(absf(p.x), absf(p.z)) >= 28.0, "%s: poste na linha do muro (%s)" % [id, str(p)])
		var piscam: Array = ArenaLayout.posts().filter(func(r: Dictionary) -> bool: return r.get("pisca", false))
		check(piscam.size() <= 1, "%s: no máximo um poste piscando (%d)" % [id, piscam.size()])
		# toda peça com colisão tem forma e tamanho
		for o in ArenaLayout.obstacles():
			var t: Vector3 = o.get("tamanho", Vector3.ZERO)
			check(t.x > 0.0, "%s: %s tem pegada de colisão" % [id, o["id"]])

	var dir := DirAccess.open(ARENA_MODELS_DIR)
	check(dir != null, "pasta assets/models/arena existe")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".gltf") or f.ends_with(".glb"):
				check(credits.contains(f), "%s aparece em CREDITS.txt" % f)
	for f in ["base_militar.glb", "estacionamento.glb", "m4a1.glb", "uzi.glb", "sniper.glb", "shotgun_r870.obj"]:
		check(credits.contains(f), "%s aparece em CREDITS.txt" % f)

	# a decoração não cria colisão (só as peças com "colisao" criam, e essas ficam fora do Decor)
	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var decor: Node = main.arena.decor
	check(decor != null, "existe o nó Decor com a decoração")
	if decor:
		check(decor.find_children("*", "CollisionObject3D", true, false).is_empty(), "decoração sem colisão")
		var soltas: int = ArenaLayout.pieces().size() - ArenaLayout.obstacles().size() + ArenaLayout.posts().size()
		check(decor.get_child_count() == soltas, "a decoração foi montada (%d de %d)" % [decor.get_child_count(), soltas])
	main.queue_free()
	await process_frame
	finish()
