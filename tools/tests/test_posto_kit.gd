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
