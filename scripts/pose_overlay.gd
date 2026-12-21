class_name PoseOverlay
extends SkeletonModifier3D
## Aplica rotações extras nos ossos por cima da animação (ex.: pose de deslizar).
## As rotações são dadas em graus, em eixos do espaço do personagem
## (X = direita, Y = cima, -Z = frente), e são misturadas por `weight`.
## Os pés deste modelo são filhos do osso Root (rig com IK), então depois de
## girar as pernas os pés são reposicionados na ponta da canela.

var weight := 0.0
var drop := 0.0 ## quanto o corpo desce (metros)
## Fração do "drop" que vale agora (0 = dobra as pernas sem baixar o quadril, como no pulo).
var drop_factor := 1.0
var drop_bone := "Body"
var rig: Node3D
## Lista ordenada (pais antes dos filhos): [nome_do_osso, Vector3(graus em X, Y, Z)]
var entries: Array = []
## Pés presos à canela: [pé, canela]
var feet := [["Foot.L", "LowerLeg.L"], ["Foot.R", "LowerLeg.R"]]

var _ids: Array[int] = []

func _skeleton_changed(_old: Skeleton3D, _new: Skeleton3D) -> void:
	_ids.clear()

func _resolve() -> void:
	_ids.clear()
	var s := get_skeleton()
	for e in entries:
		_ids.append(s.find_bone(e[0]))

func _process_modification_with_delta(_delta: float) -> void:
	if weight <= 0.001 or rig == null:
		return
	var s := get_skeleton()
	if s == null:
		return
	if _ids.size() != entries.size():
		_resolve()

	# Guarda a relação pé/canela da animação original.
	var foot_rel := []
	for f in feet:
		var fi := s.find_bone(f[0])
		var li := s.find_bone(f[1])
		if fi < 0 or li < 0:
			foot_rel.append(null)
			continue
		foot_rel.append(s.get_bone_global_pose(li).affine_inverse() * s.get_bone_global_pose(fi))

	var to_skel: Basis = (s.global_transform.basis.orthonormalized().inverse() * rig.global_transform.basis.orthonormalized())
	var db := s.find_bone(drop_bone)
	if drop * drop_factor > 0.0 and db >= 0:
		var down_skel: Vector3 = to_skel * Vector3(0, -drop * weight * drop_factor, 0)
		var parent := s.get_bone_parent(db)
		var pg: Transform3D = s.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
		var local_off: Vector3 = pg.basis.inverse() * (down_skel / s.global_transform.basis.get_scale().x)
		s.set_bone_pose_position(db, s.get_bone_pose_position(db) + local_off)

	for i in entries.size():
		var idx: int = _ids[i]
		if idx < 0:
			continue
		var deg: Vector3 = entries[i][1] * weight
		var q := Quaternion.IDENTITY
		if deg.y != 0.0:
			q = Quaternion((to_skel * Vector3.UP).normalized(), deg_to_rad(deg.y)) * q
		if deg.x != 0.0:
			q = Quaternion((to_skel * Vector3.RIGHT).normalized(), deg_to_rad(deg.x)) * q
		if deg.z != 0.0:
			q = Quaternion((to_skel * Vector3.BACK).normalized(), deg_to_rad(deg.z)) * q
		_rotate_global(s, idx, q)

	# Reposiciona os pés na ponta da canela.
	for k in feet.size():
		if foot_rel[k] == null:
			continue
		var fi := s.find_bone(feet[k][0])
		var li := s.find_bone(feet[k][1])
		var want: Transform3D = s.get_bone_global_pose(li) * foot_rel[k]
		var p := s.get_bone_parent(fi)
		var pg2: Transform3D = s.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var local: Transform3D = pg2.affine_inverse() * want
		s.set_bone_pose_position(fi, local.origin)
		s.set_bone_pose_rotation(fi, local.basis.get_rotation_quaternion())

func _rotate_global(s: Skeleton3D, idx: int, q: Quaternion) -> void:
	var g: Transform3D = s.get_bone_global_pose(idx)
	var new_rot: Quaternion = q * g.basis.get_rotation_quaternion()
	var parent_idx := s.get_bone_parent(idx)
	var parent_rot := Quaternion.IDENTITY
	if parent_idx >= 0:
		parent_rot = s.get_bone_global_pose(parent_idx).basis.get_rotation_quaternion()
	s.set_bone_pose_rotation(idx, (parent_rot.inverse() * new_rot).normalized())
