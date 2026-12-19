class_name ZombieHeadRaise
extends SkeletonModifier3D
## Levanta o rosto do magro enquanto o feixe dos olhos está aceso: nas animações do Mixamo ele corre olhando
## o chão (uns 45 graus) e a câmera de cima não via os olhos. Levanta só o que faltar para o rosto ficar na
## horizontal: o movimento de lado continua e ele nunca olha para o céu.

const NODE_NAME := "CabecaErguida"
const MAX_DEG := 50.0 # o máximo que pescoço e cabeça levantam juntos
const NECK_SHARE := 0.35 # parte feita no pescoço; o resto na cabeça
const BLEND_TIME := 0.25 # segundos para levantar ou para soltar

var on := false
var weight := 0.0 # 0 = como na animação, 1 = levantado
var head_bone := -1 # número dos ossos, procurado pelo nome só na primeira vez
var neck_bone := -1

func _process_modification_with_delta(delta: float) -> void:
	weight = move_toward(weight, 1.0 if on else 0.0, delta / BLEND_TIME)
	if weight <= 0.0:
		return
	var skel := get_skeleton()
	if head_bone < 0:
		head_bone = skel.find_bone(ZombieLook.HEAD)
		neck_bone = skel.find_bone(ZombieLook.NECK)
	# para onde o rosto aponta agora (em repouso ele olha para +Z)
	var face := (skel.get_bone_global_pose(head_bone).basis * skel.get_bone_global_rest(head_bone).basis.inverse()).orthonormalized() * Vector3(0, 0, 1)
	var raise := clampf(asin(clampf(-face.y, -1.0, 1.0)), 0.0, deg_to_rad(MAX_DEG)) * weight
	var axis := face.cross(Vector3.UP)
	if raise <= 0.0 or axis.length_squared() < 0.0001:
		return
	axis = axis.normalized()
	_turn(skel, neck_bone, axis, raise * NECK_SHARE)
	_turn(skel, head_bone, axis, raise * (1.0 - NECK_SHARE))

## Gira um osso em torno de um eixo do esqueleto. O Godot desfaz isto sozinho antes da próxima animação.
static func _turn(skel: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var parent := skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis.orthonormalized()
	var turned := Basis(axis, angle) * skel.get_bone_global_pose(bone).basis.orthonormalized()
	skel.set_bone_pose_rotation(bone, (parent.inverse() * turned).get_rotation_quaternion())
