class_name HandGrip
extends SkeletonModifier3D
## Depois do IK: vira as mãos como a pegada pede (copiando o giro do alvo), divide a torção com o
## antebraço e fecha os dedos em volta da arma.

const SIDES := ["Right", "Left"]
const FINGERS := ["Index", "Middle", "Ring", "Pinky"]
const FOREARM_TWIST := 0.5 # parte da torção do punho que o antebraço acompanha (como o rádio e a ulna)
const INDEX_REACH := 45.0 # graus que a base do indicador pode abrir para alcançar o gatilho

var targets: Array[Node3D] = [null, null] # [direita, esquerda]
var weights: Array[float] = [1.0, 1.0]
var turns: Array[float] = [1.0, 1.0] # 0 = só fecha os dedos, sem virar a mão (a da granada)
var curls: Array = [{}, {}] # dedo -> [graus nas 3 juntas]
var thumbs: Array = [[], []] # para onde aponta cada um dos 3 ossos do polegar, no espaço da arma
var thumb_in_hand: Array[bool] = [false, false] # ou no espaço da própria mão (segurando algo solto da arma)
var gun: Node3D
var trigger := Vector3.ZERO # onde o indicador direito vai, no espaço da arma
var twist_centers: Array[float] = [0.0, 0.0] # torção normal de cada pegada; o salto de 360° fica longe dela
var prefix := "mixamorig_"

func _process_modification_with_delta(_delta: float) -> void:
	var s := get_skeleton()
	if s == null:
		return
	for i in 2:
		if weights[i] <= 0.001 or targets[i] == null:
			continue
		var w := weights[i] * turns[i]
		if w > 0.001:
			var hand := s.find_bone(prefix + SIDES[i] + "Hand")
			var want := (s.global_transform.basis.inverse() * targets[i].global_transform.basis).get_rotation_quaternion()
			_twist_forearm(s, hand, want, twist_centers[i], w)
			var parent := s.get_bone_global_pose(s.get_bone_parent(hand)).basis.get_rotation_quaternion()
			var local := (parent.inverse() * want).normalized()
			s.set_bone_pose_rotation(hand, s.get_bone_pose_rotation(hand).slerp(local, w))
		_close_fingers(s, i)
		_point_thumb(s, i)
		if i == 0 and gun != null:
			_aim_index(s, weights[i])

## Gira o antebraço no próprio eixo (não move o punho) para a pele não torcer no punho.
func _twist_forearm(s: Skeleton3D, hand: int, want: Quaternion, center: float, w: float) -> void:
	var fore := s.get_bone_parent(hand)
	var fore_rot := s.get_bone_global_pose(fore).basis.get_rotation_quaternion()
	var rest := s.get_bone_rest(hand).basis.get_rotation_quaternion()
	var delta := (fore_rot.inverse() * want) * rest.inverse()
	var axis := s.get_bone_rest(hand).origin.normalized() # o antebraço aponta para a mão
	var along := Vector3(delta.x, delta.y, delta.z).dot(axis)
	var angle := wrapf(2.0 * atan2(along, delta.w), center - PI, center + PI)
	var q := Quaternion(axis, angle * FOREARM_TWIST * w)
	s.set_bone_pose_rotation(fore, (s.get_bone_pose_rotation(fore) * q).normalized())

func _close_fingers(s: Skeleton3D, i: int) -> void:
	for finger in curls[i]:
		var angles: Array = curls[i][finger]
		for j in angles.size():
			var bone := s.find_bone("%s%sHand%s%d" % [prefix, SIDES[i], finger, j + 1])
			if bone < 0:
				continue
			var rest := s.get_bone_rest(bone).basis.get_rotation_quaternion()
			var bent := rest * Quaternion(Vector3.RIGHT, deg_to_rad(angles[j])) # dobra para o lado da palma
			s.set_bone_pose_rotation(bone, s.get_bone_pose_rotation(bone).slerp(bent, weights[i]))

## O polegar não fecha como os outros dedos: cada osso é apontado para onde a pegada manda.
func _point_thumb(s: Skeleton3D, i: int) -> void:
	if gun == null:
		return
	var to_skel := s.global_transform.basis.inverse() * gun.global_transform.basis
	if thumb_in_hand[i]:
		to_skel = s.get_bone_global_pose(s.find_bone(prefix + SIDES[i] + "Hand")).basis.orthonormalized()
	for j in thumbs[i].size():
		var bone := s.find_bone("%s%sHandThumb%d" % [prefix, SIDES[i], j + 1])
		var tip := s.find_bone("%s%sHandThumb%d" % [prefix, SIDES[i], j + 2])
		if bone < 0 or tip < 0:
			continue
		var pose := s.get_bone_global_pose(bone)
		var now := (s.get_bone_global_pose(tip).origin - pose.origin).normalized()
		var want: Vector3 = (to_skel * (thumbs[i][j] as Vector3)).normalized()
		var turned := Quaternion(now, want) * pose.basis.get_rotation_quaternion()
		var parent := s.get_bone_global_pose(s.get_bone_parent(bone)).basis.get_rotation_quaternion()
		s.set_bone_pose_rotation(bone, s.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), weights[i]))

## A base do indicador direito gira para o meio do dedo cair no gatilho.
func _aim_index(s: Skeleton3D, w: float) -> void:
	var base := s.find_bone(prefix + "RightHandIndex1")
	var last := s.find_bone(prefix + "RightHandIndex3")
	if base < 0 or last < 0:
		return
	var pose := s.get_bone_global_pose(base)
	var now := (s.get_bone_global_pose(last).origin - pose.origin).normalized()
	var at: Vector3 = s.global_transform.affine_inverse() * (gun.global_transform * trigger)
	var turn := Quaternion(now, (at - pose.origin).normalized())
	var most := deg_to_rad(INDEX_REACH)
	if turn.get_angle() > most:
		turn = Quaternion.IDENTITY.slerp(turn, most / turn.get_angle())
	var parent := s.get_bone_global_pose(s.get_bone_parent(base)).basis.get_rotation_quaternion()
	var local := (parent.inverse() * turn * pose.basis.get_rotation_quaternion()).normalized()
	s.set_bone_pose_rotation(base, s.get_bone_pose_rotation(base).slerp(local, w))
