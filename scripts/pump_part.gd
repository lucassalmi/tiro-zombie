class_name PumpPart
extends RefCounted
## A bomba da escopeta é uma peça solta do modelo: aqui ela ganha uma malha própria, para o soldado
## poder puxá-la junto com a mão.

const MAX_LENGTH := 0.25 # o cano e o tubo também passam pelo ponto da mão, mas são compridos
const WELD := 0.0001 # vértices a menos que isso são o mesmo ponto

## Separa, dentro de `holder`, a peça curta que passa pela altura do ponto `at` (espaço do `pivot`).
## Devolve a malha nova, ou null se não achar.
static func split(pivot: Node3D, holder: Node3D, at: Vector3) -> MeshInstance3D:
	var to_pivot := pivot.global_transform.affine_inverse()
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var part := mi as MeshInstance3D
		var points := _loose_part(part, to_pivot * part.global_transform, at.z)
		if not points.is_empty():
			return _cut(part, points)
	return null

## Os pontos (chaves soldadas) da peça solta curta que passa por `z`.
static func _loose_part(mi: MeshInstance3D, to_pivot: Transform3D, z: float) -> Dictionary:
	var faces := mi.mesh.get_faces()
	var ids := {}
	var parent: Array[int] = []
	var keys: Array[Vector3] = []
	for t in range(0, faces.size(), 3):
		var tri := []
		for e in 3:
			var key := faces[t + e].snappedf(WELD)
			if not ids.has(key):
				ids[key] = parent.size()
				parent.append(parent.size())
				keys.append(key)
			tri.append(ids[key])
		for e in [1, 2]:
			parent[_root(parent, tri[e])] = _root(parent, tri[0])
	var boxes := {}
	for i in keys.size():
		var r := _root(parent, i)
		var p := to_pivot * keys[i]
		boxes[r] = (boxes[r] as AABB).expand(p) if boxes.has(r) else AABB(p, Vector3.ZERO)
	for r in boxes:
		var box: AABB = boxes[r]
		if box.size.z <= MAX_LENGTH and box.position.z <= z and box.end.z >= z:
			var out := {}
			for i in keys.size():
				if _root(parent, i) == r:
					out[keys[i]] = true
			return out
	return {}

static func _root(parent: Array[int], i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i

## Divide a malha em duas (a peça e o resto), com os mesmos materiais.
static func _cut(mi: MeshInstance3D, points: Dictionary) -> MeshInstance3D:
	var whole := mi.mesh
	var meshes: Array[ArrayMesh] = [ArrayMesh.new(), ArrayMesh.new()] # resto, peça
	var materials := [[], []]
	for s in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if index.is_empty():
			index = PackedInt32Array(range(verts.size()))
		var halves: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
		for t in range(0, index.size(), 3):
			var side := 1 if points.has(verts[index[t]].snappedf(WELD)) else 0
			halves[side].append_array([index[t], index[t + 1], index[t + 2]])
		for side in 2:
			if halves[side].is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = halves[side]
			meshes[side].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			meshes[side].surface_set_material(meshes[side].get_surface_count() - 1, whole.surface_get_material(s))
			materials[side].append(mi.get_surface_override_material(s))
	var part := MeshInstance3D.new()
	part.name = "Pump"
	mi.get_parent().add_child(part)
	part.transform = mi.transform
	mi.mesh = meshes[0]
	part.mesh = meshes[1]
	for side in 2:
		var node: MeshInstance3D = mi if side == 0 else part
		for s in materials[side].size():
			node.set_surface_override_material(s, materials[side][s])
	return part
