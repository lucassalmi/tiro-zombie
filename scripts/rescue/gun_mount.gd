class_name GunMount
extends SkeletonModifier3D
## A M4 do boneco: depois da animação e das mãos, põe a arma nas duas mãos, só na direita ou nas costas.
## Entra como o último filho do esqueleto (por isso trabalha depois de tudo). Peça da prévia da cena final.

const RIFLE := "res://assets/models/guns/rifle.fbx"
const MUZZLE_HEIGHT := 0.64 # a boca do cano, no modelo da M4 (de 1 m de comprimento)
const AWAY_FROM_HEAD := 0.22 # no arco para as costas a arma passa tanto para fora da cabeça
const AWAY_FROM_BODY := 0.14 # dando a volta no corpo, tanto para fora do braço direito

static var _scale := 0.0 # 0 = ainda não medido
static var _muzzle_local := Vector3.ZERO

var gun: Node3D
var _tip: Marker3D
var mode := "hidden" # "hidden" | "hands" | "hand_r" | "back"
var _rel := Transform3D.IDENTITY
var _capture := false
var _from := Transform3D.IDENTITY
var _k := 1.0
var _rate := 1.0
var _last := Transform3D.IDENTITY
var _around := false

## Troca de lugar. Com blend > 0 a arma vai do lugar de agora (ou de `from`) até o novo, nesse tempo, num arco longe da cabeça.
## `around`: sai do peito e dá a volta pelo lado direito, para não passar por dentro do colete.
func set_mode(m: String, blend := 0.0, from := Transform3D.IDENTITY, use_from := false, around := false) -> void:
	_around = around
	if blend > 0.0:
		_from = from if use_from else _last
		_k = 0.0
		_rate = 1.0 / blend
	else:
		_k = 1.0
	_capture = m == "hand_r"
	mode = m

## A arma no jeito do `gun_pivot` do soldado (-Z = cano, +X = direita): é por aqui que saem as cápsulas.
func pivot_frame() -> Transform3D:
	var t := gun.global_transform
	return Transform3D(t.basis.orthonormalized() * Basis(Vector3.UP, -PI / 2.0), t.origin)

## Um ponto preso na boca do cano, para o que precisa acompanhar a arma depois (a fumacinha).
func muzzle_node() -> Node3D:
	if _tip == null:
		_tip = Marker3D.new()
		_tip.position = _muzzle_local
		gun.add_child(_tip)
	return _tip

## A boca do cano no mundo.
func muzzle() -> Vector3:
	return gun.global_transform * _muzzle_local

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or gun == null:
		return
	if mode == "hidden":
		gun.visible = false
		return
	var m := Transform3D.IDENTITY
	match mode:
		"hands":
			m = two_hands(sk)
		"back":
			m = on_back(sk)
		"hand_r":
			if _capture:
				_rel = bone_xf(sk, "RightHand").affine_inverse() * two_hands(sk)
				_capture = false
			m = bone_xf(sk, "RightHand") * _rel
	if _k < 1.0:
		_k = minf(1.0, _k + delta * _rate)
		var s := smoothstep(0.0, 1.0, _k)
		if _around:
			m = _go_around(sk, m, s)
		else:
			m = _from.interpolate_with(m, s)
			var away := m.origin - bone_pos(sk, "Head")
			away.y = 0.0
			if away.length() > 0.01:
				m.origin += away.normalized() * AWAY_FROM_HEAD * sin(PI * s)
	gun.global_transform = m
	gun.visible = true
	_last = m

## De `_from` até `to` girando em volta da coluna, pela direita do corpo; a arma gira junto com a volta.
func _go_around(sk: Skeleton3D, to: Transform3D, s: float) -> Transform3D:
	var c := bone_pos(sk, "Spine2")
	var a := _from.origin - c
	var b := to.origin - c
	var side := bone_pos(sk, "RightArm") - bone_pos(sk, "LeftArm")
	var flat := func(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z)
	var half: float = flat.call(a).signed_angle_to(flat.call(side), Vector3.UP)
	var turn: float = half + flat.call(side).signed_angle_to(flat.call(b), Vector3.UP)
	var ring := lerpf(flat.call(a).length(), flat.call(b).length(), s) + AWAY_FROM_BODY * sin(PI * s)
	var at: Vector3 = flat.call(a).normalized().rotated(Vector3.UP, turn * s) * ring
	var still := Basis(Vector3.UP, -turn) * to.basis
	var basis := Basis(Vector3.UP, turn * s) * _from.basis.slerp(still, s)
	return Transform3D(basis, c + at + Vector3.UP * lerpf(a.y, b.y, s))

static func bone_pos(sk: Skeleton3D, n: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + n)).origin

static func bone_xf(sk: Skeleton3D, n: String) -> Transform3D:
	var x := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + n))
	return Transform3D(x.basis.orthonormalized(), x.origin)

## O modelo da arma: +X = cano, +Y = para cima. x = cano, z = o "para cima" da arma.
static func rifle(x: Vector3, z: Vector3, o: Vector3) -> Transform3D:
	x = x.normalized()
	z = (z - z.dot(x) * x).normalized()
	return Transform3D(Basis(x, z, x.cross(z)), o)

static func two_hands(sk: Skeleton3D) -> Transform3D:
	var gr := bone_pos(sk, "RightHand").lerp(bone_pos(sk, "RightHandMiddle1"), 0.5)
	var gl := bone_pos(sk, "LeftHand").lerp(bone_pos(sk, "LeftHandMiddle1"), 0.5)
	var d := (gl - gr).normalized()
	var side := d.cross(Vector3.UP).normalized()
	var up0 := side.cross(d).normalized()
	var a := atan2(0.06, 0.22) # a mão esquerda fica 22 cm à frente do cabo e 6 cm acima
	var x := d * cos(a) - up0 * sin(a)
	var z := d * sin(a) + up0 * cos(a)
	return rifle(x, z, gr + Vector3.UP.cross(x).normalized() * 0.025)

static func on_back(sk: Skeleton3D) -> Transform3D:
	var i := sk.find_bone("mixamorig_Spine2")
	var p := sk.get_bone_global_pose(i)
	var dq := p.basis.get_rotation_quaternion() * sk.get_bone_global_rest(i).basis.get_rotation_quaternion().inverse()
	var back := dq * Vector3(0, 0, -1) # o modelo olha para +Z
	var up := dq * Vector3.UP
	var left := dq * Vector3(1, 0, 0)
	var x := (-up * 0.85 - left * 0.5).normalized()
	var z := (back - back.dot(x) * x).normalized()
	var center := p.origin + back * 0.17 + up * 0.02
	var local := rifle(x, z, center - x * 0.197 - z * 0.034)
	var g := sk.global_transform
	return Transform3D(g.basis.orthonormalized(), g.origin) * local

## O modelo é medido uma vez (a M4 do jogo tem 1 m) e copiado.
static func _measure() -> void:
	if _scale > 0.0:
		return
	var g: Node3D = load(RIFLE).instantiate()
	var box := SoldierRig.local_aabb(g)
	_scale = 1.0 / box.size.x
	_muzzle_local = Vector3(box.end.x, MUZZLE_HEIGHT, 0.0) * _scale
	g.free()

static func _make_m4() -> Node3D:
	_measure()
	var mount := Node3D.new()
	var g: Node3D = load(RIFLE).instantiate()
	Weapons.darken(g)
	g.scale = Vector3.ONE * _scale
	mount.add_child(g)
	for mi in mount.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = Player.PLAYER_RENDER_LAYER
	mount.visible = false
	return mount

## Faz a M4 e o GunMount do boneco. O suporte da arma entra em `parent` (nunca no mundo solto: quem apaga o `parent`
## apaga a M4) e o GunMount entra por último no esqueleto, depois do IK e das mãos.
static func attach(rig: SoldierRig, parent: Node) -> GunMount:
	_measure()
	var m := GunMount.new()
	m.gun = _make_m4()
	parent.add_child(m.gun)
	rig.skel.add_child(m)
	return m
