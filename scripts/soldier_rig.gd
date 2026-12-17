class_name SoldierRig
extends Node3D
## Visual do soldado: modelo + animações + arma na mão (IK nos dois braços).
## Frente do rig = -Z. Estados: "aim" (mirando), "sprint" (arma pra cima),
## "slide" (deslizando), "reload", "throw" e "dead".

## Qual soldado o jogo usa. Para ter outro soldado: acrescentar um perfil em PROFILES e em SLIDE_POSES e trocar esta constante.
const SOLDIER_PROFILE := "mixamo"
## Pegadas, no espaço do gun_pivot: para onde vão os dedos, para onde olha a palma, quanto cada dedo dobra,
## center (ponto da mão, em Y=dedos e Z=palma, que vai no ponto da arma) e twist (torção normal do punho).
## O ponto de cada arma está em Weapons.TABLE "hands" (right e left); no gatilho os dedos descem "grip_tilt" graus.
const GRIPS := {
	"trigger": {"fingers": Vector3(-0.15, 0.0, -1.0), "palm": Vector3(-1.0, 0.0, 0.15), "center": Vector3(0.0, 0.09, 0.045), "twist": 0.0,
		"curls": {"Index": [30, 60, 45], "Middle": [65, 80, 55], "Ring": [70, 80, 55], "Pinky": [75, 80, 55]},
		"thumb": [Vector3(-0.8, 0.25, -0.55), Vector3(-0.55, 0.0, -0.8), Vector3(-0.2, -0.1, -1.0)]},
	"support": {"fingers": Vector3(0.9, 0.25, -0.35), "palm": Vector3(-0.3, 1.0, 0.0), "center": Vector3(0.0, 0.075, 0.025), "twist": -150.0,
		"curls": {"Index": [35, 55, 35], "Middle": [40, 60, 40], "Ring": [45, 60, 40], "Pinky": [50, 60, 40]},
		"thumb": [Vector3(-0.25, 0.6, -0.75), Vector3(0.25, 0.2, -0.95), Vector3(0.25, 0.0, -1.0)]},
	# punho vertical na frente: como a mão do gatilho, espelhada
	"foregrip": {"fingers": Vector3(0.15, 0.0, -1.0), "palm": Vector3(1.0, 0.0, 0.15), "center": Vector3(0.0, 0.09, 0.045), "twist": -60.0,
		"curls": {"Index": [35, 55, 35], "Middle": [45, 65, 40], "Ring": [50, 65, 40], "Pinky": [55, 65, 40]},
		"thumb": [Vector3(0.15, 0.6, -0.8), Vector3(-0.25, 0.2, -0.95), Vector3(-0.25, 0.0, -1.0)]},
	"grenade": {"thumb": [], # só fecha os dedos: o punho fica como o braço deixa
		"curls": {"Index": [35, 50, 35], "Middle": [40, 55, 35], "Ring": [45, 55, 35], "Pinky": [45, 55, 35]}},
	"cup": {"fingers": Vector3(0.66, 0.15, -0.74), "palm": Vector3(1.0, 0.2, 0.3), "center": Vector3(0.0, 0.075, 0.025), "twist": 0.0,
		"curls": {"Index": [50, 65, 40], "Middle": [55, 70, 45], "Ring": [60, 70, 45], "Pinky": [65, 70, 45]},
		"thumb": [Vector3(-0.35, 0.3, -0.9), Vector3(-0.1, 0.1, -1.0), Vector3(0.0, 0.0, -1.0)]},
}
## Postura de tiro: o tronco gira (ombro da mão de apoio à frente) e a cabeça continua olhando para o alvo.
const BLADE_DEG := 38.0
const REACH_DEG := 30.0 # o ombro da mão de apoio vai mais à frente
## Coronha no ombro: o encaixe, a partir da junta do ombro direito (espaço do soldado).
const SHOULDER_POCKET := Vector3(-0.05, 0.04, -0.07)
## Onde fica a arma sem coronha nas poses de ombro (a partir do peito).
const SHOULDERLESS := Vector3(0.09, -0.06, -0.3)
## Granada: o tamanho dela e onde fica na mão esquerda (Y = dedos, Z = palma).
const THROW_BLEND := 8.0 # a mão leva ~0,11 s da arma até a granada (e de volta)
const THROW_SIDE := Vector3(-0.45, -0.10, -0.20) # por onde a mão contorna o ombro (a partir da junta)
const THROW_REACH := 0.47 # o braço tem 0,50 m: esticado até o fim, o cotovelo estala
const GRENADE_SIZE := 0.11
const GRENADE_IN_PALM := Vector3(0.0, 0.075, 0.045)
## Coice: metros que a arma recua por unidade de `recoil` (no ombro ele absorve quase tudo).
const KICK_SHOULDERED := 0.06
const KICK_FREE := 0.12
## Nomes de osso e de animação de cada soldado. O resto do código só usa as chaves (hips, chest, upper_arm_r...).
const PROFILES := {
	"mixamo": {
		"model": "res://assets/models/soldier2/soldado.glb", "anim_prefix": "m/", "library": true,
		"drop_bone": "mixamorig_Hips", "tint": Color(0.14, 0.2, 0.42), # uniforme azul-marinho escuro (pedido do usuário)
		"bones": {"hips": "mixamorig_Hips", "spine0": "mixamorig_Spine", "spine1": "mixamorig_Spine1", "chest": "mixamorig_Spine2", "head": "mixamorig_Head",
			"shoulder_l": "mixamorig_LeftShoulder", "upper_arm_r": "mixamorig_RightArm", "lower_arm_r": "mixamorig_RightForeArm", "hand_r": "mixamorig_RightHand",
			"upper_arm_l": "mixamorig_LeftArm", "lower_arm_l": "mixamorig_LeftForeArm", "hand_l": "mixamorig_LeftHand",
			"upper_leg_r": "mixamorig_RightUpLeg", "lower_leg_r": "mixamorig_RightLeg", "foot_r": "mixamorig_RightFoot",
			"upper_leg_l": "mixamorig_LeftUpLeg", "lower_leg_l": "mixamorig_LeftLeg", "foot_l": "mixamorig_LeftFoot"},
		"feet": [], # no esqueleto do Mixamo o pé já é filho da perna: gira junto
	},
}
## Animações do Mixamo (arquivo em ANIM_DIR) com o nome que o jogo usa.
const TINT_EMISSION := 0.03 # brilho próprio mínimo da textura (aparece mesmo fora da luz)
const MIXAMO_ANIMS := {"Idle_Gun": "idle", "Run": "run", "Run_Back": "run_back", "Run_Left": "run_left", "Run_Right": "run_right", "Death": "death"}
const MIXAMO_ANIM_DIR := "res://assets/models/soldier2/anims/"
const MIXAMO_LIB := "m"
const MIXAMO_CLIP := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const LOOPED_ANIMS := ["Idle", "Idle_Gun", "Idle_Gun_Pointing", "Run", "Run_Back", "Run_Left", "Run_Right", "Run_Shoot", "Walk", "Roll"]
static var _mixamo_library: AnimationLibrary
## Poses da arma relativas ao peito (pos em metros, rot em graus: x=pitch(+ cano pra cima), y=yaw(+ esquerda), z=roll).
## A chave é o "hold" da arma em Weapons.TABLE; cada arma soma o seu "offset".
const POSES := {
	"rifle": {
		"aim": {"shoulder": true, "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.02, -0.15, -0.36), "rot": Vector3(20, 20, -15)},
		"slide": {"shoulder": true, "pocket": Vector3(0.0, 0.03, -0.05), "rot": Vector3(18, 6, -10)},
		"reload": {"shoulder": true, "rot": Vector3(10, 7, -23)},
		"throw": {"pos": Vector3(0.2, -0.16, -0.28), "rot": Vector3(-42, 5, -12)},
	},
	"pistol": {
		"aim": {"pos": Vector3(-0.05, 0.16, -0.52), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.10, -0.14, -0.36), "rot": Vector3(35, 10, -10)},
		"slide": {"pos": Vector3(0.06, 0.12, -0.42), "rot": Vector3(18, 0, 0)},
		"reload": {"pos": Vector3(0.06, -0.01, -0.33), "rot": Vector3(5, 18, -30)},
		"throw": {"pos": Vector3(0.10, -0.10, -0.22), "rot": Vector3(-45, 20, -10)},
	},
}

## Pose de deslizar (graus em eixos do personagem). X positivo = gira pra trás (cabeça pra trás / perna pra frente usa negativo).
## Chaves de osso do perfil (ver PROFILES). Cada soldado pode ter a sua lista (os ângulos dependem do corpo).
const SLIDE_POSES := {
	"mixamo": [
		["hips", Vector3(14, 0, 0)],
		["spine0", Vector3(10, 0, 0)],
		["spine1", Vector3(8, 0, 0)],
		["chest", Vector3(4, 0, 0)],
		["head", Vector3(-24, 0, 0)],
		["upper_leg_r", Vector3(76, 0, 0)],
		["lower_leg_r", Vector3(-6, 0, 0)],
		["upper_leg_l", Vector3(38, 0, -18)],
		["lower_leg_l", Vector3(-118, 0, 0)],
	],
}
## Deslocamento do peito na pose de deslizar (o corpo desce e inclina pra trás)
const SLIDE_CHEST_OFFSET := Vector3(0, -0.72, 0.28)

## Só para testes de ferramenta: se definido antes de entrar na árvore, é usado no lugar do soldado padrão.
var model_override: Node3D = null
## Perfil do soldado (osso/animação). Normalmente SOLDIER_PROFILE; os testes podem trocar antes de entrar na árvore.
var profile := SOLDIER_PROFILE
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
var hand_grip: HandGrip
var _shoulder := Vector3.ZERO ## junta do ombro direito (espaço do soldado), depois das poses do último quadro
var _placed := false
var _on_shoulder := false # a coronha está no ombro nesta pose
var _stance: PoseOverlay
var _stance_w := 1.0
var r_pole: Node3D
var l_pole: Node3D
var grenade_hand: Node3D ## alvo do punho esquerdo no arremesso
var grenade: Node3D ## o modelo, preso na palma esquerda
var _left_grip := "support"

var weapon := "rifle"
var state := "aim"
var move_local := Vector2.ZERO  ## direção de movimento no espaço do rig (x=direita, y=frente)
var move_speed := 0.0
var recoil := 0.0
var pump := 0.0 # bombeada depois do tiro, de 0 a 1 (quem preenche é o Player)
var reload_step := "" # passo da recarga (veja Reloader) e quanto dele já passou
var reload_t := 0.0
var throw_progress := 0.0
var _throw_w := 0.0 # 0 = mão esquerda na arma, 1 = na granada (passa de uma à outra sem saltar)
var _left_reach: Node3D # alvo do punho esquerdo: na arma, na granada ou no caminho

var _cur_anim := ""
var _pose_pos := Vector3.ZERO
var _pose_rot := Vector3.ZERO
var _slide_w := 0.0
var _ik_w := 1.0
var _chest := -1
var _reload_t := 0.0

## Roda entre o deslizar e o IK dos braços.
class ShoulderFollow extends SkeletonModifier3D:
	var follow: Callable
	func _process_modification_with_delta(_delta: float) -> void:
		follow.call()

func _ready() -> void:
	var prof: Dictionary = PROFILES[profile]
	model = model_override if model_override != null else (load(prof["model"]) as PackedScene).instantiate()
	add_child(model)
	model.rotation_degrees.y = 180.0 # o modelo olha para +Z; o rig olha para -Z
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	if prof["library"]:
		if anim.has_animation_library(MIXAMO_LIB):
			anim.remove_animation_library(MIXAMO_LIB)
		anim.add_animation_library(MIXAMO_LIB, _get_mixamo_library())
	for n in LOOPED_ANIMS:
		if anim.has_animation(_an(n)):
			anim.get_animation(_an(n)).loop_mode = Animation.LOOP_LINEAR
	_chest = skel.find_bone(_bone("chest"))
	if model_override == null and prof["tint"] != Color.WHITE:
		_tint(prof["tint"])

	# Arma (pivot = ponto da empunhadura, -Z = cano)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	add_child(gun_pivot)
	for k in Weapons.TABLE:
		var w: Dictionary = Weapons.TABLE[k]
		var g: Node3D = load(w["model"]).instantiate()
		Weapons.darken(g)
		var fix := Transform3D(Basis.from_euler(w["fix_rot"] * (PI / 180.0)), w["fix_pos"])
		g.transform = fix
		var box := fix * _local_aabb(g)
		var s: float = w["length"] / box.size.x
		var holder := Node3D.new()
		holder.name = k
		holder.rotation_degrees.y = 90.0 # +X do modelo vira -Z
		holder.scale = Vector3.ONE * s
		holder.add_child(g)
		gun_pivot.add_child(holder)
		gun_models[k] = {"node": holder, "front": box.end.x * s, "back": -box.position.x * s, "top": box.end.y * s, "muzzle_y": w["muzzle_y"] * s, "butt": _butt_of(holder)}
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
	add_child(grenade_hand)
	_left_reach = Node3D.new()
	add_child(_left_reach)
	var palm := BoneAttachment3D.new()
	skel.add_child(palm)
	palm.bone_name = _bone("hand_l")
	grenade = load("res://assets/models/grenade.glb").instantiate()
	var gb := _local_aabb(grenade)
	var unit: float = 1.0 / skel.global_transform.basis.get_scale().x # o esqueleto tem escala própria
	grenade.scale *= GRENADE_SIZE / (maxf(gb.size.x, maxf(gb.size.y, gb.size.z)) * grenade.scale.x) * unit
	grenade.position = GRENADE_IN_PALM * unit - grenade.basis * gb.get_center()
	grenade.visible = false
	palm.add_child(grenade)

	# Modificadores, nesta ordem: postura de tiro, deslizar, arma no ombro, IK dos braços e as mãos.
	_stance = PoseOverlay.new()
	_stance.rig = self
	_stance.entries = [[_bone("spine1"), Vector3(0, -BLADE_DEG, 0)], [_bone("head"), Vector3(0, BLADE_DEG, 0)],
		[_bone("shoulder_l"), Vector3(0, -REACH_DEG, 0)]]
	_stance.feet = []
	skel.add_child(_stance)
	overlay = PoseOverlay.new()
	overlay.rig = self
	overlay.entries = _slide_entries()
	overlay.drop = 0.62
	overlay.drop_bone = prof["drop_bone"]
	overlay.feet = []
	for f in prof["feet"]:
		overlay.feet.append([_bone(f[0]), _bone(f[1])])
	skel.add_child(overlay)
	var follow := ShoulderFollow.new()
	follow.follow = _follow_shoulder.bind(skel.find_bone(_bone("upper_arm_r")))
	skel.add_child(follow)
	ik = TwoBoneIK3D.new()
	skel.add_child(ik)
	ik.setting_count = 2
	ik.set_root_bone_name(0, _bone("upper_arm_r"))
	ik.set_middle_bone_name(0, _bone("lower_arm_r"))
	ik.set_end_bone_name(0, _bone("hand_r"))
	ik.set_target_node(0, ik.get_path_to(r_target))
	ik.set_pole_node(0, ik.get_path_to(r_pole))
	ik.set_root_bone_name(1, _bone("upper_arm_l"))
	ik.set_middle_bone_name(1, _bone("lower_arm_l"))
	ik.set_end_bone_name(1, _bone("hand_l"))
	ik.set_target_node(1, ik.get_path_to(_left_reach))
	ik.set_pole_node(1, ik.get_path_to(l_pole))

	hand_grip = HandGrip.new()
	skel.add_child(hand_grip)
	hand_grip.targets = [r_target, l_target]
	hand_grip.gun = gun_pivot
	hand_grip.prefix = _bone("hand_r").trim_suffix("RightHand")

	var arm := skel.find_bone(_bone("upper_arm_r"))
	_read_shoulder(arm)
	skel.skeleton_updated.connect(_read_shoulder.bind(arm))
	set_weapon(weapon)
	_pose_rot = POSES[_hold()]["aim"]["rot"]

## O ombro já com a postura de tiro e o deslizar (só dá para ler depois dos modificadores).
func _read_shoulder(arm: int) -> void:
	_shoulder = global_transform.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(arm).origin)

## Ponta de trás da arma (espaço do gun_pivot): o meio dos vértices mais para trás.
static func _butt_of(holder: Node3D) -> Vector3:
	var points := PackedVector3Array()
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = (mi as Node3D).transform
		var n: Node = mi.get_parent()
		while n != holder:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		for v in (mi as MeshInstance3D).mesh.get_faces():
			points.append(holder.transform * (t * v))
	var end := -INF
	for v in points:
		end = maxf(end, v.z)
	var sum := Vector3.ZERO
	var count := 0
	for v in points:
		if v.z >= end - 0.02:
			sum += v
			count += 1
	return sum / count

## Clareia o material do modelo (multiplica a cor da textura e dá um brilho próprio pequeno).
func _tint(c: Color) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var nm: StandardMaterial3D = mat.duplicate()
				nm.albedo_color = c
				nm.emission_enabled = true
				nm.emission = Color(0.3, 0.45, 1.0)
				nm.emission_texture = nm.albedo_texture
				nm.emission_energy_multiplier = TINT_EMISSION
				m.set_surface_override_material(i, nm)

func _an(n: String) -> String:
	return PROFILES[profile]["anim_prefix"] + n

## Nome do osso (do perfil) para uma chave como "chest" ou "hand_r".
func _bone(key: String) -> String:
	return PROFILES[profile]["bones"][key]

## Lista de pose de deslizar com os nomes de osso do perfil.
func _slide_entries() -> Array:
	var out: Array = []
	for e in SLIDE_POSES[profile]:
		out.append([_bone(e[0]), e[1]])
	return out

## Biblioteca de animações do soldado do Mixamo: carregada uma vez e compartilhada.
static func _get_mixamo_library() -> AnimationLibrary:
	if _mixamo_library != null:
		return _mixamo_library
	_mixamo_library = AnimationLibrary.new()
	for game_name in MIXAMO_ANIMS:
		var sc := (load(MIXAMO_ANIM_DIR + MIXAMO_ANIMS[game_name] + ".fbx") as PackedScene).instantiate()
		var src := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := src.get_animation(MIXAMO_CLIP).duplicate() as Animation
		sc.free()
		_mixamo_library.add_animation(game_name, a)
	return _mixamo_library

func set_weapon(w: String) -> void:
	weapon = w
	for k in gun_models:
		gun_models[k]["node"].visible = (k == w)
	var info: Dictionary = gun_models[w]
	muzzle.position = Vector3(0, info["muzzle_y"], -info["front"])
	var hands: Dictionary = Weapons.TABLE[w]["hands"]
	var support: String = "cup" if _hold() == "pistol" else Weapons.TABLE[w].get("support_grip", "support")
	_place_hand(0, r_target, "trigger", hands["right"], Weapons.TABLE[w]["grip_tilt"])
	_place_hand(1, l_target, support, hands["left"], 0.0)
	_left_grip = support
	hand_grip.trigger = hands["trigger"]

## Põe o alvo do punho e o giro da mão para o ponto "center" da pegada cair no ponto `at` da arma.
func _place_hand(i: int, target: Node3D, grip: String, at: Vector3, tilt: float) -> void:
	var g: Dictionary = GRIPS[grip]
	var z: Vector3 = (g["palm"] as Vector3).normalized()
	var y: Vector3 = (g["fingers"] as Vector3).rotated(Vector3.RIGHT, -deg_to_rad(tilt))
	y = (y - z * y.dot(z)).normalized()
	var turn := Basis(y.cross(z), y, z)
	target.transform = Transform3D(turn, at - turn * (g["center"] as Vector3))
	hand_grip.curls[i] = g["curls"]
	hand_grip.thumbs[i] = g["thumb"]
	hand_grip.twist_centers[i] = deg_to_rad(g["twist"])

## Jeito de segurar da arma atual ("rifle" ou "pistol").
func _hold() -> String:
	return Weapons.TABLE[weapon]["hold"]

## Ponto da mão (Weapons.TABLE "hands") no espaço do soldado, na pose deste quadro.
func hand_point(point: String) -> Vector3:
	return gun_pivot.transform * (Weapons.TABLE[weapon]["hands"][point] as Vector3)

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
	_square_up(delta)

	_place_gun(delta)

	# polos dos cotovelos (pra fora e pra baixo)
	var chest := chest_local()
	r_pole.position = Vector3(0.7, chest.y - 0.5, 0.25)
	l_pole.position = Vector3(-0.7, chest.y - 0.5, 0.25)
	if _hold() == "pistol" and state == "aim":
		r_pole.position = Vector3(0.6, chest.y - 0.6, 0.0)
		l_pole.position = Vector3(-0.6, chest.y - 0.6, 0.0)
	if state == "reload" and _hold() == "rifle": # recarregando, o cotovelo de apoio aponta para baixo
		l_pole.position = Vector3(-0.45, chest.y - 0.95, 0.15)
	r_pole.position += SLIDE_CHEST_OFFSET * _slide_w # deslizando, os cotovelos descem com o corpo
	l_pole.position += SLIDE_CHEST_OFFSET * _slide_w

	# --- IK ---
	var want_ik := 0.0 if state == "dead" else 1.0
	_ik_w = move_toward(_ik_w, want_ik, delta * 4.0)
	ik.influence = _ik_w
	ik.active = _ik_w > 0.001
	gun_pivot.visible = state != "dead" or _ik_w > 0.5
	hand_grip.weights[0] = _ik_w
	hand_grip.weights[1] = _ik_w
	var left: Dictionary = GRIPS["grenade" if state == "throw" else _left_grip] # a esquerda solta a arma para a granada
	hand_grip.curls[1] = left["curls"]
	hand_grip.thumbs[1] = left["thumb"]

	# --- arremesso de granada: mão esquerda vai de trás da cabeça para frente ---
	var throwing := state == "throw"
	if throwing:
		var t: float = clamp((throw_progress - 0.2) / 0.25, 0.0, 1.0) # antes disso a mão está indo pegar
		var e := t * t * (3.0 - 2.0 * t)
		var back := Vector3(-0.32, chest.y + 0.38, 0.28)
		var front := Vector3(-0.12, chest.y + 0.22, -0.62)
		grenade_hand.position = back.lerp(front, e) if throw_progress < 0.45 else front.lerp(Vector3(-0.25, chest.y - 0.25, -0.2), clamp((throw_progress - 0.45) / 0.55, 0.0, 1.0))
	_throw_w = move_toward(_throw_w, 1.0 if throwing else 0.0, delta * THROW_BLEND)
	_aim_left_hand()
	hand_grip.turns[1] = 1.0 - _throw_w # fora da arma a mão segue o antebraço
	grenade.visible = throwing and throw_progress < 0.44 and _throw_w > 0.5

## A mão esquerda vai para a arma, para a granada ou está no caminho. O caminho contorna o ombro por
## fora: em linha reta ela passaria dentro dele e o cotovelo viraria num estalo.
func _aim_left_hand() -> void:
	var on_gun: Vector3 = (gun_pivot.transform * l_target.transform).origin
	if _throw_w <= 0.0:
		_left_reach.position = on_gun
		return
	var s := smoothstep(0.0, 1.0, _throw_w)
	var shoulder := _bone_at("upper_arm_l").origin
	var side := shoulder + THROW_SIDE
	var on_path: Vector3 = on_gun.lerp(side, s).lerp(side.lerp(grenade_hand.position, s), s)
	_left_reach.position = shoulder + (on_path - shoulder).limit_length(THROW_REACH)

## O ombro deste quadro (já com a postura e o deslizar): a arma encostada nele vai junto. Sem isto
## ela fica um quadro atrás e a mão escapa enquanto o corpo desce.
func _follow_shoulder(arm: int) -> void:
	var before := _shoulder
	_read_shoulder(arm)
	if _on_shoulder:
		gun_pivot.position += _shoulder - before
	_aim_left_hand()

## Onde a arma fica neste quadro. Mirando, recarregando e deslizando a coronha vai no ombro;
## nas outras poses (e na pistola) a posição é a partir do peito.
func _place_gun(delta: float) -> void:
	var key := state
	if key == "dead":
		key = "aim"
	var poses: Dictionary = POSES[_hold()]
	var pose: Dictionary = poses.get(key, poses["aim"])
	var turns: Dictionary = Weapons.TABLE[weapon].get("pose_rot", {}) # ajuste do giro da arma numa pose
	var tr: Vector3 = (pose["rot"] as Vector3) + (turns.get(key, Vector3.ZERO) as Vector3)
	if state == "reload":
		_reload_t += delta
		tr += Vector3(sin(_reload_t * 9.0) * 6.0, 0, 0)
	else:
		_reload_t = 0.0
	var k: float = 1.0 - exp(-delta * 14.0)
	_pose_rot = _pose_rot.lerp(tr, k)
	recoil = move_toward(recoil, 0.0, delta * 1.2)
	recoil = lerp(recoil, 0.0, 1.0 - exp(-delta * 18.0))

	var shouldered: bool = pose.get("shoulder", false) and Weapons.TABLE[weapon]["stock"]
	_on_shoulder = shouldered
	var rot := _pose_rot + Vector3(recoil * 40.0, 0, 0)
	var turn := Basis.from_euler(rot * (PI / 180.0), EULER_ORDER_YXZ)
	var at: Vector3
	if shouldered:
		at = _shoulder + SHOULDER_POCKET + (pose.get("pocket", Vector3.ZERO) as Vector3) - turn * (gun_models[weapon]["butt"] as Vector3)
	else:
		var chest := chest_local()
		at = Vector3(0, chest.y, chest.z * 0.5) + (pose.get("pos", SHOULDERLESS) as Vector3) + SLIDE_CHEST_OFFSET * _slide_w
	# suavizar só a distância até o ombro: a troca de pose é suave e a arma não fica para trás
	# quando o ombro anda rápido (ao deslizar)
	var extra: Dictionary = Weapons.TABLE[weapon].get("pose_offsets", {}) # ajuste da arma numa pose
	var rel: Vector3 = at + Weapons.TABLE[weapon]["offset"] + (extra.get(key, Vector3.ZERO) as Vector3) - _shoulder
	_pose_pos = rel if not _placed else _pose_pos.lerp(rel, k)
	_placed = true
	var kick := recoil * (KICK_SHOULDERED if shouldered else KICK_FREE)
	gun_pivot.transform = Transform3D(turn, _shoulder + _pose_pos + turn.z * kick)

## Postura de tiro: andando de lado a animação gira o tronco; aqui o tronco volta a encarar o alvo
## (de lado só o quanto a pegada pede) e a cabeça olha para a frente.
func _square_up(delta: float) -> void:
	var aiming := state == "aim" or state == "reload"
	_stance_w = move_toward(_stance_w, 1.0 if aiming else 0.0, delta * 6.0)
	_stance.weight = _stance_w
	_stance.active = _stance_w > 0.001
	var rifle := _hold() == "rifle"
	var blade := BLADE_DEG if rifle else 0.0
	var line := _bone_at("upper_arm_r").origin - _bone_at("upper_arm_l").origin
	var turn := -blade - rad_to_deg(atan2(-line.z, line.x))
	var look := _bone_at("head").basis.z
	_stance.entries[0][1] = Vector3(0, turn, 0)
	_stance.entries[1][1] = Vector3(0, -rad_to_deg(atan2(-look.x, -look.z)) - turn, 0)
	_stance.entries[2][1] = Vector3(0, -REACH_DEG if rifle else 0.0, 0)

## Osso na pose só da animação (antes dos ajustes), no espaço do soldado.
func _bone_at(key: String) -> Transform3D:
	var bone := skel.find_bone(_bone(key))
	return global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_pose(bone)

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
