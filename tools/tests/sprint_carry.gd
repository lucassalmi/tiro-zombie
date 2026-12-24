extends "res://tools/tests/test_grip.gd"
## Correndo com Shift a arma vai rente ao peito, e a troca mirar <-> Shift passa na frente do corpo: quadro a
## quadro, a 60 e a 30 q/s, parado, andando nas 8 direções e interrompida no meio. A boca volta para a mira no
## mesmo tempo de antes. A pegada de cada estado continua no test_grip.gd.
## Base dos test_sprint_carry_*.gd (um por arma, para rodarem juntos).
## Rodar com: --fixed-fps 60
## Argumentos (depois de "--"): nomes de armas (só elas) e "medir" (só mostra os números, não reprova nada),
## "cortes" (só a corrida interrompida), "60" ou "30" (só esses q/s),
## "completo" (as 8 direções e os cortes também a 30 q/s; uns 2 min por arma: rodar uma arma por vez).

const PARTS := ["torso", "head", "armR", "armL", "foreR", "foreL", "thighR", "thighL"]
const DIRS := [Vector2.ZERO, Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0),
	Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)] # x = direita, y = frente
const QUICK_DIRS := [Vector2.ZERO, Vector2(0, 1), Vector2(-1, 1)] # as que mais apertam
const WALK := 4.8
const RUN := 7.8
const VEST_FRONT := 0.19 # a frente do colete, à frente do osso do peito
const NEAR_VEST := 0.14 # do colete ao meio da arma
const NEAR_VEST_PISTOL := 0.12
## Na troca a arma pode roçar o corpo por este tempo (s: 2 quadros a 60 q/s, 1 a 30), que o olho não pega; antes
## da mudança ela atravessava por uns 0,2 s. Parada no peito não pode encostar nunca (_check_carry).
const TOUCH_TIME := 0.034
const GRAZE_LINES := 4 # até tantas linhas da arma é só roçar o pano: vale o dobro do tempo
## Shift cortado por deslizar, granada ou recarga: o tronco ainda está virado. Antes chegava a 0,27 s e 0,039 m, e a mão a 0,24 m num quadro.
const CUT_TOUCH_TIME := 0.14
const CUT_ARM := 0.04
const CUT_STEP := 1.2 # vezes HAND_STEP
## Na troca, por instantes: a arma pode chegar 1 cm mais perto do osso e a mão ficar uns cm atrás do cabo.
const SWITCH_ARM := 0.01
const SWITCH_HAND := 0.045
## A bullpup grande volta à mira em 0,08 s para não atrasar o tiro: a mão alcança o cabo um quadro depois.
const SWITCH_HAND_GUN := {"bullpup_big": 0.075}
const SWITCH_TIME := 0.4 # s conferidos depois de cada troca
## s até a boca ficar a menos de 10 e de 5 graus da mira depois de soltar o Shift, medido antes da mudança.
const TODAY := {
	"pistol 60": [0.083, 0.133], "pistol 30": [0.067, 0.133], "rifle 60": [0.117, 0.167], "rifle 30": [0.100, 0.167],
	"ak 60": [0.067, 0.117], "ak 30": [0.067, 0.100], "bullpup 60": [0.117, 0.167], "bullpup 30": [0.100, 0.167],
	"bullpup_big 60": [0.083, 0.117], "bullpup_big 30": [0.067, 0.100], "shotgun 60": [0.067, 0.117], "shotgun 30": [0.067, 0.100],
	"shotgun_combat 60": [0.050, 0.100], "shotgun_combat 30": [0.033, 0.100],
}

var measuring := false
var full := false
var _dt := 1.0 / 60.0

func _guns() -> Array:
	return Weapons.TABLE.keys()

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	measuring = args.has("medir")
	full = args.has("completo")
	var guns: Array = Array(args).filter(func(a: String) -> bool: return Weapons.TABLE.has(a))
	if guns.is_empty():
		guns = _guns()
	await _setup()
	rig.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for k: String in guns:
		rig.set_weapon(k)
		if not args.has("cortes"):
			await _check_carry(k)
			await _check_muzzle(k)
		for fps in [60, 30]:
			if args.has("30" if fps == 60 else "60"):
				continue
			_dt = 1.0 / fps
			if not args.has("cortes"):
				await _check_switching(k)
			if full or fps == 60:
				await _check_interrupted(k)
				await _check_quick_shot(k)
		_dt = 1.0 / 60.0
	finish()

## Um quadro do jogo: o rig, a animação e o esqueleto.
func _tick() -> void:
	rig.update_rig(_dt)
	rig.anim.advance(_dt)
	await process_frame

func _wait(seconds: float) -> void:
	for i in roundi(seconds / _dt):
		await _tick()

## Põe o estado como o Player faz: correndo, o corpo vira para onde anda; mirando, anda em `dir`.
func _go(state: String, dir: Vector2) -> void:
	rig.state = state
	if state == "sprint" or state == "slide":
		rig.move_speed = RUN
		rig.move_local = Vector2(0, 1)
	else:
		rig.move_local = dir.normalized()
		rig.move_speed = WALK if dir != Vector2.ZERO else 0.0
	var shells: bool = Weapons.TABLE[rig.weapon]["kind"] == "shotgun"
	rig.reload_step = ("shell" if shells else "mag_out") if state == "reload" else ""
	rig.reload_t = 0.2
	rig.throw_progress = 0.0

## O que da arma está dentro do corpo neste quadro: parte -> linhas dentro (mesmas folgas do test_grip).
func _inside(k: String) -> Dictionary:
	var hands: Dictionary = Weapons.TABLE[k]["hands"]
	var butt_z: float = (rig.gun_models[k]["butt"] as Vector3).z
	var inv := rig.gun_pivot.global_transform.affine_inverse()
	var edges := _gun_edges(k)
	var box := AABB(edges[0], Vector3.ZERO)
	for p in edges:
		box = box.expand(p)
	var parts := body.triangles(_poses, PARTS)
	var out := {}
	for part: String in parts:
		var tris: PackedVector3Array = parts[part]
		var near := PackedVector3Array()
		for i in range(0, tris.size(), 3):
			if box.intersects(AABB(tris[i], Vector3.ZERO).expand(tris[i + 1]).expand(tris[i + 2])):
				near.append(tris[i])
				near.append(tris[i + 1])
				near.append(tris[i + 2])
		if near.is_empty():
			continue
		var mesh := TriangleMesh.new()
		mesh.create_from_faces(near)
		var deep := 0
		for e in range(0, edges.size(), 2):
			var hit := mesh.intersect_segment(edges[e], edges[e + 1])
			if hit.is_empty():
				continue
			var z := (inv * (hit["position"] as Vector3)).z
			if part == "foreR":
				if absf(z - (hands["right"] as Vector3).z) <= 0.06:
					continue
			elif part == "foreL":
				if absf(z - (hands["left"] as Vector3).z) <= 0.08:
					continue
			elif part != "head" and not part.begins_with("thigh") and z >= butt_z - CONTACT:
				continue
			deep += 1
		if deep > 0:
			out[part] = deep
	return out

## A menor distância da arma ao osso de cada braço (a mesma medida do _check_arms).
func _arm_gap(state: String, tris: PackedVector3Array) -> float:
	var gap := INF
	for side in (["Right"] if state == "throw" else ["Right", "Left"]):
		var shoulder: Vector3 = (pose[side + "Arm"] as Transform3D).origin
		var elbow: Vector3 = (pose[side + "ForeArm"] as Transform3D).origin
		var hand: Vector3 = (pose[side + "Hand"] as Transform3D).origin
		for p in [shoulder.lerp(elbow, 0.5), shoulder.lerp(elbow, 0.75), elbow, elbow.lerp(hand, 0.25), elbow.lerp(hand, 0.5)]:
			gap = minf(gap, _distance(p, tris))
	return gap

## Metros do colete ao meio da arma, para a frente.
func _vest_gap(k: String) -> float:
	var info: Dictionary = rig.gun_models[k]
	var mid := rig.gun_pivot.transform * Vector3(0, info["muzzle_y"] * 0.5, (info["back"] - info["front"]) * 0.5)
	return rig.chest_local().z - mid.z - VEST_FRONT

## Na passada inteira com Shift: rente ao colete, duas mãos, braços nos limites e nada dentro do corpo.
func _check_carry(k: String) -> void:
	_go("sprint", Vector2.ZERO)
	await _wait(1.0)
	var far := -INF
	for i in 14:
		await _wait(0.05)
		far = maxf(far, _vest_gap(k))
		var tris := _gun_triangles(k)
		var who := "%s Shift (quadro %d)" % [k, i]
		if measuring:
			print("%s: colete %.3f dentro %s braço %.3f punhos %.0f/%.0f torção %.0f/%.0f cotovelos %.3f/%.3f" % [who, _vest_gap(k), _inside(k),
				_arm_gap("sprint", tris), _wrist("Right"), _wrist("Left"), _twist("Right"), _twist("Left"),
				pose["RightForeArm"].origin.y - pose["RightArm"].origin.y, pose["LeftForeArm"].origin.y - pose["LeftArm"].origin.y])
			continue
		_check_hands(k, "sprint", tris)
		_check_elbows(k, "sprint")
		_check_body(k, "sprint", tris)
		_check_arms(k, "sprint", tris)
		var deep := _inside(k)
		check(deep.is_empty(), "%s: arma dentro do corpo %s" % [who, deep])
	var limit: float = NEAR_VEST_PISTOL if Weapons.TABLE[k]["hold"] == "pistol" else NEAR_VEST
	if measuring:
		print("%s: meio da arma a %.3f m do colete" % [k, far])
	else:
		_le(far, limit, 0.02, "%s Shift: meio da arma rente ao colete (m)" % k)

## Graus entre o cano e a frente do soldado.
func _off_aim() -> float:
	return rad_to_deg((-rig.muzzle.global_transform.basis.z).angle_to(-rig.global_transform.basis.z))

## Soltando o Shift, a boca volta para a mira no máximo no mesmo tempo de antes.
func _check_muzzle(k: String) -> void:
	for fps in [60, 30]:
		_dt = 1.0 / fps
		var worst := [0.0, 0.0]
		var trace := []
		for dir in [Vector2.ZERO, Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			_go("aim", dir)
			await _wait(0.6)
			var rest := _off_aim() # andando, o tronco leva o cano um pouco: conta a partir daí
			_go("sprint", dir)
			await _wait(0.8)
			_go("aim", dir)
			var last := [0.0, 0.0]
			for i in roundi(0.6 / _dt):
				await _tick()
				var off := _off_aim()
				if dir == Vector2.ZERO:
					trace.append(roundi(off))
				for n in 2:
					if off > rest + [10.0, 5.0][n]:
						last[n] = (i + 1) * _dt
			for n in 2:
				worst[n] = maxf(worst[n], last[n])
		if measuring:
			print("%s %d q/s: boca a 10 graus em %.3f s, a 5 graus em %.3f s; parado, quadro a quadro %s" % [k, fps, worst[0], worst[1], trace.slice(0, 15)])
		else:
			var today: Array = TODAY["%s %d" % [k, fps]]
			for n in 2:
				check(worst[n] <= today[n] + 0.001, "%s %d q/s: boca a %d graus em %.3f s (antes %.3f)" % [k, fps, [10, 5][n], worst[n], today[n]])
	_dt = 1.0 / 60.0

## Atirando no quadro em que solta o Shift: a boca já sai na mira e a arma não fica dentro do corpo.
func _check_quick_shot(k: String) -> void:
	for dir: Vector2 in (DIRS if full else QUICK_DIRS):
		for hold in [0.07, 0.8]: # no meio da subida e já correndo
			_go("aim", dir)
			await _wait(0.6)
			var rest := _off_aim()
			_go("sprint", dir)
			await _wait(hold)
			_go("aim", dir)
			rig.snap_to_aim()
			var off := _off_aim() - rest
			var worst := {}
			await _watch(k, SWITCH_TIME, worst)
			var who := "%s %d q/s andando %s, Shift %.2f s e tiro" % [k, roundi(1.0 / _dt), dir, hold]
			if measuring:
				print("%s: boca %.1f graus da mira" % [who, off])
			else:
				_le(off, 5.0, 1.0, "%s: a boca já aponta (graus)" % who)
			for bone_jump in ["braço|osso", "mão|passo", "mão|solta"]: # o pulo de um quadro é de propósito
				worst.erase(bone_jump)
			_judge(who, worst, true)

## Segue `seconds` conferindo quadro a quadro: nada dentro do corpo, nenhum braço salta, as mãos na arma.
## `worst` junta o pior de cada medida; `own` é o que a pose de destino já faz sozinha (não conta).
func _watch(k: String, seconds: float, worst: Dictionary, own := {}) -> void:
	var last := {}
	for b in ARM_BONES:
		last[b] = pose[b]
	var hands := [(pose["RightHand"] as Transform3D).origin, (pose["LeftHand"] as Transform3D).origin]
	var every := maxi(1, roundi((1.0 / 30.0) / _dt)) # a pele é calculada 30 vezes por segundo
	for frame in roundi(seconds / _dt):
		await _tick()
		for b in ARM_BONES:
			var q := (pose[b] as Transform3D).basis.get_rotation_quaternion()
			var angle := rad_to_deg((last[b] as Transform3D).basis.get_rotation_quaternion().angle_to(q))
			_worst(worst, "braço", "osso", angle)
			last[b] = pose[b]
		for side in 2:
			var at: Vector3 = (pose[["RightHand", "LeftHand"][side]] as Transform3D).origin
			_worst(worst, "mão", "passo", at.distance_to(hands[side]))
			hands[side] = at
		if rig.state != "throw" and rig.state != "reload":
			_worst(worst, "mão", "solta", maxf((pose["RightHand"] as Transform3D).origin.distance_to(rig.r_target.global_position),
				(pose["LeftHand"] as Transform3D).origin.distance_to(rig.l_target.global_position)))
		if frame % every != 0 and seconds > _dt:
			continue
		var deep := _inside(k)
		for part: String in PARTS: # quanto tempo seguido cada parte fica atravessada
			if deep.get(part, 0) > own.get("dentro|" + part, 0):
				_worst(worst, "dentro", part, deep[part])
				worst["agora|" + part] = worst.get("agora|" + part, 0.0) + (_dt if seconds <= _dt else every * _dt)
				_worst(worst, "tempo", part, worst["agora|" + part])
			else:
				worst["agora|" + part] = 0.0
		worst["linhas"] = worst.get("linhas", 0) + deep.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		var gap := _arm_gap(rig.state, _gun_triangles(k))
		_worst(worst, "braço", "falta", ARM_CLEAR - gap)

func _judge(who: String, worst: Dictionary, cut := false) -> void:
	var deep := {}
	for key: String in worst:
		if not key.begins_with("tempo|"):
			continue
		var part := key.trim_prefix("tempo|")
		var graze: bool = worst["dentro|" + part] <= GRAZE_LINES
		if worst[key] > (CUT_TOUCH_TIME if cut else TOUCH_TIME * (2.0 if graze else 1.0)):
			deep[part] = "%d linhas por %.3f s" % [worst["dentro|" + part], worst[key]]
	if measuring:
		print("%s: dentro %s (soma %d) braço falta %.3f osso %.1f mão %.3f solta %.3f" % [who, deep, worst.get("linhas", 0),
			worst.get("braço|falta", 0.0), worst.get("braço|osso", 0.0), worst.get("mão|passo", 0.0), worst.get("mão|solta", 0.0)])
		return
	var frames := maxf(1.0, _dt * 60.0) # HAND_STEP e MAX_JUMP são por quadro a 60 q/s: a 30, a mesma velocidade dá o dobro
	check(deep.is_empty(), "%s: arma atravessa o corpo %s" % [who, deep])
	_le(worst.get("braço|falta", 0.0), CUT_ARM if cut else SWITCH_ARM, 0.01, "%s: arma fora dos braços (m que faltam)" % who)
	_le(worst.get("braço|osso", 0.0), MAX_JUMP * frames, 4.0, "%s: braço não salta num quadro (graus)" % who)
	_le(worst.get("mão|passo", 0.0), HAND_STEP * frames * (CUT_STEP if cut else 1.0), 0.03, "%s: mão não salta (m num quadro)" % who)
	_le(worst.get("mão|solta", 0.0), SWITCH_HAND_GUN.get(rig.weapon, SWITCH_HAND), 0.01, "%s: as mãos não soltam a arma (m)" % who)

## Mirar -> Shift -> mirar, parado e andando nas 8 direções.
func _check_switching(k: String) -> void:
	for dir: Vector2 in (DIRS if full else QUICK_DIRS):
		_go("aim", dir)
		await _wait(0.6)
		var own := {} # o que mirar andando nessa direção já faz sozinho (roçar uma linha no colete)
		await _watch(k, 0.8, own)
		for state in ["sprint", "aim"]:
			_go(state, dir)
			var worst := {}
			await _watch(k, SWITCH_TIME, worst, own)
			await _wait(0.2)
			_judge("%s %d q/s andando %s para %s" % [k, roundi(1.0 / _dt), dir, state], worst)

## Entra em deslizar, granada ou recarga e confere os primeiros instantes.
func _follow_after(k: String, after: String, worst: Dictionary, own := {}) -> void:
	_go(after, Vector2.ZERO)
	for i in roundi(SWITCH_TIME / _dt):
		rig.throw_progress = minf(1.0, (i + 1) * _dt / 0.5) if after == "throw" else 0.0
		await _watch(k, _dt, worst, own)

## Aperta e solta rápido, e Shift cortado por deslizar, granada, recarga e troca de arma.
func _check_interrupted(k: String) -> void:
	var fps := roundi(1.0 / _dt)
	var worst := {}
	_go("aim", Vector2.ZERO)
	await _wait(0.6)
	for hold in [0.05, 0.1, 0.035, 0.15]:
		_go("sprint", Vector2(0, 1))
		await _watch(k, hold, worst)
		_go("aim", Vector2(0, 1))
		await _watch(k, hold * 0.8, worst)
	await _watch(k, SWITCH_TIME, worst)
	_judge("%s %d q/s Shift picado" % [k, fps], worst, true)
	for after in ["slide", "throw", "reload"]:
		# o que mirar -> `after` já faz sozinho: a troca vinda do Shift não pode passar disso
		var own := {}
		_go("aim", Vector2.ZERO)
		await _wait(0.6)
		await _follow_after(k, after, own)
		for hold in [0.07, 0.6]: # no meio da troca e já correndo
			worst = {}
			_go("aim", Vector2.ZERO)
			await _wait(0.6)
			_go("sprint", Vector2.ZERO)
			await _watch(k, hold, worst)
			await _follow_after(k, after, worst, own)
			if after == "throw": # a mão sai da arma e o cotovelo tem o limite dele no test_grip
				worst.erase("braço|osso")
			_judge("%s %d q/s Shift %.2f s e %s" % [k, fps, hold, after], worst, true)
	# troca de arma correndo: esta vem, outra estava na mão
	var other := "pistol" if k != "pistol" else "rifle"
	_go("sprint", Vector2.ZERO)
	rig.set_weapon(other)
	await _wait(0.6)
	rig.set_weapon(k)
	await _wait(2.0 * _dt)
	worst = {}
	await _watch(k, SWITCH_TIME, worst)
	_judge("%s %d q/s troca de arma correndo" % [k, fps], worst)
