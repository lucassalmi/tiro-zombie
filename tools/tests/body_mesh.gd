extends RefCounted
## Pele do soldado calculada no processador (como a placa de vídeo faz), para o teste saber
## se a arma atravessa o corpo que a pessoa vê, e não só os ossos.

const CELL := 0.06

var _surfaces := [] # {mi, verts, bones, weights, n, bind_bone, bind_pose, tris: {parte: [índices]}}

func _init(model: Node3D, skel: Skeleton3D) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.skin == null:
			continue
		var bind_bone := []
		var bind_pose := []
		for j in m.skin.get_bind_count():
			var nm := m.skin.get_bind_name(j)
			bind_bone.append(skel.find_bone(nm) if nm != &"" else m.skin.get_bind_bone(j))
			bind_pose.append(m.skin.get_bind_pose(j))
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				for i in verts.size():
					idx.append(i)
			var n := bones.size() / verts.size()
			var part_of := []
			for i in verts.size():
				var best := 0.0
				var bone := 0
				for k in n:
					if weights[i * n + k] > best:
						best = weights[i * n + k]
						bone = bind_bone[bones[i * n + k]]
				part_of.append(_part(skel.get_bone_name(bone).replace("mixamorig_", "")))
			var tris := {}
			for t in range(0, idx.size(), 3):
				var part: String = part_of[idx[t]]
				if part == "":
					continue
				if not tris.has(part):
					tris[part] = []
				(tris[part] as Array).append_array([idx[t], idx[t + 1], idx[t + 2]])
			_surfaces.append({"mi": m, "verts": verts, "bones": bones, "weights": weights, "n": n,
				"bind_bone": bind_bone, "bind_pose": bind_pose, "tris": tris})

## Mãos, canelas e pés ficam de fora: a mão segura a arma (encostar é o certo).
static func _part(bone: String) -> String:
	if bone.contains("Hand"):
		return ""
	if bone.ends_with("UpLeg"):
		return "thighR" if bone.begins_with("Right") else "thighL"
	if bone.ends_with("ForeArm"):
		return "foreR" if bone.begins_with("Right") else "foreL"
	if bone.ends_with("Arm"):
		return "armR" if bone.begins_with("Right") else "armL"
	if bone.begins_with("Spine") or bone.ends_with("Shoulder") or bone == "Hips":
		return "torso"
	if bone.begins_with("Head") or bone == "Neck":
		return "head"
	return ""

## Triângulos do corpo no mundo, por parte. `poses`: pose global de cada osso depois dos ajustes.
func triangles(poses: Array, parts: Array) -> Dictionary:
	var out := {}
	for part in parts:
		out[part] = PackedVector3Array()
	for s in _surfaces:
		var to_world: Transform3D = (s["mi"] as MeshInstance3D).global_transform
		var mats := []
		for j in (s["bind_bone"] as Array).size():
			mats.append((poses[s["bind_bone"][j]] as Transform3D) * (s["bind_pose"][j] as Transform3D))
		var verts: PackedVector3Array = s["verts"]
		var bones: PackedInt32Array = s["bones"]
		var weights: PackedFloat32Array = s["weights"]
		var n: int = s["n"]
		var done := {}
		for part in parts:
			if not (s["tris"] as Dictionary).has(part):
				continue
			var list: PackedVector3Array = out[part]
			for i in s["tris"][part]:
				var p: Variant = done.get(i)
				if p == null:
					var sum := Vector3.ZERO
					var total := 0.0
					for k in n:
						var w := weights[i * n + k]
						if w > 0.0:
							sum += ((mats[bones[i * n + k]] as Transform3D) * verts[i]) * w
							total += w
					p = to_world * (sum / total)
					done[i] = p
				list.append(p)
			out[part] = list
	return out

## Onde as arestas da arma (pares de pontos no mundo) furam os triângulos: um ponto por aresta.
static func crossings(edges: PackedVector3Array, tris: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	if edges.is_empty() or tris.is_empty():
		return out
	var box := AABB(edges[0], Vector3.ZERO)
	for p in edges:
		box = box.expand(p)
	var grid := {}
	for t in range(0, tris.size(), 3):
		var tb := AABB(tris[t], Vector3.ZERO).expand(tris[t + 1]).expand(tris[t + 2])
		if not tb.intersects(box):
			continue
		var lo := Vector3i((tb.position / CELL).floor())
		var hi := Vector3i((tb.end / CELL).floor())
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				for z in range(lo.z, hi.z + 1):
					var c := Vector3i(x, y, z)
					if not grid.has(c):
						grid[c] = []
					(grid[c] as Array).append(t)
	for e in range(0, edges.size(), 2):
		var a := edges[e]
		var b := edges[e + 1]
		var eb := AABB(a, Vector3.ZERO).expand(b)
		var lo := Vector3i((eb.position / CELL).floor())
		var hi := Vector3i((eb.end / CELL).floor())
		var hit: Variant = null
		var seen := {}
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				for z in range(lo.z, hi.z + 1):
					for t in grid.get(Vector3i(x, y, z), []):
						if hit != null or seen.has(t):
							continue
						seen[t] = true
						hit = Geometry3D.segment_intersects_triangle(a, b, tris[t], tris[t + 1], tris[t + 2])
		if hit != null:
			out.append(hit)
	return out
