class_name SoldierRig
extends Node3D
## Visual do soldado: modelo + animações + arma na mão (IK nos dois braços).
## Frente do rig = -Z. Estados: "aim" (mirando), "sprint" (arma pra cima),
## "slide" (deslizando), "reload", "throw" e "dead".

## Qual soldado o jogo usa. Para ter outro soldado: acrescentar um perfil em PROFILES e em SLIDE_POSES e trocar esta constante.
const SOLDIER_PROFILE := "mixamo"
## Nomes de osso e de animação de cada soldado. O resto do código só usa as chaves (hips, chest, upper_arm_r...).
const PROFILES := {
	"mixamo": {
		"model": "res://assets/models/soldier2/soldado.glb", "anim_prefix": "m/", "library": true,
		"drop_bone": "mixamorig_Hips", "tint": Color(0.14, 0.2, 0.42), # uniforme azul-marinho escuro (pedido do usuário)
		"bones": {"hips": "mixamorig_Hips", "spine0": "mixamorig_Spine", "spine1": "mixamorig_Spine1", "chest": "mixamorig_Spine2", "head": "mixamorig_Head",
			"upper_arm_r": "mixamorig_RightArm", "lower_arm_r": "mixamorig_RightForeArm", "hand_r": "mixamorig_RightHand",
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
## Armas de verdade (modelos do usuário). Convenção interna: depois de "fix" o cano aponta para +X.
## fix_rot (graus) / fix_pos (unidades do modelo): giro e deslocamento que levam o cano para +X e a
## empunhadura para a origem. muzzle_y: altura do cano no modelo já ajustado (antes de escalar).
## hide: nós soltos do modelo (pentes e munição no chão do Sketchfab) que não entram no jogo.
## support: onde a mão esquerda segura, como fração da distância da empunhadura até a boca.
const GUNS := {
	"uzi": {"path": "res://assets/models/guns/uzi.glb", "length": 0.47, "fix_rot": Vector3(0, 90, 0), "fix_pos": Vector3(2.7, 0, 0), "muzzle_y": 2.36,
		"hide": ["minebea_pm_9_001", "minebea_pm_9_002", "minebea_pm_9_003"], "support": 0.62},
	"rifle": {"path": "res://assets/models/guns/m4a1.glb", "length": 0.84, "fix_rot": Vector3(0, 90, 0), "fix_pos": Vector3(0.35, 0, 0), "muzzle_y": 0.64,
		"hide": ["ammo", "mag_20rnd"], "support": 0.48},
	"shotgun": {"path": "res://assets/models/guns/r870/shotgun_r870.obj", "length": 1.06, "fix_rot": Vector3(0, -90, 0), "fix_pos": Vector3(1.7, 0, 0), "muzzle_y": 0.64,
		"support": 0.45, "textures": {"albedo": "R870_BaseColor", "normal": "R870_Normal_opengl", "roughness": "R870_Roughness", "metallic": "R870_Metallic"}},
	"sniper": {"path": "res://assets/models/guns/sniper.glb", "length": 1.18, "fix_rot": Vector3(0, -90, 0), "fix_pos": Vector3(2.1, 0, 0), "muzzle_y": 1.146,
		"hide": ["Object_5"], "support": 0.42},
}
## Qual conjunto de poses cada arma usa: "long" (duas mãos, coronha no ombro) ou "compact" (metralhadora de mão).
const POSE_OF := {"uzi": "compact", "rifle": "long", "shotgun": "long", "sniper": "long"}

## Poses da arma relativas ao peito (pos em metros, rot em graus: x=pitch(+ cano pra cima), y=yaw(+ esquerda), z=roll)
const POSES := {
	"long": {
		"aim": {"pos": Vector3(0.16, 0.06, -0.32), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.12, -0.02, -0.26), "rot": Vector3(62, 28, -25)},
		"slide": {"pos": Vector3(0.14, 0.04, -0.34), "rot": Vector3(22, 10, -15)},
		"reload": {"pos": Vector3(0.10, -0.05, -0.30), "rot": Vector3(-25, 15, -35)},
		"throw": {"pos": Vector3(0.12, -0.12, -0.20), "rot": Vector3(-35, 25, -20)},
	},
	"compact": {
		"aim": {"pos": Vector3(0.10, 0.10, -0.42), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.10, 0.04, -0.24), "rot": Vector3(72, 14, -14)},
		"slide": {"pos": Vector3(0.08, 0.08, -0.38), "rot": Vector3(18, 0, 0)},
		"reload": {"pos": Vector3(0.06, -0.02, -0.34), "rot": Vector3(-22, 20, -38)},
		"throw": {"pos": Vector3(0.10, -0.10, -0.22), "rot": Vector3(-42, 22, -12)},
	},
}

## Pose de agachar (mesmo esquema da pose de deslizar): um joelho quase no chão, tronco
## inclinado para a frente e cabeça erguida olhando na direção da mira.
const CROUCH_POSES := {
	"mixamo": [
		["hips", Vector3(14, 0, 0)],
		["spine0", Vector3(4, 0, 0)],
		["spine1", Vector3(-3, 0, 0)],
		["chest", Vector3(-8, 0, 0)],
		["head", Vector3(-9, 0, 0)],
		["upper_leg_r", Vector3(78, 0, 4)],
		["lower_leg_r", Vector3(-118, 0, 0)],
		["upper_leg_l", Vector3(70, 0, -12)],
		["lower_leg_l", Vector3(-112, 0, 0)],
	],
}
const CROUCH_DROP := 0.56 # quanto o quadril desce agachado (metros)
const CROUCH_CHEST_OFFSET := Vector3(0, -0.52, 0.05) # a arma desce junto com o peito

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
var crouch_overlay: PoseOverlay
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
var crouching := false
## No ar (pulo): as pernas dobram um pouco.
var airborne := false
## Granada escolhida: fica na mão esquerda, pronta, mesmo antes de arremessar.
var grenade_ready := false
var move_local := Vector2.ZERO  ## direção de movimento no espaço do rig (x=direita, y=frente)
var move_speed := 0.0
var aim_pitch := 0.0
var recoil := 0.0
var throw_progress := 0.0
var _left_on_grenade := false

var _cur_anim := ""
var _pose_pos := Vector3.ZERO
var _pose_rot := Vector3.ZERO
var _slide_w := 0.0
var _crouch_w := 0.0
var _crouch_body_w := 0.0
var _ik_w := 1.0
var _chest := -1
var _reload_t := 0.0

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
	for k in GUNS:
		var g: Node3D = _load_gun(GUNS[k])
		var fix := Transform3D(Basis.from_euler(GUNS[k]["fix_rot"] * (PI / 180.0)), GUNS[k]["fix_pos"])
		g.transform = fix
		var box := fix * _local_aabb(g)
		var s: float = GUNS[k]["length"] / box.size.x
		var holder := Node3D.new()
		holder.name = k
		holder.rotation_degrees.y = 90.0 # +X do modelo vira -Z
		holder.scale = Vector3.ONE * s
		holder.add_child(g)
		gun_pivot.add_child(holder)
		gun_models[k] = {"node": holder, "front": box.end.x * s, "back": -box.position.x * s, "top": box.end.y * s, "muzzle_y": GUNS[k]["muzzle_y"] * s}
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
	overlay.entries = _slide_entries()
	overlay.drop = 0.62
	overlay.drop_bone = prof["drop_bone"]
	overlay.feet = []
	for f in prof["feet"]:
		overlay.feet.append([_bone(f[0]), _bone(f[1])])
	skel.add_child(overlay)
	crouch_overlay = PoseOverlay.new()
	crouch_overlay.rig = self
	crouch_overlay.entries = _pose_entries(CROUCH_POSES[profile])
	crouch_overlay.drop = CROUCH_DROP
	crouch_overlay.drop_bone = prof["drop_bone"]
	crouch_overlay.feet = overlay.feet.duplicate()
	skel.add_child(crouch_overlay)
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
	ik.set_target_node(1, ik.get_path_to(l_target))
	ik.set_pole_node(1, ik.get_path_to(l_pole))

	set_weapon(weapon)
	var p: Dictionary = poses_of(weapon)["aim"]
	_pose_pos = p["pos"]
	_pose_rot = p["rot"]

## Carrega o modelo de uma arma. Aceita cena (.glb/.fbx) e malha solta (.obj),
## e tira os pedaços soltos que vieram no arquivo (pentes e munição no chão).
static func _load_gun(info: Dictionary) -> Node3D:
	var res := load(info["path"])
	var g: Node3D
	if res is Mesh:
		g = MeshInstance3D.new()
		(g as MeshInstance3D).mesh = res
	else:
		g = (res as PackedScene).instantiate() as Node3D
		for loose_name in info.get("hide", []):
			for loose in g.find_children(loose_name, "Node3D", true, false):
				loose.get_parent().remove_child(loose)
				loose.queue_free()
	var mat := _gun_material(info)
	if mat != null:
		for mi in ([g] if g is MeshInstance3D else g.find_children("*", "MeshInstance3D", true, false)):
			(mi as MeshInstance3D).material_override = mat
	return g

## Material das armas que vieram só com as texturas soltas (o .obj não traz material).
static func _gun_material(info: Dictionary) -> StandardMaterial3D:
	var textures: Dictionary = info.get("textures", {})
	if textures.is_empty():
		return null
	var dir: String = String(info["path"]).get_base_dir()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir.path_join(textures["albedo"] + ".png"))
	m.normal_enabled = true
	m.normal_texture = load(dir.path_join(textures["normal"] + ".png"))
	m.roughness_texture = load(dir.path_join(textures["roughness"] + ".png"))
	m.metallic = 1.0
	m.metallic_texture = load(dir.path_join(textures["metallic"] + ".png"))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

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
	return _pose_entries(SLIDE_POSES[profile])

## Troca as chaves de osso ("chest", "hand_r"...) pelos nomes de osso do perfil.
func _pose_entries(rows: Array) -> Array:
	var out: Array = []
	for e in rows:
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

## Conjunto de poses da arma (ver POSE_OF e POSES).
static func poses_of(w: String) -> Dictionary:
	return POSES[POSE_OF.get(w, "long")]

func set_weapon(w: String) -> void:
	weapon = w
	for k in gun_models:
		gun_models[k]["node"].visible = (k == w)
	var info: Dictionary = gun_models[w]
	muzzle.position = Vector3(0, info["muzzle_y"], -info["front"])
	r_target.position = Vector3(0.0, -0.035, 0.07)
	# mão esquerda apoiando o cano/guarda-mão, na fração "support" do comprimento à frente
	l_target.position = Vector3(-0.02, -0.05, -info["front"] * float(GUNS[w].get("support", 0.48)))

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

	# --- agachar (peso da pose). No ar as pernas dobram meio caminho, mas o quadril não desce. ---
	var cw := 1.0 if (crouching and state != "slide" and state != "sprint" and state != "dead") else 0.0
	_crouch_body_w = move_toward(_crouch_body_w, cw, delta * 7.0) * (1.0 - _slide_w)
	if airborne and state != "dead":
		cw = maxf(cw, 0.5)
	_crouch_w = move_toward(_crouch_w, cw, delta * (12.0 if airborne else 7.0)) * (1.0 - _slide_w)
	crouch_overlay.weight = _crouch_w
	crouch_overlay.drop_factor = _crouch_body_w / maxf(_crouch_w, 0.001)
	crouch_overlay.active = _crouch_w > 0.001

	# --- pose da arma ---
	var key := state
	if key == "dead":
		key = "aim"
	var set_poses := poses_of(weapon)
	var target: Dictionary = set_poses.get(key, set_poses["aim"])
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
	var pos := base + _pose_pos + Vector3(0, 0, recoil * 0.35) + SLIDE_CHEST_OFFSET * _slide_w + CROUCH_CHEST_OFFSET * _crouch_body_w
	var rot := _pose_rot + Vector3(recoil * 40.0 + aim_pitch, 0, 0)
	gun_pivot.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)), EULER_ORDER_YXZ), pos)

	# polos dos cotovelos (pra fora e pra baixo)
	r_pole.position = Vector3(0.7, chest.y - 0.5, 0.25)
	l_pole.position = Vector3(-0.7, chest.y - 0.5, 0.25)
	if POSE_OF.get(weapon, "long") == "compact" and state == "aim":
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
	var holding := throwing or (grenade_ready and state != "dead")
	if not throwing and holding:
		# granada escolhida, ainda na mão, junto ao peito
		grenade_hand.position = Vector3(-0.3, chest.y + 0.02, -0.18)
		grenade_hand.visible = true
	elif throwing:
		var t: float = clamp(throw_progress / 0.45, 0.0, 1.0)
		var e := t * t * (3.0 - 2.0 * t)
		var back := Vector3(-0.32, chest.y + 0.38, 0.28)
		var front := Vector3(-0.12, chest.y + 0.22, -0.62)
		grenade_hand.position = back.lerp(front, e) if throw_progress < 0.45 else front.lerp(Vector3(-0.25, chest.y - 0.25, -0.2), clamp((throw_progress - 0.45) / 0.55, 0.0, 1.0))
		grenade_hand.visible = throw_progress < 0.44
	else:
		grenade_hand.visible = false
	var on_grenade := holding and grenade_hand.visible
	if on_grenade != _left_on_grenade:
		_left_on_grenade = on_grenade
		ik.set_target_node(1, ik.get_path_to(grenade_hand if on_grenade else l_target))

static func _local_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root) # modelo que é a própria malha (um .obj, por exemplo)
	for mi in meshes:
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
