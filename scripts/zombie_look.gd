class_name ZombieLook
extends RefCounted
## Cada GLB já traz o esqueleto, os materiais e as animações do seu personagem.

const LIB := "z"
const LOOPED := ["Walk", "Run", "Idle", "Crawl"]
const LEG_BONES := ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]
const RENDER_LAYER := 2

static var _libraries: Dictionary[PackedScene, AnimationLibrary] = {}
static var _heights: Dictionary[PackedScene, float] = {}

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
