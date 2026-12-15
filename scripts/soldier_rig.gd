class_name SoldierRig
extends Node3D
## Visual do soldado: modelo + animações + arma na mão (IK nos dois braços).
## Frente do rig = -Z. Estados: "aim" (mirando), "sprint" (arma pra cima),
## "slide" (deslizando), "reload", "throw" e "dead".

const MODEL := preload("res://assets/models/soldier.glb")
const GUNS := {
	"pistol": {"path": "res://assets/models/pistol.glb", "length": 0.30},
	"rifle": {"path": "res://assets/models/rifle.glb", "length": 1.0},
}

## Poses da arma relativas ao peito (pos em metros, rot em graus: x=pitch(+ cano pra cima), y=yaw(+ esquerda), z=roll)
const POSES := {
	"rifle": {
		"aim": {"pos": Vector3(0.16, 0.06, -0.32), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.12, -0.02, -0.26), "rot": Vector3(62, 28, -25)},
		"slide": {"pos": Vector3(0.14, 0.04, -0.34), "rot": Vector3(22, 10, -15)},
		"reload": {"pos": Vector3(0.10, -0.05, -0.30), "rot": Vector3(-25, 15, -35)},
		"throw": {"pos": Vector3(0.12, -0.12, -0.20), "rot": Vector3(-35, 25, -20)},
	},
	"pistol": {
		"aim": {"pos": Vector3(0.04, 0.16, -0.52), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.10, 0.06, -0.24), "rot": Vector3(78, 10, -10)},
		"slide": {"pos": Vector3(0.06, 0.12, -0.42), "rot": Vector3(18, 0, 0)},
		"reload": {"pos": Vector3(0.06, -0.02, -0.34), "rot": Vector3(-20, 20, -40)},
		"throw": {"pos": Vector3(0.10, -0.10, -0.22), "rot": Vector3(-45, 20, -10)},
	},
}

## Pose de deslizar (graus em eixos do personagem). X positivo = gira pra trás (cabeça pra trás / perna pra frente usa negativo).
const SLIDE_POSE := [
	["Hips", Vector3(14, 0, 0)],
	["Abdomen", Vector3(10, 0, 0)],
	["Torso", Vector3(8, 0, 0)],
	["Chest", Vector3(4, 0, 0)],
	["Head", Vector3(-24, 0, 0)],
	["UpperLeg.R", Vector3(76, 0, 0)],
	["LowerLeg.R", Vector3(-6, 0, 0)],
	["UpperLeg.L", Vector3(38, 0, -18)],
	["LowerLeg.L", Vector3(-118, 0, 0)],
]
## Deslocamento do peito na pose de deslizar (o corpo desce e inclina pra trás)
const SLIDE_CHEST_OFFSET := Vector3(0, -0.72, 0.28)

## Só para testes de ferramenta: se definido antes de entrar na árvore, é usado no lugar do soldado padrão.
var model_override: Node3D = null
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var overlay: PoseOverlay
var ik: TwoBoneIK3D
var gun_pivot: Node3D
var gun_models := {}
var muzzle: Node3D
var r_target: Node3D
var l_target: Node3D
var r_pole: Node3D
var l_pole: Node3D
var grenade_hand: Node3D

var weapon := "rifle"
var state := "aim"
var move_local := Vector2.ZERO  ## direção de movimento no espaço do rig (x=direita, y=frente)
var move_speed := 0.0
var recoil := 0.0
var throw_progress := 0.0
var _left_on_grenade := false

var _cur_anim := ""
var _pose_pos := Vector3.ZERO
var _pose_rot := Vector3.ZERO
var _slide_w := 0.0
var _ik_w := 1.0
var _chest := -1
var _reload_t := 0.0

func _ready() -> void:
	model = model_override if model_override != null else MODEL.instantiate()
	add_child(model)
	model.rotation_degrees.y = 180.0 # o modelo olha para +Z; o rig olha para -Z
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["Idle", "Idle_Gun", "Idle_Gun_Pointing", "Run", "Run_Back", "Run_Left", "Run_Right", "Run_Shoot", "Walk", "Roll"]:
		var a := anim.get_animation(_an(n))
		if a:
			a.loop_mode = Animation.LOOP_LINEAR
	_chest = skel.find_bone("Chest")
	if model_override == null:
		_recolor() # os nomes de material são do soldado padrão

	# Arma (pivot = ponto da empunhadura, -Z = cano)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	add_child(gun_pivot)
	for k in GUNS:
		var g: Node3D = load(GUNS[k]["path"]).instantiate()
		var box := _local_aabb(g)
		var s: float = GUNS[k]["length"] / box.size.x
		var holder := Node3D.new()
		holder.name = k
		holder.rotation_degrees.y = 90.0 # +X do modelo vira -Z
		holder.scale = Vector3.ONE * s
		holder.add_child(g)
		gun_pivot.add_child(holder)
		gun_models[k] = {"node": holder, "front": box.end.x * s, "back": -box.position.x * s, "top": box.end.y * s}
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	gun_pivot.add_child(muzzle)
	r_target = Node3D.new()
	r_target.name = "RHand"
	gun_pivot.add_child(r_target)
	l_target = Node3D.new()
	l_target.name = "LHand"
	gun_pivot.add_child(l_target)
	r_pole = Node3D.new()
	r_pole.name = "RPole"
	add_child(r_pole)
	l_pole = Node3D.new()
	l_pole.name = "LPole"
	add_child(l_pole)

	# Granada na mão esquerda (mostrada só ao arremessar)
	grenade_hand = Node3D.new()
	var gn: Node3D = load("res://assets/models/grenade.glb").instantiate()
	var gb := _local_aabb(gn)
	gn.scale = Vector3.ONE * (0.13 / max(gb.size.x, gb.size.y))
	grenade_hand.add_child(gn)
	grenade_hand.visible = false
	add_child(grenade_hand)

	# Modificadores: primeiro a pose extra (deslizar), depois o IK dos braços.
	overlay = PoseOverlay.new()
	overlay.rig = self
	overlay.entries = SLIDE_POSE
	overlay.drop = 0.62
	skel.add_child(overlay)
	ik = TwoBoneIK3D.new()
	skel.add_child(ik)
	ik.setting_count = 2
	ik.set_root_bone_name(0, "UpperArm.R")
	ik.set_middle_bone_name(0, "LowerArm.R")
	ik.set_end_bone_name(0, "Wrist.R")
	ik.set_target_node(0, ik.get_path_to(r_target))
	ik.set_pole_node(0, ik.get_path_to(r_pole))
	ik.set_root_bone_name(1, "UpperArm.L")
	ik.set_middle_bone_name(1, "LowerArm.L")
	ik.set_end_bone_name(1, "Wrist.L")
	ik.set_target_node(1, ik.get_path_to(l_target))
	ik.set_pole_node(1, ik.get_path_to(l_pole))

	set_weapon(weapon)
	var p: Dictionary = POSES[weapon]["aim"]
	_pose_pos = p["pos"]
	_pose_rot = p["rot"]

## Uniforme claro (como o time branco do vídeo) para destacar no chão escuro.
const UNIFORM_COLORS := {"Swat": Color(0.80, 0.81, 0.82), "Swat_Black": Color(0.13, 0.14, 0.15), "Visor": Color(0.05, 0.06, 0.07)}

func _recolor() -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D and UNIFORM_COLORS.has(mat.resource_name):
				var nm: StandardMaterial3D = mat.duplicate()
				nm.albedo_color = UNIFORM_COLORS[mat.resource_name]
				nm.roughness = 0.8
				m.set_surface_override_material(i, nm)

func _an(n: String) -> String:
	return "CharacterArmature|" + n

func set_weapon(w: String) -> void:
	weapon = w
	for k in gun_models:
		gun_models[k]["node"].visible = (k == w)
	var info: Dictionary = gun_models[w]
	muzzle.position = Vector3(0, info["top"] * 0.55, -info["front"])
	r_target.position = Vector3(0.0, -0.035, 0.07)
	if w == "rifle":
		l_target.position = Vector3(-0.02, -0.05, -info["front"] * 0.48)
	else:
		l_target.position = Vector3(-0.05, -0.06, 0.05)

func play(n: String, blend := 0.15, speed := 1.0) -> void:
	var full := _an(n)
	if _cur_anim != full:
		anim.play(full, blend)
		_cur_anim = full
	anim.speed_scale = speed

func play_once(n: String, blend := 0.1) -> void:
	var full := _an(n)
	anim.play(full, blend)
	_cur_anim = full

func get_muzzle_transform() -> Transform3D:
	return muzzle.global_transform

func chest_local() -> Vector3:
	if _chest < 0:
		return Vector3(0, 1.25, 0)
	var g: Vector3 = skel.global_transform * skel.get_bone_global_pose(_chest).origin
	return global_transform.affine_inverse() * g

func update_rig(delta: float) -> void:
	# --- animação base (pernas) ---
	match state:
		"dead":
			pass
		"slide":
			play("Idle_Gun", 0.12, 1.0)
		"sprint":
			play("Run", 0.15, clamp(move_speed / 6.5, 0.6, 1.6))
		_:
			if move_speed < 0.4:
				play("Idle_Gun", 0.2, 1.0)
			else:
				var sp: float = clamp(move_speed / 5.0, 0.5, 1.5)
				var d := move_local
				if abs(d.y) >= abs(d.x):
					play("Run" if d.y > 0 else "Run_Back", 0.18, sp)
				else:
					play("Run_Right" if d.x > 0 else "Run_Left", 0.18, sp)

	# --- deslizar (peso da pose) ---
	var sw := 1.0 if state == "slide" else 0.0
	_slide_w = move_toward(_slide_w, sw, delta * (7.0 if sw > 0.0 else 4.0))
	overlay.weight = _slide_w
	overlay.active = _slide_w > 0.001

	# --- pose da arma ---
	var key := state
	if key == "dead":
		key = "aim"
	var target: Dictionary = POSES[weapon].get(key, POSES[weapon]["aim"])
	var tp: Vector3 = target["pos"]
	var tr: Vector3 = target["rot"]
	if state == "reload":
		_reload_t += delta
		tr += Vector3(sin(_reload_t * 9.0) * 6.0, 0, 0)
	else:
		_reload_t = 0.0
	var k: float = 1.0 - exp(-delta * 14.0)
	_pose_pos = _pose_pos.lerp(tp, k)
	_pose_rot = _pose_rot.lerp(tr, k)
	recoil = move_toward(recoil, 0.0, delta * 1.2)
	recoil = lerp(recoil, 0.0, 1.0 - exp(-delta * 18.0))

	var chest := chest_local()
	var base := Vector3(0, chest.y, chest.z * 0.5)
	var pos := base + _pose_pos + Vector3(0, 0, recoil * 0.35) + SLIDE_CHEST_OFFSET * _slide_w
	var rot := _pose_rot + Vector3(recoil * 40.0, 0, 0)
	gun_pivot.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)), EULER_ORDER_YXZ), pos)

	# polos dos cotovelos (pra fora e pra baixo)
	r_pole.position = Vector3(0.7, chest.y - 0.5, 0.25)
	l_pole.position = Vector3(-0.7, chest.y - 0.5, 0.25)
	if weapon == "pistol" and state == "aim":
		r_pole.position = Vector3(0.6, chest.y - 0.6, 0.0)
		l_pole.position = Vector3(-0.6, chest.y - 0.6, 0.0)

	# --- IK ---
	var want_ik := 0.0 if state == "dead" else 1.0
	_ik_w = move_toward(_ik_w, want_ik, delta * 4.0)
	ik.influence = _ik_w
	ik.active = _ik_w > 0.001
	gun_pivot.visible = state != "dead" or _ik_w > 0.5

	# --- arremesso de granada: mão esquerda vai de trás da cabeça para frente ---
	var throwing := state == "throw"
	if throwing:
		var t: float = clamp(throw_progress / 0.45, 0.0, 1.0)
		var e := t * t * (3.0 - 2.0 * t)
		var back := Vector3(-0.32, chest.y + 0.38, 0.28)
		var front := Vector3(-0.12, chest.y + 0.22, -0.62)
		grenade_hand.position = back.lerp(front, e) if throw_progress < 0.45 else front.lerp(Vector3(-0.25, chest.y - 0.25, -0.2), clamp((throw_progress - 0.45) / 0.55, 0.0, 1.0))
		grenade_hand.visible = throw_progress < 0.44
	else:
		grenade_hand.visible = false
	if throwing != _left_on_grenade:
		_left_on_grenade = throwing
		ik.set_target_node(1, ik.get_path_to(grenade_hand if throwing else l_target))

static func _local_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	return box
