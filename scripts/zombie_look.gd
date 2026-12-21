class_name ZombieLook
extends RefCounted
## Cada GLB já traz o esqueleto, os materiais e as animações do seu personagem.

const LIB := "z"
const LOOPED := ["Walk", "Run", "Idle", "Crawl"]
const LEG_BONES := ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]
const HEAD_BONE := "mixamorig_Head"
## Um vértice entra na cabeça quando o osso da cabeça pesa mais do que isto nele.
const HEAD_WEIGHT := 0.5
const RENDER_LAYER := 2

static var _libraries: Dictionary[PackedScene, AnimationLibrary] = {}
static var _heights: Dictionary[PackedScene, float] = {}
static var _head_meshes: Dictionary[PackedScene, ArrayMesh] = {}

static func anim_name(n: String) -> String:
	return LIB + "/" + n

static func build(scene: PackedScene, height: float) -> Node3D:
	var model := scene.instantiate() as Node3D
	var player := model.get_node("AnimationPlayer") as AnimationPlayer
	if not _libraries.has(scene):
		_libraries[scene] = _make_library(player.get_animation_library(""))
		_heights[scene] = _model_height(model)
	model.scale = Vector3.ONE * (height / _heights[scene])
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = RENDER_LAYER
	player.remove_animation_library("")
	player.add_animation_library(LIB, _libraries[scene])
	return model

## Os jogadores têm relógios independentes e dividem a biblioteca do mesmo modelo.
static func _make_library(source: AnimationLibrary) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for clip in source.get_animation_list():
		var animation := source.get_animation(clip)
		if clip in LOOPED:
			animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, animation)
	if library.has_animation("Crawl"):
		var half := library.get_animation("Crawl").duplicate() as Animation
		for bone in LEG_BONES:
			var track := half.add_track(Animation.TYPE_SCALE_3D)
			half.track_set_path(track, NodePath("Skeleton3D:" + bone))
			half.scale_track_insert_key(track, 0.0, Vector3.ONE * 0.01)
		library.add_animation("CrawlHalf", half)
	return library

## Malha da cabeça recortada do próprio modelo, no espaço do osso da cabeça
## (ou seja: dá para pendurar numa Transform3D igual à do osso e cai no lugar).
## Cada modelo é recortado uma vez só e o resultado fica guardado.
## Devolve null quando o modelo não tem osso de cabeça com peso (o cachorro, por exemplo).
static func head_mesh(scene: PackedScene, model: Node3D) -> ArrayMesh:
	if _head_meshes.has(scene):
		return _head_meshes[scene]
	var built := _cut_head(model)
	_head_meshes[scene] = built
	return built

static func _cut_head(model: Node3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin == null or mi.skeleton.is_empty():
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel == null:
			continue
		var head := skel.find_bone(HEAD_BONE)
		if head < 0:
			continue
		var head_bones := _with_children(skel, head)
		var binds := _head_binds(mi.skin, skel, head_bones)
		if binds.is_empty():
			continue
		var poses := {}
		for i in binds:
			poses[i] = mi.skin.get_bind_pose(i)
		for s in mi.mesh.get_surface_count():
			_cut_surface(out, mi.mesh, s, poses)
	return null if out.get_surface_count() == 0 else out

## O osso e todos os descendentes dele (o topo da cabeça costuma ser um osso filho).
static func _with_children(skel: Skeleton3D, bone: int) -> PackedInt32Array:
	var all := PackedInt32Array([bone])
	for child in skel.get_bone_children(bone):
		all.append_array(_with_children(skel, child))
	return all

## Índices de vínculo (bind) da pele que apontam para os ossos da cabeça.
static func _head_binds(skin: Skin, skel: Skeleton3D, bones: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skel.find_bone(skin.get_bind_name(i))
		if bone in bones:
			out.append(i)
	return out

## Copia para "out" os triângulos de uma superfície cujos três vértices são da cabeça,
## já levados para o espaço do osso (posição da pele = pose_do_osso * bind * vértice).
## "poses" = índice de vínculo da cabeça -> bind pose daquele vínculo.
static func _cut_surface(out: ArrayMesh, mesh: Mesh, surface: int, poses: Dictionary) -> void:
	var arrays := mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bone_ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if verts.is_empty() or bone_ids.is_empty() or indices.is_empty():
		return
	var per_vertex := bone_ids.size() / verts.size()
	var is_head := []
	var vertex_bind := []
	is_head.resize(verts.size())
	vertex_bind.resize(verts.size())
	for v in verts.size():
		var w := 0.0
		var best := -1.0
		var best_bind := -1
		for k in per_vertex:
			var id: int = bone_ids[v * per_vertex + k]
			if not poses.has(id):
				continue
			var kw: float = weights[v * per_vertex + k]
			w += kw
			if kw > best:
				best = kw
				best_bind = id
		is_head[v] = w > HEAD_WEIGHT
		vertex_bind[v] = best_bind
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kept := 0
	for i in range(0, indices.size(), 3):
		if not (is_head[indices[i]] and is_head[indices[i + 1]] and is_head[indices[i + 2]]):
			continue
		kept += 1
		for k in 3:
			var v: int = indices[i + k]
			var bind: Transform3D = poses[vertex_bind[v]]
			if not normals.is_empty():
				st.set_normal((bind.basis * normals[v]).normalized())
			if not uvs.is_empty():
				st.set_uv(uvs[v])
			st.add_vertex(bind * verts[v])
	if kept == 0:
		return
	st.index()
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(surface))

static func _model_height(root: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	return hi - lo
