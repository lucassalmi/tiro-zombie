class_name BoneShrink
extends SkeletonModifier3D
## Encolhe ossos até sumirem, por cima da animação. Usado quando o calibre 12
## arranca a cabeça: o osso da cabeça (e os filhos dele) somem do corpo e a
## cabeça de verdade vira um pedaço solto (ver scripts/head_chunk.gd).

const GONE := 0.001

## Nomes dos ossos que somem.
var bones: PackedStringArray = PackedStringArray()

var _ids: PackedInt32Array = PackedInt32Array()

func _skeleton_changed(_old: Skeleton3D, _new: Skeleton3D) -> void:
	_ids.clear()

func _process_modification_with_delta(_delta: float) -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if _ids.size() != bones.size():
		_ids.clear()
		for n in bones:
			_ids.append(skel.find_bone(n))
	for i in _ids:
		if i >= 0:
			skel.set_bone_pose_scale(i, Vector3.ONE * GONE)
