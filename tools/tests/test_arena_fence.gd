extends "res://tools/tests/test_base.gd"
## Testa a cerca de arame em cima dos muros: os vãos fecham a volta, o poste de luz é um poste da cerca,
## tudo fica na linha do muro e a barricada antiga (sacos, concreto) não existe mais.

const LINE := ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS / 2.0 # o meio do topo do muro
const EPS := 0.001
const LAMP_SLACK := 0.45 # a âncora de um poste de luz inclinado sai até isto da linha do muro

func _initialize() -> void:
	var spans := ArenaFence.spans()
	_test_loop(spans)
	_test_lamp_posts(spans)
	_test_corners(spans)
	_test_line_and_size(spans)
	_test_lean_outward(spans)
	await _test_in_the_game(spans)
	finish()

func _close(a: Vector3, b: Vector3, tolerance := EPS) -> bool:
	return a.distance_to(b) <= tolerance

## O fim de cada vão é o começo do seguinte (e o último fecha com o primeiro): sem buraco e sem vão solto.
func _test_loop(spans: Array[Dictionary]) -> void:
	check(spans.size() >= 80 and spans.size() <= 100, "uns 86 vãos em volta da arena (%d)" % spans.size())
	var gaps := 0
	for i in spans.size():
		if not _close(spans[i]["to"], spans[(i + 1) % spans.size()]["from"]):
			gaps += 1
	check(gaps == 0, "os vãos fecham a volta, sem buraco (%d buracos)" % gaps)
	var total := 0.0
	for s in spans:
		total += (s["to"] as Vector3).distance_to(s["from"])
	var perimeter := 4.0 * 2.0 * LINE
	check(absf(total - perimeter) < 3.0, "a cerca cobre o muro todo (%.1f de %.1f m)" % [total, perimeter])

## Cada poste de luz é um poste da cerca: um vão termina nele e outro começa nele, um de cada lado.
func _test_lamp_posts(spans: Array[Dictionary]) -> void:
	for row in ArenaLayout.POSTS:
		var at := ArenaFence.lamp_anchor(row)
		var starts := 0
		var ends := 0
		for s in spans:
			starts += 1 if _close(s["from"], at, 0.01) else 0
			ends += 1 if _close(s["to"], at, 0.01) else 0
		check(starts == 1 and ends == 1, "o poste de luz em %s tem cerca dos dois lados (%d começa, %d termina)" % [str(row["pos"]), starts, ends])
		# a âncora fica no centro do poste de luz na altura do meio da cerca: acompanha a inclinação dele
		var pole := Basis(Vector3.UP, deg_to_rad(row["rot_y"])) * Basis(Vector3.RIGHT, deg_to_rad(row["tilt_deg"])) * Vector3.UP * ArenaFence.ANCHOR_HEIGHT
		var centre: Vector3 = (row["pos"] as Vector3) + pole
		check(Vector2(at.x - centre.x, at.z - centre.z).length() < 0.01, "a âncora fica no centro do poste de luz (inclinado %s°)" % str(row["tilt_deg"]))

func _test_corners(spans: Array[Dictionary]) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := Vector3(sx * LINE, ArenaLayout.WALL_HEIGHT, sz * LINE)
			var starts := 0
			var ends := 0
			for s in spans:
				starts += 1 if _close(s["from"], corner, 0.01) else 0
				ends += 1 if _close(s["to"], corner, 0.01) else 0
			check(starts == 1 and ends == 1, "o canto (%d, %d) é um poste da cerca" % [sx, sz])

func _test_line_and_size(spans: Array[Dictionary]) -> void:
	var off_line := 0.0
	var off_height := 0.0
	var min_ratio := 9.0
	var max_ratio := 0.0
	var min_gap := 99.0
	for i in spans.size():
		var s: Dictionary = spans[i]
		for k in ["from", "to"]:
			var p: Vector3 = s[k]
			off_line = maxf(off_line, absf(maxf(absf(p.x), absf(p.z)) - LINE))
			off_height = maxf(off_height, absf(p.y - ArenaLayout.WALL_HEIGHT))
		var ratio := (s["to"] as Vector3).distance_to(s["from"]) / ArenaFence.NATURAL_LENGTH
		min_ratio = minf(min_ratio, ratio)
		max_ratio = maxf(max_ratio, ratio)
		for j in range(i + 1, spans.size()):
			min_gap = minf(min_gap, (s["from"] as Vector3).distance_to(spans[j]["from"]))
	check(off_line <= LAMP_SLACK, "todos os postes na linha do muro (o mais fora: %.2f m)" % off_line)
	check(off_height <= EPS, "todos em cima do muro (altura %.2f m)" % ArenaLayout.WALL_HEIGHT)
	check(min_ratio >= 0.9 and max_ratio <= 1.1, "cada vão fica entre 90%% e 110%% do tamanho do modelo (%.2f a %.2f)" % [min_ratio, max_ratio])
	check(min_gap >= 2.0, "nenhum poste a menos de 2 m de outro (%.2f m)" % min_gap)

## A inclinação do poste e a ponta do arame ficam para fora da arena.
func _test_lean_outward(spans: Array[Dictionary]) -> void:
	var wrong := 0
	for s in spans:
		var basis := ArenaFence.span_basis(s["from"], s["to"])
		var lean := -basis.x # o lado para onde o modelo se inclina
		var mid: Vector3 = ((s["from"] as Vector3) + (s["to"] as Vector3)) / 2.0
		var outward := Vector3(signf(mid.x), 0, 0) if absf(mid.x) > absf(mid.z) else Vector3(0, 0, signf(mid.z))
		if lean.dot(outward) < 0.99:
			wrong += 1
	check(wrong == 0, "a ponta do arame e a inclinação ficam para fora (%d vãos virados para dentro)" % wrong)
	check(ArenaFence.span_basis(Vector3.ZERO, Vector3(0, 0, 5)).is_conformal(), "o giro do vão não deforma a cerca")

func _test_in_the_game(spans: Array[Dictionary]) -> void:
	var consts := (ArenaLayout as GDScript).get_script_constant_map()
	check(not consts.has("BARRICADE"), "a tabela da barricada antiga (sacos e concreto no muro) saiu")
	await process_frame # o jogo só monta direito com a árvore já rodando
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_cerca.txt" # nunca o recorde de verdade
	get_root().add_child(main)
	await process_frame
	await process_frame
	var decor: Node = main.arena.get_node_or_null("Decor")
	var fence := decor.get_node_or_null(ArenaFence.NODE_NAME) as MultiMeshInstance3D if decor != null else null
	check(fence != null, "o Decor tem a cerca (um MultiMeshInstance3D)")
	if fence == null:
		main.queue_free()
		return
	check(fence.multimesh.instance_count == spans.size(), "um item por vão (%d de %d)" % [fence.multimesh.instance_count, spans.size()])
	check(fence.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a cerca não projeta sombra")
	check(fence.find_children("*", "CollisionObject3D", true, false).is_empty(), "a cerca não tem colisão")
	# sem janela (--headless) o MultiMesh não guarda as posições: a conta é conferida pela mesma função que o monta
	var model := PostoKit.fence_span()
	var mesh_box := (model["mesh"] as Mesh).get_aabb()
	check(absf(mesh_box.size.y * PostoKit.FENCE_SCALE - 2.2) < 0.2, "2,2 m de altura (%.2f)" % (mesh_box.size.y * PostoKit.FENCE_SCALE))
	check(absf(float(model["length"]) - ArenaFence.NATURAL_LENGTH) < 0.01, "o tamanho natural do vão confere com o modelo (%.3f m)" % float(model["length"]))
	var worst_foot := 0.0
	var worst_top := 0.0
	var not_covering := 0
	for i in spans.size():
		var t := ArenaFence.instance_transform(spans[i], model["local"])
		var box := t * mesh_box
		worst_foot = maxf(worst_foot, absf(box.position.y - (ArenaLayout.WALL_HEIGHT - ArenaFence.POST_SINK)))
		worst_top = maxf(worst_top, absf(box.size.y - mesh_box.size.y * PostoKit.FENCE_SCALE))
		var a: Vector3 = spans[i]["from"]
		var b: Vector3 = spans[i]["to"]
		var grown := box.grow(0.2)
		if not (grown.has_point(Vector3(a.x, box.position.y + 0.5, a.z)) and grown.has_point(Vector3(b.x, box.position.y + 0.5, b.z))):
			not_covering += 1
	check(worst_foot < 0.01, "o pé do poste fica no topo do muro, 2 cm dentro (erro %.3f m)" % worst_foot)
	check(worst_top < 0.05, "todo vão com a mesma altura (diferença %.3f m)" % worst_top)
	check(not_covering == 0, "cada vão vai de um poste ao seguinte (%d fora do lugar)" % not_covering)
	# nada mais em cima do muro além da cerca e dos postes de luz
	var on_wall := 0
	var lamp_count := 0
	for piece in decor.get_children():
		if piece == fence:
			continue
		var n3 := piece as Node3D
		if n3 != null and n3.position.y >= 1.0:
			on_wall += 1
		if str(piece.scene_file_path).ends_with("StreetLights.gltf"):
			lamp_count += 1
	check(on_wall == 0, "nenhum adereço em cima do muro além da cerca (%d)" % on_wall)
	check(lamp_count == ArenaLayout.POSTS.size(), "os postes de luz continuam (%d)" % lamp_count)
	check(decor.find_children("*", "CollisionObject3D", true, false).is_empty(), "a decoração segue sem colisão")
	main.queue_free()
	await process_frame
