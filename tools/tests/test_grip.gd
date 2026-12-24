extends "res://tools/tests/test_base.gd"
## Pegada de verdade nas 7 armas, em todos os estados e nas trocas entre eles: a mão chega na arma,
## vira a palma para ela e fecha os dedos; punho e cotovelo dobram como os de uma pessoa; o indicador
## vai no gatilho e a coronha no ombro; e a arma não atravessa o corpo (a pele, não só os ossos).
## Rodar com: --fixed-fps 60 (sem isso o resultado muda de uma rodada para outra).

const Body := preload("res://tools/tests/body_mesh.gd")

const STATES := ["aim", "sprint", "slide", "reload", "throw"]
const TRANSITIONS := [["aim", "slide"], ["slide", "aim"], ["aim", "sprint"], ["sprint", "slide"], ["sprint", "aim"],
	["aim", "reload"], ["reload", "aim"], ["aim", "throw"], ["throw", "aim"]]
const REACH := 0.02 # o punho chega onde deve
const PALM_TOUCH := 0.035 # a palma encosta na arma
const TIP_TOUCH := 0.05 # a ponta do dedo médio abraça a arma
const WRIST_LIMIT := 80.0 # graus entre o antebraço e a mão
const TWIST_LIMIT := 100.0 # graus de torção da mão no próprio punho (o resto é do antebraço)
const PALM_ALONG := 0.075 # do punho ao meio da palma, na direção dos dedos
const PALM_DEPTH := 0.025 # e para o lado de dentro da mão
const ON_TRIGGER := 0.025 # o indicador passa pelo gatilho
const MIDDLE_UNDER := 0.012 # o nó do dedo médio fica abaixo do gatilho (o médio não entra no guarda-mato)
const WEB_OVER := 0.03 # o nó do indicador não sobe mais que isso acima do gatilho (a mão fica no cabo)
const WEB_UNDER := 0.01 # a mão vai no alto do cabo: o nó do indicador não fica mais que isso abaixo do gatilho
const PINKY_GRIP := 0.06 # com a mão no alto, pode sobrar um pedaço do cabo abaixo do mindinho
## Onde a mão de apoio segura cada arma (z no espaço da arma, medido nos modelos: telha, bomba ou punho)
const HANDGUARD := {"rifle": [-0.40, -0.275], "ak": [-0.40, -0.275], "bullpup": [-0.36, -0.22],
	"bullpup_big": [-0.35, -0.29], "shotgun": [-0.39, -0.265], "shotgun_combat": [-0.52, -0.42]}
const TIP_PAST := -0.028 # até onde a ponta do indicador passa para o outro lado da arma
const THUMB_GAP := 0.022 # o polegar da mão de apoio encosta na arma
const HEAD_CHEEK := 0.07 # mirando, o rosto encosta na coronha mas não entra na arma
const STOCK_NEAR := 0.07 # a ponta da coronha fica no encaixe do ombro
## A bullpup grande é comprida atrás do cabo: mais perto do ombro que isso ela entra na cabeça e no colete.
const STOCK_NEAR_GUN := {"bullpup_big": 0.075}
const POCKET := Vector3(-0.02, 0.04, -0.07) # encaixe do ombro, a partir da junta do ombro direito
const CONTACT := 0.035 # só a soleira (os últimos cm da coronha) pode encostar no corpo
const ARM_CLEAR := 0.04 # do meio do osso até a arma: menos que isso, a arma está dentro do braço
const ELBOW_ABOVE := 0.02 # cotovelo não sobe acima do ombro
const SUPPORT_BEND := 15.0 # graus: o braço de apoio não fica travado reto
const PISTOL_BEND := 70.0 # graus: na pistola o braço vai estendido
const MAX_JUMP := 45.0 # graus que um osso do braço pode girar de um quadro para o outro
const HAND_STEP := 0.22 # o quanto a mão anda num quadro (13 m/s, um braço rápido)
const HAND_LATE := 0.035 # numa troca de pose a mão de apoio pode chegar um quadro depois da arma (m)
const SHOULDER_NEAR := 0.16 # a mão contorna o ombro, não passa por dentro
const PART_TOUCH := 0.05 # na hora do barulho da recarga a palma está na peça
const RELOAD_AT := {"sound:mag_out": "mag", "mag_in": "mag", "sound:bolt": "bolt", "shell": "port", "sound:pump": "left"}
const ARM_BONES := ["RightArm", "RightForeArm", "LeftArm", "LeftForeArm"]
const FIRE_WALKS := [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)] # para a frente e de lado
const PHASES := [0.0, 0.25, 0.5, 0.75] # momentos da respiração: com o braço quase reto, 1 cm muda o cotovelo

var rig: SoldierRig
var body: Body
var pose := {} # osso -> Transform3D no mundo, depois de todos os ajustes do esqueleto
var local := {} # osso -> giro local, para conferir se os dedos fecharam como a pegada pede

var _head := Vector3.ZERO
var _neck := Vector3.ZERO
var _spine := Vector3.ZERO
var _poses := [] # pose global de todos os ossos (para calcular a pele)
var _edges := {} # arma -> arestas no espaço da arma

## Regras com número: o ajuste fino (ferramenta) troca estas duas para medir quanto falta.
func _le(value: float, limit: float, _scale: float, msg: String) -> void:
	check(value <= limit, "%s (%.3f, até %.3f)" % [msg, value, limit])

func _ge(value: float, limit: float, _scale: float, msg: String) -> void:
	check(value >= limit, "%s (%.3f, mínimo %.3f)" % [msg, value, limit])

func _capture() -> void:
	_head = _bone_pos("Head")
	_neck = _bone_pos("Neck")
	_spine = _bone_pos("Spine1")
	_poses.clear()
	for i in rig.skel.get_bone_count():
		_poses.append(rig.skel.get_bone_global_pose(i))
	for side in ["Right", "Left"]:
		for b in ["Arm", "ForeArm", "Hand", "HandMiddle1", "HandMiddle2", "HandMiddle3", "HandMiddle4", "HandIndex1", "HandIndex2", "HandIndex3", "HandIndex4", "HandRing1", "HandRing2", "HandRing3", "HandPinky1", "HandPinky2", "HandPinky3", "HandThumb4"]:
			var i := rig.skel.find_bone("mixamorig_" + side + b)
			pose[side + b] = rig.skel.global_transform * _poses[i]
			local[side + b] = rig.skel.get_bone_pose_rotation(i)

func _setup() -> void:
	await process_frame
	rig = SoldierRig.new()
	get_root().add_child(rig)
	await process_frame
	rig.skel.skeleton_updated.connect(_capture)
	body = Body.new(rig.model, rig.skel)

func _initialize() -> void:
	await _setup()
	for k in Weapons.TABLE:
		await _run_gun(k, STATES)
		await _check_walking_fire(k)
		await _check_transitions(k)
		await _check_reload(k)
		await _check_walking_reload(k)
	finish()

func _step(n := 1) -> void:
	for i in n:
		rig.update_rig(1.0 / 60.0)
		await process_frame

## Entra no estado e põe a animação num momento marcado, para o resultado não depender do relógio.
func _settle(state: String, phase := 0.0) -> void:
	rig.state = state
	rig.move_speed = 7.0 if state == "sprint" else 0.0
	await _step(30)
	rig.anim.seek(phase * rig.anim.current_animation_length, true)
	await _step(30)

func _run_gun(k: String, states: Array) -> void:
	rig.set_weapon(k)
	for state in states:
		if state in ["aim", "slide", "reload"]: # parado respirando: conferir a volta inteira
			for i in range(1, PHASES.size()):
				await _settle(state, PHASES[i])
				_check_state(k, state)
		await _settle(state)
		if state == "throw":
			await _check_grenade(k)
		_check_state(k, state)
		if state == "reload": # a arma balança enquanto recarrega: conferir a volta inteira
			for i in 6:
				await _step(7)
				_check_elbows(k, state)
				_check_solid(k, state, _gun_triangles(k))
		if state == "sprint": # os braços mexem com a corrida: conferir a passada inteira
			for i in 6:
				await _step(7)
				_check_wrists(k, state)
				_check_elbows(k, state)
				if i % 2 == 0:
					_check_mesh(k, state)

func _check_state(k: String, state: String) -> void:
	var tris := _gun_triangles(k)
	if state != "throw":
		_check_hands(k, state, tris)
		_check_elbows(k, state)
	_check_solid(k, state, tris)

## A arma é sólida: não entra na cabeça, no tronco nem nos braços.
func _check_solid(k: String, state: String, tris: PackedVector3Array) -> void:
	_check_body(k, state, tris)
	_check_arms(k, state, tris)
	_check_mesh(k, state)

func _gun_triangles(k: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi in rig.gun_models[k]["node"].find_children("*", "MeshInstance3D", true, false):
		for v in (mi as MeshInstance3D).mesh.get_faces():
			out.append((mi as MeshInstance3D).global_transform * v)
	return out

## Arestas únicas da arma, no mundo.
func _gun_edges(k: String) -> PackedVector3Array:
	var t := rig.gun_pivot.global_transform
	if not _edges.has(k):
		var inv := t.affine_inverse()
		var seen := {}
		var list := PackedVector3Array()
		var tris := _gun_triangles(k)
		for i in range(0, tris.size(), 3):
			for e in 3:
				var a := inv * tris[i + e]
				var b := inv * tris[i + (e + 1) % 3]
				var key := [a.snapped(Vector3.ONE * 0.0005), b.snapped(Vector3.ONE * 0.0005)]
				if seen.has(key) or seen.has([key[1], key[0]]):
					continue
				seen[key] = true
				list.append(a)
				list.append(b)
		_edges[k] = list
	var out := PackedVector3Array()
	for p in _edges[k]:
		out.append(t * p)
	return out

## Quantas arestas da arma furam cada parte do corpo, fora os contatos que são normais.
func _check_mesh(k: String, state: String) -> void:
	var hands: Dictionary = Weapons.TABLE[k]["hands"]
	var butt_z: float = (rig.gun_models[k]["butt"] as Vector3).z
	var inv := rig.gun_pivot.global_transform.affine_inverse()
	var edges := _gun_edges(k)
	var parts := body.triangles(_poses, ["torso", "head", "armR", "armL", "foreR", "foreL"])
	for part in parts:
		var deep := 0
		for p in Body.crossings(edges, parts[part]):
			var z := (inv * p).z
			if part == "foreR": # o antebraço passa rente ao cabo, junto do punho
				if absf(z - (hands["right"] as Vector3).z) <= 0.06:
					continue
			elif part == "foreL":
				if absf(z - (hands["left"] as Vector3).z) <= 0.08:
					continue
			elif part != "head" and z >= butt_z - CONTACT: # soleira apoiada
				continue
			deep += 1
		_le(deep, 0, 8.0, "%s %s: arma atravessa %s (linhas dentro)" % [k, state, {"torso": "o tronco", "head": "a cabeça",
			"armR": "o braço direito", "armL": "o braço esquerdo", "foreR": "o antebraço direito", "foreL": "o antebraço esquerdo"}[part]])

## Andando e atirando: os braços não pulam, o punho não quebra e a arma não entra no corpo.
func _check_walking_fire(k: String) -> void:
	var w: Dictionary = Weapons.TABLE[k]
	for dir in FIRE_WALKS:
		rig.state = "aim"
		rig.move_speed = 5.0
		rig.move_local = dir
		var who := "%s andando %s e atirando" % [k, dir]
		var last := {}
		var jump := 0.0
		var bend := 0.0
		var chest := INF
		var cooldown := 0.0
		for frame in 90:
			cooldown -= 1.0 / 60.0
			if cooldown <= 0.0:
				cooldown += w["rate"]
				rig.recoil = minf(rig.recoil + w["recoil"], 1.0)
			await _step()
			if frame == 15:
				rig.anim.seek(0.0, true)
			if frame < 30:
				continue
			for b in ARM_BONES:
				var q := (pose[b] as Transform3D).basis.get_rotation_quaternion()
				if last.has(b):
					jump = maxf(jump, rad_to_deg((last[b] as Quaternion).angle_to(q)))
				last[b] = q
			for side in ["Right", "Left"]:
				bend = maxf(bend, _wrist(side))
			if frame % 12 == 0:
				var tris := _gun_triangles(k)
				for t in 5:
					chest = minf(chest, _distance(_spine.lerp(_neck, t / 5.0), tris))
			if frame % 15 == 0:
				_check_mesh(k, who)
		_le(jump, MAX_JUMP, 4.0, "%s: braço pula num quadro (graus)" % who)
		_le(bend, WRIST_LIMIT, 5.0, "%s: punho dobrado (graus)" % who)
		_ge(chest, 0.09, 0.01, "%s: arma fora do tronco (m do meio)" % who)
	rig.move_speed = 0.0
	rig.move_local = Vector2.ZERO

## Trocando de estado, as mãos não soltam a arma e a arma não passa pela cabeça.
func _check_transitions(k: String) -> void:
	for pair in TRANSITIONS:
		rig.throw_progress = 1.0 if pair[0] == "throw" else 0.0 # o arremesso termina assim no jogo
		await _settle(pair[0])
		rig.state = pair[1]
		rig.move_speed = 7.0 if pair[1] == "sprint" else 0.0
		var both: bool = pair[0] != "throw" and pair[1] != "throw"
		var miss_right := 0.0
		var miss_left := 0.0
		var head := INF
		var jump_left := 0.0
		var last_left: Vector3 = (pose["LeftHand"] as Transform3D).origin
		var jump_elbow := 0.0
		var near_shoulder := INF
		var last_elbow: Vector3 = (pose["LeftForeArm"] as Transform3D).origin
		for frame in 30:
			if pair[1] == "throw":
				rig.throw_progress = (frame + 1) / 30.0 # o arremesso dura meio segundo
			await _step()
			var elbow: Vector3 = (pose["LeftForeArm"] as Transform3D).origin
			jump_elbow = maxf(jump_elbow, elbow.distance_to(last_elbow))
			last_elbow = elbow
			near_shoulder = minf(near_shoulder, (pose["LeftHand"] as Transform3D).origin.distance_to((pose["LeftArm"] as Transform3D).origin))
			var left_now: Vector3 = (pose["LeftHand"] as Transform3D).origin
			jump_left = maxf(jump_left, left_now.distance_to(last_left))
			last_left = left_now
			miss_right = maxf(miss_right, (pose["RightHand"] as Transform3D).origin.distance_to(rig.r_target.global_position))
			if both:
				miss_left = maxf(miss_left, (pose["LeftHand"] as Transform3D).origin.distance_to(rig.l_target.global_position))
			if frame % 2 == 0:
				head = minf(head, _distance(_head + Vector3(0, 0.09, 0), _gun_triangles(k)))
		var who := "%s de %s para %s" % [k, pair[0], pair[1]]
		_le(miss_right, 0.03, 0.01, "%s: mão direita não solta a arma (m)" % who)
		_le(jump_left, HAND_STEP, 0.03, "%s: mão esquerda não se teletransporta (m num quadro)" % who)
		if both:
			_le(miss_left, HAND_LATE, 0.01, "%s: mão esquerda não solta a arma (m)" % who)
		_ge(head, HEAD_CHEEK, 0.01, "%s: arma não passa pela cabeça (m do centro)" % who)
		if not both:
			_le(jump_elbow, HAND_STEP, 0.03, "%s: cotovelo esquerdo não estala (m num quadro)" % who)
			_ge(near_shoulder, SHOULDER_NEAR, 0.02, "%s: mão não passa por dentro do ombro (m)" % who)
	rig.throw_progress = 0.0

## Andando, a arma que sai do ombro para recarregar não afunda no peito.
func _check_walking_reload(k: String) -> void:
	if not Weapons.TABLE[k].has("reload_pose"):
		return
	rig.set_weapon(k)
	var butt_z: float = (rig.gun_models[k]["butt"] as Vector3).z
	rig.state = "reload"
	rig.reload_step = "mag_in"
	rig.reload_t = 1.0
	for walk in [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]:
		rig.move_local = walk
		rig.move_speed = 3.6
		await _step(30)
		var deep := 0
		var miss := 0.0
		for j in 8:
			await _step(5)
			var inv := rig.gun_pivot.global_transform.affine_inverse()
			var inside := 0
			for p in Body.crossings(_gun_edges(k), body.triangles(_poses, ["torso"])["torso"]):
				if (inv * p).z < butt_z - CONTACT:
					inside += 1
			deep = maxi(deep, inside)
			miss = maxf(miss, (pose["RightHand"] as Transform3D).origin.distance_to(rig.r_target.global_position))
		_le(deep, 0, 8.0, "%s recarga andando %s: arma atravessa o tronco (linhas dentro)" % [k, walk])
		_le(miss, REACH, 0.008, "%s recarga andando %s: mão direita no cabo (m)" % [k, walk])
	rig.move_speed = 0.0
	rig.reload_step = ""

## A recarga inteira da arma vazia, quadro a quadro: a mão vai à peça certa, o punho e o cotovelo
## se comportam e nem a mão nem o antebraço entram no corpo ou na arma.
func _check_reload(k: String) -> void:
	rig.set_weapon(k)
	await _settle("aim")
	var hands: Dictionary = Weapons.TABLE[k]["hands"]
	var r := Reloader.new()
	r.start(Weapons.TABLE[k], 0, 100)
	rig.state = "reload"
	var worst := {} # "passo|medida" -> pior valor
	var last_hand: Vector3 = (pose["LeftHand"] as Transform3D).origin
	var last_elbow: Vector3 = (pose["LeftForeArm"] as Transform3D).origin
	var frame := 0
	while r.active():
		var events := r.tick(1.0 / 60.0)
		rig.reload_step = r.step()
		rig.reload_t = r.step_progress()
		await _step()
		frame += 1
		var step: String = r.step() if r.active() else "back"
		var hand: Transform3D = pose["LeftHand"]
		var elbow: Vector3 = (pose["LeftForeArm"] as Transform3D).origin
		var palm := hand.origin + hand.basis.y.normalized() * PALM_ALONG + hand.basis.z.normalized() * PALM_DEPTH
		_worst(worst, step, "mão anda num quadro (m)", hand.origin.distance_to(last_hand))
		_worst(worst, step, "cotovelo anda num quadro (m)", elbow.distance_to(last_elbow))
		_worst(worst, step, "punho dobrado (graus)", _wrist("Left"))
		_worst(worst, step, "mão torcida no punho (graus)", absf(_twist("Left")))
		last_hand = hand.origin
		last_elbow = elbow
		var tip: Vector3 = (pose["LeftHandMiddle4"] as Transform3D).origin
		var arm := PackedVector3Array([elbow, hand.origin, hand.origin, palm, palm, tip])
		var parts := body.triangles(_poses, ["torso", "head"])
		var inside := Body.crossings(arm, parts["torso"]).size() + Body.crossings(arm, parts["head"]).size()
		_worst(worst, step, "braço ou mão dentro do corpo (ossos furando)", inside)
		if frame % 3 == 0:
			var tris := _gun_triangles(k)
			var near := minf(_distance(elbow.lerp(hand.origin, 0.3), tris), _distance(elbow.lerp(hand.origin, 0.6), tris))
			_worst(worst, step, "antebraço dentro da arma (m que faltam)", maxf(0.0, 0.03 - near))
		for e in events:
			if RELOAD_AT.has(e):
				var part: Vector3 = rig.gun_pivot.global_transform * (hands[RELOAD_AT[e]] as Vector3)
				_worst(worst, e.trim_prefix("sound:"), "palma longe da peça (m)", palm.distance_to(part))
	rig.reload_step = ""
	rig.state = "aim"
	var limits := {"mão anda num quadro (m)": [HAND_STEP, 0.02], "cotovelo anda num quadro (m)": [HAND_STEP, 0.02],
		"punho dobrado (graus)": [WRIST_LIMIT, 5.0], "mão torcida no punho (graus)": [TWIST_LIMIT, 8.0],
		"braço ou mão dentro do corpo (ossos furando)": [0.0, 0.5], "antebraço dentro da arma (m que faltam)": [0.0, 0.005],
		"palma longe da peça (m)": [PART_TOUCH, 0.01]}
	for key in worst:
		var cut: PackedStringArray = (key as String).split("|")
		var rule: Array = limits[cut[1]]
		_le(worst[key], rule[0], rule[1], "%s recarga %s: %s" % [k, cut[0], cut[1]])

static func _worst(worst: Dictionary, step: String, what: String, value: float) -> void:
	var key := step + "|" + what
	worst[key] = maxf(worst.get(key, 0.0), value)

func _distance(p: Vector3, tris: PackedVector3Array) -> float:
	var best := INF
	for i in range(0, tris.size(), 3):
		best = minf(best, p.distance_to(_closest(p, tris[i], tris[i + 1], tris[i + 2])))
	return best

func _to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))

## Os ossos dos dedos estão dobrados como a pegada manda (e não só como a animação deixou).
func _curled_as_asked(side: String, grip: String) -> bool:
	var curls: Dictionary = SoldierRig.GRIPS[grip]["curls"]
	for finger in ["Index", "Middle"]:
		for j in 3:
			if side == "Right" and finger == "Index" and j == 0:
				continue # a base do indicador aponta para o gatilho
			var bone := "%sHand%s%d" % [side, finger, j + 1]
			var rest := rig.skel.get_bone_rest(rig.skel.find_bone("mixamorig_" + bone)).basis.get_rotation_quaternion()
			var want := rest * Quaternion(Vector3.RIGHT, deg_to_rad(curls[finger][j]))
			if rad_to_deg((local[bone] as Quaternion).angle_to(want)) > 2.0:
				return false
	return true

## Ponto do triângulo abc mais perto de p.
func _closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-12:
		n = n.normalized()
		var q := p - n * (p - a).dot(n)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return q
	var best := Geometry3D.get_closest_point_to_segment(p, a, b)
	for q2 in [Geometry3D.get_closest_point_to_segment(p, b, c), Geometry3D.get_closest_point_to_segment(p, c, a)]:
		if p.distance_to(q2) < p.distance_to(best):
			best = q2
	return best

func _curl(side: String, finger: String) -> float:
	var a: Vector3 = pose[side + finger + "2"].origin - pose[side + finger + "1"].origin
	var b: Vector3 = pose[side + finger + "3"].origin - pose[side + finger + "2"].origin
	return rad_to_deg(a.angle_to(b))

## Graus entre o antebraço e a mão.
func _wrist(side: String) -> float:
	var hand: Transform3D = pose[side + "Hand"]
	return rad_to_deg((hand.origin - (pose[side + "ForeArm"] as Transform3D).origin).angle_to(hand.basis.y))

## Graus que a mão está torcida sobre o próprio antebraço.
func _twist(side: String) -> float:
	var rest := rig.skel.get_bone_rest(rig.skel.find_bone("mixamorig_%sHand" % side))
	var delta: Quaternion = (local[side + "Hand"] as Quaternion) * rest.basis.get_rotation_quaternion().inverse()
	var along := Vector3(delta.x, delta.y, delta.z).dot(rest.origin.normalized())
	return rad_to_deg(wrapf(2.0 * atan2(along, delta.w), -PI, PI))

## Graus de dobra do cotovelo (0 = braço reto).
func _elbow(side: String) -> float:
	var shoulder: Vector3 = (pose[side + "Arm"] as Transform3D).origin
	var elbow: Vector3 = (pose[side + "ForeArm"] as Transform3D).origin
	return rad_to_deg((elbow - shoulder).angle_to((pose[side + "Hand"] as Transform3D).origin - elbow))

func _check_wrists(k: String, state: String) -> void:
	for side in ["Right", "Left"]:
		var who := "%s %s mão %s" % [k, state, "direita" if side == "Right" else "esquerda"]
		_le(_wrist(side), WRIST_LIMIT, 5.0, "%s: punho dobrado (graus)" % who)
		_le(absf(_twist(side)), TWIST_LIMIT, 8.0, "%s: mão torcida no punho (graus)" % who)

func _check_elbows(k: String, state: String) -> void:
	for side in ["Right", "Left"]:
		var high: float = (pose[side + "ForeArm"] as Transform3D).origin.y - (pose[side + "Arm"] as Transform3D).origin.y
		_le(high, ELBOW_ABOVE, 0.02, "%s %s: cotovelo %s abaixo do ombro (m acima)" % [k, state, "direito" if side == "Right" else "esquerdo"])
	if state == "aim":
		if Weapons.TABLE[k]["hold"] == "pistol":
			_le(_elbow("Right"), PISTOL_BEND, 5.0, "%s: braço da pistola estendido (graus de dobra)" % k)
		else:
			_ge(_elbow("Left"), SUPPORT_BEND, 4.0, "%s: braço de apoio sem travar (graus de dobra)" % k)

## Posição da ponta de trás da arma (mundo): o meio dos vértices mais para trás.
func _butt(tris: PackedVector3Array) -> Vector3:
	var inv := rig.gun_pivot.global_transform.affine_inverse()
	var end := -INF
	for v in tris:
		end = maxf(end, (inv * v).z)
	var sum := Vector3.ZERO
	var n := 0
	for v in tris:
		if (inv * v).z >= end - 0.02:
			sum += v
			n += 1
	return sum / n

## Ponto do espaço da arma (x positivo = lado direito da arma)
func _in_gun(bone: String) -> Vector3:
	return rig.gun_pivot.global_transform.affine_inverse() * (pose[bone] as Transform3D).origin

## O ponto mais baixo do cabo (espaço da arma): os vértices na altura da mão, abaixo do gatilho.
func _grip_bottom(k: String, tris: PackedVector3Array) -> float:
	var inv := rig.gun_pivot.global_transform.affine_inverse()
	var right: Vector3 = Weapons.TABLE[k]["hands"]["right"]
	var trigger: Vector3 = Weapons.TABLE[k]["hands"]["trigger"]
	var low := trigger.y
	for v in tris:
		var p := inv * v
		if p.z >= right.z - 0.01 and p.z <= right.z + 0.04:
			low = minf(low, p.y)
	return low

func _bone_pos(b: String) -> Vector3:
	return rig.skel.global_transform * rig.skel.get_bone_global_pose(rig.skel.find_bone("mixamorig_" + b)).origin

## Arremessando: a granada vai na palma da mão esquerda, com os dedos em volta, do começo ao fim.
func _check_grenade(k: String) -> void:
	for progress in [0.0, 0.2, 0.4]:
		rig.throw_progress = progress
		await _step(30)
		var who := "%s granada (%.1f)" % [k, progress]
		var hand: Transform3D = pose["LeftHand"]
		var along := hand.basis.y.normalized()
		var palm := hand.origin + along * 0.075 + hand.basis.z.normalized() * 0.045
		var box: AABB = SoldierRig.local_aabb(rig.grenade)
		var center: Vector3 = rig.grenade.global_transform * box.get_center()
		check(rig.grenade.is_visible_in_tree(), "%s: aparece na mão" % who)
		_le(center.distance_to(palm), 0.02, 0.01, "%s: na palma (m)" % who)
		var size: Vector3 = (rig.grenade.global_transform.basis * box.size).abs()
		_le(maxf(size.x, maxf(size.y, size.z)), 0.16, 0.02, "%s: cabe na mão (m)" % who)
		check(_curled_as_asked("Left", "grenade"), "%s: dedos na curva da granada" % who)
		_le(_wrist("Left"), WRIST_LIMIT, 5.0, "%s: punho dobrado (graus)" % who)
		_le(_wrist("Right"), WRIST_LIMIT, 5.0, "%s: punho da arma dobrado (graus)" % who)
	rig.throw_progress = 0.0

## A coronha não passa por dentro do braço (perto da mão o antebraço encosta na arma, é normal).
func _check_arms(k: String, state: String, tris: PackedVector3Array) -> void:
	for side in (["Right"] if state == "throw" else ["Right", "Left"]):
		var shoulder: Vector3 = (pose[side + "Arm"] as Transform3D).origin
		var elbow: Vector3 = (pose[side + "ForeArm"] as Transform3D).origin
		var hand: Vector3 = (pose[side + "Hand"] as Transform3D).origin
		var gap := INF
		for p in [shoulder.lerp(elbow, 0.5), shoulder.lerp(elbow, 0.75), elbow, elbow.lerp(hand, 0.25), elbow.lerp(hand, 0.5)]:
			gap = minf(gap, _distance(p, tris))
		_ge(gap, ARM_CLEAR, 0.008, "%s %s: arma fora do braço %s (m do osso)" % [k, state, "direito" if side == "Right" else "esquerdo"])

## A arma não atravessa a cabeça nem o tronco.
func _check_body(k: String, state: String, tris: PackedVector3Array) -> void:
	if state == "aim":
		_ge(_distance(_head + Vector3(0, 0.09, 0), tris), HEAD_CHEEK, 0.008, "%s: rosto encostado, não dentro da arma (m do centro da cabeça)" % k)
		if Weapons.TABLE[k]["stock"]:
			var pocket: Vector3 = (pose["RightArm"] as Transform3D).origin + POCKET
			_le(_butt(tris).distance_to(pocket), STOCK_NEAR_GUN.get(k, STOCK_NEAR), 0.015, "%s: coronha no encaixe do ombro (m)" % k)
		if k.begins_with("shotgun") and Weapons.TABLE[k]["stock"]:
			var top := -INF
			for v in tris:
				top = maxf(top, v.y)
			_ge(top, 1.45, 0.015, "%s: mirando na altura do olho (topo em m)" % k)
		return # o rosto apoia na coronha
	_ge(_distance(_head + Vector3(0, 0.09, 0), tris), 0.13, 0.012, "%s %s: arma fora da cabeça (m do centro)" % [k, state])
	var chest_gap := INF
	for t in 5:
		chest_gap = minf(chest_gap, _distance(_spine.lerp(_neck, t / 5.0), tris))
	_ge(chest_gap, 0.09, 0.01, "%s %s: arma fora do tronco (m do meio)" % [k, state])
	if state == "throw" and Weapons.TABLE[k]["hold"] == "rifle": # a coronha fica embaixo do braço
		var inv := rig.gun_pivot.global_transform.affine_inverse()
		var top := -INF
		for v in tris:
			if (inv * v).z > 0.05:
				top = maxf(top, v.y)
		_le(top - (pose["RightArm"] as Transform3D).origin.y, 0.0, 0.03, "%s arremesso: coronha abaixo do ombro (m acima)" % k)

func _check_hands(k: String, state: String, tris: PackedVector3Array) -> void:
	_check_wrists(k, state)
	var pistol: bool = Weapons.TABLE[k]["hold"] == "pistol"
	for side in ["Right", "Left"]:
		var target: Node3D = rig.r_target if side == "Right" else rig.l_target
		var hand: Transform3D = pose[side + "Hand"]
		var who := "%s %s mão %s" % [k, state, "direita" if side == "Right" else "esquerda"]
		_le(hand.origin.distance_to(target.global_position), REACH, 0.008, "%s: chega na arma (falta m)" % who)
		var along := hand.basis.y.normalized()
		var face := hand.basis.z.normalized()
		var want := target.global_transform.basis
		check(along.dot(want.y.normalized()) >= 0.95 and face.dot(want.z.normalized()) >= 0.95, "%s: virada como a pegada pede" % who)
		var palm := hand.origin + along * PALM_ALONG + face * PALM_DEPTH
		_le(_distance(palm, tris), PALM_TOUCH, 0.008, "%s: palma na arma (m)" % who)
		_ge(_curl(side, "HandMiddle"), 25.0, 5.0, "%s: dedos fechados (graus)" % who)
		var wrap: Vector3 = pose[side + "HandMiddle4"].origin - pose[side + "HandMiddle1"].origin
		_ge(wrap.dot(face), 0.02, 0.008, "%s: dedos fecham para o lado da palma (m)" % who)
		var support: String = "cup" if pistol else Weapons.TABLE[k].get("support_grip", "support")
		check(_curled_as_asked(side, "trigger" if side == "Right" else support), "%s: dedos na curva que a pegada pede" % who)
		if side == "Right":
			check(_curl(side, "HandIndex") < _curl(side, "HandMiddle"), "%s: indicador menos dobrado que o médio" % who)
		elif pistol: # as duas mãos lado a lado, a esquerda cobrindo o lado livre do cabo
			_le(absf(_in_gun("LeftHandMiddle1").y - _in_gun("RightHandMiddle1").y), 0.03, 0.008, "%s: na mesma altura da outra mão (m)" % who)
			_le((rig.gun_pivot.global_transform.affine_inverse() * palm).x, -0.005, 0.006, "%s: palma no lado esquerdo do cabo (x)" % who)
		if state == "aim" or state == "reload":
			if side == "Right":
				_check_trigger_hand(k, who, tris)
			var thumb := _in_gun(side + "HandThumb4").x
			_le(thumb, -0.015, 0.006, "%s: polegar do lado esquerdo da arma (x)" % who)
			if side == "Left":
				_ge(minf(_in_gun("LeftHandIndex4").x, _in_gun("LeftHandMiddle4").x), 0.015, 0.006, "%s: dedos saem do lado direito, sem entrar na arma (x)" % who)
				if not pistol:
					_le(_distance(pose["LeftHandThumb4"].origin, tris), THUMB_GAP, 0.008, "%s: polegar encostado (m)" % who)
					var z := (rig.gun_pivot.global_transform.affine_inverse() * palm).z
					_le(z, HANDGUARD[k][1], 0.015, "%s: mão na frente, na telha (z)" % who)
					_ge(z, HANDGUARD[k][0], 0.015, "%s: mão não passa da telha (z)" % who)
			_le(_distance(pose[side + "HandMiddle4"].origin, tris), 0.08 if pistol and side == "Left" else TIP_TOUCH, 0.01, "%s: os dedos abraçam a arma (ponta a m)" % who)

## A mão do gatilho: indicador no gatilho, os outros três abaixo do guarda-mato, mão alta no cabo.
func _check_trigger_hand(k: String, who: String, tris: PackedVector3Array) -> void:
	var trigger: Vector3 = Weapons.TABLE[k]["hands"]["trigger"]
	var at: Vector3 = rig.gun_pivot.global_transform * trigger
	var finger := minf(_to_segment(at, pose["RightHandIndex2"].origin, pose["RightHandIndex3"].origin),
		_to_segment(at, pose["RightHandIndex3"].origin, pose["RightHandIndex4"].origin))
	_le(finger, ON_TRIGGER, 0.006, "%s: indicador no gatilho (m)" % who)
	_ge(_in_gun("RightHandIndex4").x, TIP_PAST, 0.006, "%s: ponta do indicador não atravessa (x)" % who)
	_le(_in_gun("RightHandMiddle1").y - trigger.y, -MIDDLE_UNDER, 0.008, "%s: médio abaixo do gatilho (m)" % who)
	_le(_in_gun("RightHandIndex1").y - trigger.y, WEB_OVER, 0.008, "%s: mão no cabo, não em cima (m)" % who)
	_ge(_in_gun("RightHandIndex1").y - trigger.y, -WEB_UNDER, 0.008, "%s: mão no alto do cabo (m abaixo do gatilho)" % who)
	if not k.begins_with("shotgun"): # a espingarda é segurada pelo pescoço da coronha
		_le(_in_gun("RightHandPinky1").y - _grip_bottom(k, tris), PINKY_GRIP, 0.01, "%s: cabo sobrando abaixo do mindinho (m)" % who)
