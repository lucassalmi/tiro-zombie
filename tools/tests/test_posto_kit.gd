extends "res://tools/tests/test_base.gd"
## As 7 peças do posto: tamanho, posição, sem o barril vermelho, texturas e créditos.

# peça: [medida, mínimo, máximo]; "l" = comprimento (maior lado no chão), "a" = altura
const EXPECTED := {
	"sacos": [["l", 4.4, 4.8], ["a", 0.9, 1.1]],
	"concreto": [["a", 0.7, 1.2]],
	"concreto_painel": [["a", 1.8, 2.3]],
	"cerca": [["a", 2.0, 2.4]],
	"pilha_caixotes": [["a", 1.8, 2.1]],
	"barris_rede": [["a", 0.9, 1.2]],
	"municao": [["l", 0.24, 0.28]],
}
const MAX_TEXTURE := 2048

func _initialize() -> void:
	await process_frame
	check(PostoKit.PIECES.size() == EXPECTED.size(), "7 peças na tabela (%d)" % PostoKit.PIECES.size())
	for id in EXPECTED:
		_test_piece(id)
	_test_stacked_crates()
	_test_no_red_barrel()
	_test_credits()
	finish()

func _test_piece(id: String) -> void:
	check(PostoKit.PIECES.has(id), "%s existe" % id)
	if not PostoKit.PIECES.has(id):
		return
	var piece := PostoKit.make(id)
	var meshes := piece.find_children("*", "MeshInstance3D", true, false)
	check(piece.name == id and not meshes.is_empty(), "%s montada, com malha (%d)" % [id, meshes.size()])
	var box := SoldierRig._local_aabb(piece)
	var size := PostoKit.size(id)
	check(size.is_equal_approx(box.size), "%s: size() é a caixa da peça (%s e %s)" % [id, size, box.size])
	check(absf(box.position.y) <= 0.01, "%s: base no chão (%.3f)" % [id, box.position.y])
	check(absf(box.get_center().x) <= 0.01 and absf(box.get_center().z) <= 0.01, "%s: centralizada (%s)" % [id, box.get_center()])
	for e in EXPECTED[id]:
		var v: float = box.size.y if e[0] == "a" else maxf(box.size.x, box.size.z)
		check(v >= e[1] and v <= e[2], "%s: %s entre %.2f e %.2f (%.2f)" % [id, "altura" if e[0] == "a" else "comprimento", e[1], e[2], v])
	var biggest := 0
	for mi in meshes:
		for tex in _textures(mi):
			biggest = maxi(biggest, maxi(tex.get_width(), tex.get_height()))
	check(biggest > 0 and biggest <= MAX_TEXTURE, "%s: texturas de no máximo %d (%d)" % [id, MAX_TEXTURE, biggest])
	piece.free()

func _materials(mi: MeshInstance3D) -> Array:
	var found: Array = []
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i)
		if m != null:
			found.append(m)
	return found

func _textures(mi: MeshInstance3D) -> Array:
	var found: Array = []
	for m in _materials(mi):
		for prop in m.get_property_list():
			var v: Variant = m.get(prop["name"])
			if v is Texture2D:
				found.append(v)
	return found

## Os dois caixotes de cima descansam na fileira de baixo, sem um atravessar o outro.
func _test_stacked_crates() -> void:
	var piece := PostoKit.make("pilha_caixotes")
	var holder := piece.get_child(0)
	var bottom := _footprint(holder.get_child(0), piece)
	var tops := [_footprint(holder.get_child(1), piece), _footprint(holder.get_child(2), piece)]
	var shared := 0.0
	for poly in Geometry2D.intersect_polygons(tops[0], tops[1]):
		shared += _area(poly)
	check(shared < 0.001, "os caixotes de cima não se atravessam (%.3f m2 em comum)" % shared)
	for hull in tops:
		var middle := Vector2.ZERO
		for i in hull.size() - 1: # o último ponto repete o primeiro
			middle += hull[i]
		middle /= hull.size() - 1
		check(Geometry2D.is_point_in_polygon(middle, bottom), "o caixote de cima está apoiado na fileira de baixo (%s)" % middle)
	piece.free()

## A sombra no chão (contorno em x/z) de todas as malhas de um nó.
func _footprint(part: Node, piece: Node3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for mi in part.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		var xf := PostoKit._transform_in(mi, piece)
		for s in mesh.get_surface_count():
			for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := xf * v
				points.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(points)

func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(sum) / 2.0

func _test_no_red_barrel() -> void:
	for id in PostoKit.PIECES:
		for part in PostoKit.PIECES[id]["parts"]:
			check(not (part["nodes"] as Array).has(PostoKit.RED_BARREL), "%s não lista o barril vermelho" % id)
	for id in ["concreto", "concreto_painel"]:
		var piece := PostoKit.make(id)
		check(piece.find_child(PostoKit.RED_BARREL, true, false) == null, "%s sem o nó do barril" % id)
		var names: Array = []
		for mi in piece.find_children("*", "MeshInstance3D", true, false):
			for m in _materials(mi):
				names.append(m.resource_name)
		check(not names.is_empty() and not names.has("lambert7"), "%s sem o material do barril (%s)" % [id, names])
		piece.free()

func _test_credits() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	var packs := DirAccess.get_directories_at(PostoKit.DIR)
	check(packs.size() == 5, "5 pacotes (%d)" % packs.size())
	for pack in packs:
		check(credits.contains(pack), "%s aparece nos créditos" % pack)
		check(FileAccess.file_exists(PostoKit.DIR + pack + "/license.txt"), "%s tem license.txt" % pack)
