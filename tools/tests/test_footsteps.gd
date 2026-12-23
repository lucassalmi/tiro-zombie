extends "res://tools/tests/test_base.gd"
## Som de passo do soldado: sai no quadro em que o pé toca o chão (medido nos ossos na hora), no piso certo,
## só quando ele anda, e baixo. Rodar com: --fixed-fps 60
## (os 30 quadros por segundo são feitos aqui dentro, com o tempo do jogo em dobro por quadro)

const FEET := ["Left", "Right"]
const HIGH := 0.04 # o pé precisa ter subido isto para o próximo contato valer
const TOUCH := 0.02 # contato: a menos disto do ponto mais baixo
const GRASS_SPOT := Vector3(3.3, 0, -0.5)
# a sola (vértices da bota, chão em y = 0): pisou quando desce a 7 mm do chão depois de ter subido 2,2 cm
const SOLE_UP := 0.022
const SOLE_TOUCH := 0.007
const SOLE_AIR := 0.035 # som com a sola acima disto é som com o pé no ar
const EAR_HZ := 500.0 # o mesmo filtro de ouvido de tools/sons/passos.py

var main: Node
var p: Player
var floors := {} # animação -> {pé: [chão do dedo, sobra do calcanhar, a sola sobe o bastante para medir]}
var soles := {} # pé -> [[vértice, [ossos], [pesos]]] da bota
var steps: Array = [] # {frame, time, name, foot, pos, db}
var clock := 0.0
var _foot := ""

## Mede a sola depois do AnimationPlayer e do boneco: a pose que vai para a tela. (Lida no começo do quadro
## seguinte, na troca de direção ela já traz o salto que o play() faz e que nunca é desenhado.)
class Eye extends Node:
	var look: Callable
	func _init() -> void:
		process_priority = 100
	func _process(_delta: float) -> void:
		look.call()

var _drawn := {} # pé -> altura da sola no último quadro desenhado
var _drawn_frame := 0

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	p = main.player
	main.set_process(false) # sem fases, loja nem câmera: a mira é do teste
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(10)
	if not p.rig.has_signal("footstep"):
		check(false, "o boneco avisa quando o pé toca o chão")
		_test_files()
		finish()
		return
	_measure_floors()
	# o teste anota o pé antes de o Player tocar o som
	p.rig.footstep.disconnect(p._on_footstep)
	p.rig.footstep.connect(func(f: String) -> void: _foot = f)
	p.rig.footstep.connect(p._on_footstep)
	main.sfx.played.connect(_on_sound)

	var eye := Eye.new()
	eye.look = func() -> void:
		_drawn = {"Left": _sole("Left"), "Right": _sole("Right")}
		_drawn_frame = Engine.get_process_frames()
	root.add_child(eye)

	await _test_sync()
	Engine.time_scale = 2.0
	await _test_sync()
	Engine.time_scale = 1.0
	await _test_rate()
	await _test_floor()
	await _test_silence()
	await _test_direction_changes()
	await _test_switch_sweep()
	await _test_visible_steps()
	Engine.time_scale = 2.0
	await _test_visible_steps()
	Engine.time_scale = 1.0
	await _test_blocked_sprint()
	await _test_own_players()
	await _test_others()
	_test_files()
	finish()

func _on_sound(n: String, _positional: bool) -> void:
	if not n.begins_with("step_"):
		return
	var pool = main.sfx.get("_step_pool") # o passo tem os tocadores dele
	var next = main.sfx.get("_step_next")
	if pool == null:
		pool = main.sfx._pool
		next = main.sfx._next
	var player: AudioStreamPlayer = pool[(next - 1 + pool.size()) % pool.size()]
	steps.append({"frame": Engine.get_process_frames(), "time": clock, "name": n, "foot": _foot,
		"pos": _toe(_foot), "db": player.volume_db,
		"height": _height(_foot) if floors.has(p.rig.anim.current_animation) else 0.0, "sole": _sole(_foot)})

func _const(n: String) -> float:
	return (Player as GDScript).get_script_constant_map().get(n, 0.0)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _toe(foot: String) -> Vector3:
	return GunMount.bone_pos(p.rig.skel, foot + "ToeBase")

## O ponto mais baixo de cada pé em cada animação (o calcanhar entra descontada a altura dele).
func _measure_floors() -> void:
	var rig := p.rig
	p.set_physics_process(false)
	rig.set_game_layers(false)
	_collect_soles()
	for c: String in ["Run", "Run_Back", "Run_Left", "Run_Right"]:
		var full := rig._an(c)
		var length := rig.anim.get_animation(full).length
		rig.anim.play(full, 0.0)
		rig.anim.speed_scale = 0.0
		var low := {"Left": [INF, INF], "Right": [INF, INF]}
		var top := {"Left": -INF, "Right": -INF}
		for i in 241:
			rig.anim.seek(length * i / 240.0, true)
			for f in FEET:
				low[f][0] = minf(low[f][0], _toe(f).y)
				low[f][1] = minf(low[f][1], GunMount.bone_pos(rig.skel, f + "Foot").y)
				if i % 4 == 0:
					top[f] = maxf(top[f], _sole(f))
		floors[full] = {}
		for f in FEET:
			floors[full][f] = [low[f][0], low[f][1] - low[f][0], top[f] > SOLE_UP]
	rig.set_game_layers(true)
	p.set_physics_process(true)

func _height(foot: String) -> float:
	var f: Array = floors[p.rig.anim.current_animation][foot]
	return minf(_toe(foot).y, GunMount.bone_pos(p.rig.skel, foot + "Foot").y - f[1]) - f[0]

## Os vértices da bota (pesados no pé ou nos dedos), só os que chegam a ser os mais baixos em alguma pose.
func _collect_soles() -> void:
	var rig := p.rig
	for mi: MeshInstance3D in rig.model.find_children("*", "MeshInstance3D", true, false):
		var skin := mi.skin
		if skin == null:
			continue
		var bone := []
		for b in skin.get_bind_count():
			var id := skin.get_bind_bone(b)
			bone.append(id if id >= 0 else rig.skel.find_bone(skin.get_bind_name(b)))
		for s in mi.mesh.get_surface_count():
			var data := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
			var k := bones.size() / verts.size()
			for i in verts.size():
				for side in FEET:
					var mine := 0.0
					for j in k:
						var n := rig.skel.get_bone_name(bone[bones[i * k + j]])
						if n.contains(side + "Foot") or n.contains(side + "Toe"):
							mine += weights[i * k + j]
					if mine <= 0.6:
						continue
					var ids := []
					var ws := []
					for j in k:
						if weights[i * k + j] > 0.0:
							ids.append([bone[bones[i * k + j]], skin.get_bind_pose(bones[i * k + j])])
							ws.append(weights[i * k + j])
					soles.get_or_add(side, []).append([verts[i], ids, ws])
	var keep := {"Left": {}, "Right": {}}
	for c: String in ["Run", "Run_Back", "Run_Left", "Run_Right", "Idle_Gun"]:
		var full := rig._an(c)
		var length := rig.anim.get_animation(full).length
		rig.anim.play(full, 0.0)
		rig.anim.speed_scale = 0.0
		for i in 40:
			rig.anim.seek(length * i / 40.0, true)
			for side in FEET:
				var y := _sole_heights(side)
				var order := range(y.size())
				order.sort_custom(func(a: int, b: int) -> bool: return y[a] < y[b])
				for n in 6:
					keep[side][order[n]] = true
	for side in FEET:
		soles[side] = keep[side].keys().map(func(i: int) -> Array: return soles[side][i])

func _sole_heights(foot: String) -> Array:
	var skel := p.rig.skel
	var to_world := skel.global_transform
	var pose := {}
	var out := []
	for v in soles[foot]:
		var at := Vector3.ZERO
		for j in v[1].size():
			var b: int = v[1][j][0]
			if not pose.has(b):
				pose[b] = skel.get_bone_global_pose(b)
			at += v[2][j] * (pose[b] * ((v[1][j][1] as Transform3D) * (v[0] as Vector3)))
		out.append((to_world * at).y)
	return out

func _sole(foot: String) -> float:
	return _sole_heights(foot).min()

func _release() -> void:
	for a in ["move_up", "move_down", "move_left", "move_right", "sprint", "slide", "shoot"]:
		Input.action_release(a)

## Um quadro segurando o soldado no lugar (a animação anda, ele não bate em nada) e olhando para -Z.
func _hold(at: Vector3, reload := false) -> void:
	p.global_position = at
	p.aim_point = at + Vector3(0, Player.GUN_HEIGHT, -8)
	p.stamina = 100.0
	if reload and not p.is_reloading():
		p.ammo[p.weapon] = 1
		p._start_reload()
	await process_frame
	clock += p.get_process_delta_time()

func _start(actions: Array, at: Vector3, reload := false) -> void:
	_release()
	p.cancel_reload()
	for i in 20:
		await _hold(at)
	for a in actions:
		Input.action_press(a)
	for i in int(ceil(0.8 / maxf(p.get_process_delta_time(), 0.001))):
		await _hold(at, reload)
	steps.clear()

## Acompanha a sola de cada pé até juntar `count` contatos e devolve os contatos ("at" é o quadro, com fração,
## em que a sola cruzou a altura de contato). O pé que quase não sobe (o direito no passo para a esquerda)
## não se mede pela sola: vale o ponto mais baixo do osso.
func _contacts(at: Vector3, count: int, reload := false) -> Array:
	var armed := {"Left": false, "Right": false}
	var last := {}
	var out: Array = []
	var first := Engine.get_process_frames()
	while out.size() < count and Engine.get_process_frames() - first < 900:
		await _hold(at, reload)
		for f in FEET:
			var by_sole: bool = floors[p.rig.anim.current_animation][f][2]
			var h := _sole(f) if by_sole else _height(f)
			var up := SOLE_UP if by_sole else HIGH
			var touch := SOLE_TOUCH if by_sole else TOUCH
			# os ossos vistos agora são os do quadro que acabou
			var frame := Engine.get_process_frames() - 1
			if h > up:
				armed[f] = true
			elif h < touch and armed[f]:
				armed[f] = false
				var frac := (float(last[f]) - touch) / maxf(float(last[f]) - h, 0.000001)
				out.append({"frame": frame, "at": frame - 1 + clampf(frac, 0.0, 1.0), "foot": f, "sole": by_sole})
			last[f] = h
	for i in 3: # o som do último contato pode sair um quadro depois
		await _hold(at, reload)
	return out

func _test_sync() -> void:
	var fps := roundi(1.0 / (Engine.time_scale / 60.0))
	var cases := [
		["frente", ["move_up"], false, "Run"], ["trás", ["move_down"], false, "Run_Back"],
		["esquerda", ["move_left"], false, "Run_Left"], ["direita", ["move_right"], false, "Run_Right"],
		["Shift", ["move_up", "sprint"], false, "Run"], ["frente recarregando", ["move_up"], true, "Run"],
		["trás recarregando", ["move_down"], true, "Run_Back"], ["esquerda recarregando", ["move_left"], true, "Run_Left"],
		["direita recarregando", ["move_right"], true, "Run_Right"],
	]
	for c in cases:
		var label := "%s a %d qps" % [c[0], fps]
		await _start(c[1], GRASS_SPOT, c[2])
		var touches := await _contacts(GRASS_SPOT, 10, c[2])
		check(p.rig._cur_anim == p.rig._an(c[3]), "%s: toca a animação %s (%s)" % [label, c[3], p.rig._cur_anim])
		check(touches.size() == 10, "%s: 10 contatos medidos (%d)" % [label, touches.size()])
		if touches.is_empty():
			continue
		var matched := {}
		var worst := 0
		var errors: Array = [] # ms entre a sola pisar e o som (negativo = som antes)
		for t in touches:
			var best := -1
			for i in steps.size():
				if not matched.has(i) and steps[i]["foot"] == t["foot"] and (best < 0 or absi(steps[i]["frame"] - t["frame"]) < absi(steps[best]["frame"] - t["frame"])):
					best = i
			var off: int = 999 if best < 0 else absi(steps[best]["frame"] - t["frame"])
			check(off <= 1, "%s: contato do pé %s no quadro %d com som a no máximo 1 quadro (%d)" % [label, t["foot"], t["frame"], off])
			if off <= 1:
				matched[best] = true
				worst = maxi(worst, off)
			if best >= 0 and t["sole"]:
				errors.append((steps[best]["frame"] - t["at"]) * p.get_process_delta_time() * 1000.0)
		# nenhum som sem contato (dentro da janela medida)
		var lone := 0
		for i in steps.size():
			if not matched.has(i) and steps[i]["frame"] > touches[0]["frame"] + 1 and steps[i]["frame"] < touches[-1]["frame"] - 1:
				lone += 1
		check(lone == 0, "%s: nenhum som sem contato (%d)" % [label, lone])
		var mean := 0.0
		var far := 0.0
		for e: float in errors:
			mean += e / errors.size()
			if absf(e) > absf(far):
				far = e
		print("  %-32s %d contatos, pior diferença %d quadro(s); pela sola: médio %+.0f ms, pior %+.0f ms (%d medidos)" % [label, touches.size(), worst, mean, far, errors.size()])
	_release()

func _rate(actions: Array) -> Array:
	await _start(actions, GRASS_SPOT)
	for i in 400:
		await _hold(GRASS_SPOT)
	if steps.size() < 2:
		return [0.0, 1.0]
	return [(steps.size() - 1) / (steps[-1]["time"] - steps[0]["time"]), p.rig.anim.speed_scale, steps[-1]["db"]]

func _test_rate() -> void:
	var walk := await _rate(["move_up"])
	var run := await _rate(["move_up", "sprint"])
	check(walk[0] > 0.0 and run[0] > walk[0], "com Shift, mais passos por segundo (%.2f contra %.2f)" % [run[0], walk[0]])
	if walk[0] > 0.0 and run.size() == 3:
		var want: float = run[1] / walk[1]
		check(absf(run[0] / walk[0] - want) < 0.06, "na proporção da velocidade da animação (%.3f, esperado %.3f)" % [run[0] / walk[0], want])
		check(is_equal_approx(run[2], _const("STEP_SPRINT_DB")), "Shift no volume do Shift (%.1f dB)" % run[2])
		check(is_equal_approx(walk[2], _const("STEP_WALK_DB")), "andando no volume de andar (%.1f dB)" % walk[2])
		print("  passos por segundo: andando %.2f, com Shift %.2f" % [walk[0], run[0]])
	_release()

func _test_floor() -> void:
	var concrete := Vector3.INF
	var edge := Vector3.INF # começo de um trecho reto que sai do concreto e entra na grama
	for x in range(-20, 21):
		for z in range(-20, 21):
			var at := Vector3(x, 0, z)
			if concrete == Vector3.INF and _plain(at, 1.5):
				concrete = at
	check(ArenaLayout.grass_cover(GRASS_SPOT), "o ponto de grama é grama")
	check(concrete != Vector3.INF, "há um ponto de concreto")
	for c in [["grama", GRASS_SPOT, "step_grass"], ["concreto", concrete, "step_concrete"]]:
		await _start(["move_up"], c[1])
		for i in 120:
			await _hold(c[1])
		var names := steps.map(func(s: Dictionary) -> String: return s["name"])
		check(names.size() >= 3 and names.count(c[2]) == names.size(), "na %s: só %s (%s)" % [c[0], c[2], str(names)])
	# cruzando a borda: andando para a direita, do concreto para a mancha de grama
	for g in ArenaLayout.GRASS_PATCHES:
		var at := Vector3(g.x - g.z - 3.0, 0, g.y) # 3 m de concreto: um passo cai antes da borda em qualquer passada
		if edge == Vector3.INF and absf(at.x) < 24 and _plain(at, 0.8):
			edge = at
	check(edge != Vector3.INF, "há uma borda para cruzar")
	await _start(["move_right"], edge)
	var at := edge
	for i in 150:
		at.x += Player.WALK_SPEED / 60.0 * 0.7
		await _hold(at)
	var seen := {}
	var wrong := 0
	for s in steps:
		seen[s["name"]] = true
		if s["name"] != ("step_grass" if ArenaLayout.grass_cover(s["pos"]) else "step_concrete"):
			wrong += 1
	check(seen.size() == 2, "cruzando a borda saem os dois sons (%s)" % str(seen.keys()))
	check(wrong == 0, "cada passo pelo chão debaixo do pé (%d errados de %d)" % [wrong, steps.size()])
	_release()

func _plain(at: Vector3, radius: float) -> bool:
	for dx in [-radius, 0.0, radius]:
		for dz in [-radius, 0.0, radius]:
			if ArenaLayout.grass_cover(at + Vector3(dx, 0, dz)):
				return false
	return true

func _quiet(label: String, frames := 90) -> void:
	steps.clear()
	await _frames(frames)
	check(steps.is_empty(), "%s: nenhum passo (%d)" % [label, steps.size()])

func _test_silence() -> void:
	_release()
	for i in 30:
		await _hold(Vector3.ZERO)
	await _quiet("parado")

	p.push(Vector3(14, 0, 0))
	await _quiet("empurrado sem andar", 40)

	await _start(["move_up", "sprint"], GRASS_SPOT)
	Input.action_press("slide")
	await _hold(GRASS_SPOT)
	await _hold(GRASS_SPOT)
	Input.action_release("slide")
	check(p.state == "slide", "o soldado desliza (%s)" % p.state)
	steps.clear()
	var slid := 0
	while p.state == "slide" and slid < 120:
		await _hold(GRASS_SPOT)
		slid += 1
	check(steps.size() <= 0, "deslizando: nenhum passo (%d)" % steps.size())

	await _start(["move_up"], GRASS_SPOT)
	paused = true
	await _quiet("na pausa")
	paused = false

	main.open_shop()
	await _quiet("na loja")
	main.close_shop()

	_release()
	p.controls_locked = false
	main.open_menu()
	Input.action_press("move_up")
	await _frames(30)
	await _quiet("no menu")
	main.in_menu = false
	main._menu.get_parent().queue_free()
	main.hud.visible = true
	p.controls_locked = false

	await _start(["move_up"], GRASS_SPOT)
	p.dead = true
	p.rig.play_once("Death", 0.1)
	await _quiet("morto")
	p.dead = false
	_release()

func _test_direction_changes() -> void:
	await _start(["move_up"], GRASS_SPOT)
	var order := ["move_up", "move_left", "move_down", "move_right", "move_up", "move_down", "move_left", "move_right"]
	for round_i in 4:
		for a in order:
			_release()
			Input.action_press(a)
			for i in 12: # 0,2 s
				await _hold(GRASS_SPOT)
	var gap := INF
	for i in range(1, steps.size()):
		gap = minf(gap, steps[i]["time"] - steps[i - 1]["time"])
	check(steps.size() >= 8, "trocando de direção continua havendo passo (%d)" % steps.size())
	check(gap >= _const("STEP_MIN_GAP") - 0.001, "trocando de direção, sem passo dobrado (menor intervalo %.3f s)" % gap)
	_release()
	for i in 20:
		await _hold(Vector3.ZERO)

## Troca de direção em vários momentos do passo: a animação que está saindo não pode soar
## (seria som com o pé no ar ou o mesmo pé duas vezes) nem engolir o passo da que entra.
func _test_switch_sweep() -> void:
	var dirs := ["move_up", "move_left", "move_down", "move_right"]
	var air: Array = []
	var close: Array = []
	var mute: Array = []
	var total := 0
	for a in dirs:
		for b in dirs:
			if a == b:
				continue
			for k in 8:
				var held := 33 + k * 6 + (dirs.find(b) % 2) * 3 # 45 quadros = 0,75 s
				_release()
				p.cancel_reload()
				for i in 20:
					await _hold(GRASS_SPOT)
				steps.clear()
				Input.action_press(a)
				for i in held:
					await _hold(GRASS_SPOT)
				_release()
				Input.action_press(b)
				var switched := clock
				for i in 60:
					await _hold(GRASS_SPOT)
				var label := "%s>%s q%d" % [a.trim_prefix("move_"), b.trim_prefix("move_"), held]
				total += steps.size()
				var after := 0
				for i in steps.size():
					var s: Dictionary = steps[i]
					if s["time"] > switched:
						after += 1
					if s["sole"] > SOLE_AIR: # só a sola: na mistura o "chão" de cada animação não vale
						air.append("%s %.1f cm" % [label, s["sole"] * 100.0])
					if i > 0 and s["foot"] == steps[i - 1]["foot"] and s["time"] - steps[i - 1]["time"] < 0.12 - 0.001:
						close.append("%s %.3f s" % [label, s["time"] - steps[i - 1]["time"]])
				if after == 0:
					mute.append(label)
	print("  96 trocas de direção: %d passos, %d com o pé no ar, %d do mesmo pé dobrado" % [total, air.size(), close.size()])
	check(air.is_empty(), "trocas de direção: nenhum som com o pé no ar (%d: %s)" % [air.size(), str(air.slice(0, 6))])
	check(close.is_empty(), "trocas de direção: o mesmo pé não toca duas vezes em 0,12 s (%d: %s)" % [close.size(), str(close.slice(0, 6))])
	check(mute.is_empty(), "trocas de direção: a animação nova tem passo (%s)" % str(mute))
	_release()

## O som segue o pé que se vê, não a animação: toques curtos, troca de direção e mira tremendo (a animação
## pula entre frente e lado). Toda pisada clara (sola sobe 2,2 cm e volta ao chão) tem som na hora, e
## nenhum som sai de um pé que não levantou.
func _test_visible_steps() -> void:
	var fps := roundi(60.0 / Engine.time_scale)
	var dirs := {"frente": "move_up", "trás": "move_down", "esquerda": "move_left", "direita": "move_right"}
	for d: String in dirs:
		var taps: Array = []
		for held in [0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.33, 0.28]:
			taps.append([[dirs[d]], held])
			taps.append([[], 0.5])
		await _visible("toques para %s a %d qps" % [d, fps], taps)
	for pair in [["frente", "esquerda"], ["trás", "esquerda"], ["frente", "trás"], ["frente", "direita"]]:
		for every in [0.1, 0.35, 0.6, 1.0]:
			var seq: Array = []
			for i in int(5.0 / every):
				seq.append([[dirs[pair[i % 2]]], every])
			await _visible("%s e %s a cada %.2f s a %d qps" % [pair[0], pair[1], every, fps], seq, 0.0, 0.0, 2 if every < 0.2 else 0)
	for deg in [45.0, 135.0]:
		for shake in [0.5, 2.0]:
			await _visible("mira a %d graus tremendo %.1f a %d qps" % [deg, shake, fps], [[["move_up"], 6.0]], deg, shake, 2)

## `spare`: pisadas que podem ficar mudas no caso caótico (troca a cada 0,1 s ou mira tremendo), em que as
## pernas se embaralham e a sola só raspa o chão. Nos outros casos, nenhuma.
func _visible(label: String, seq: Array, deg := 0.0, shake := 0.0, spare := 0) -> void:
	_release()
	p.cancel_reload()
	for i in int(0.7 / p.get_process_delta_time()):
		await _hold(GRASS_SPOT)
	steps.clear()
	seed(7)
	var armed := {"Left": false, "Right": false}
	var peak := {"Left": -INF, "Right": -INF} # o mais alto que a sola foi desde o último som do pé
	var touches: Array = [] # {time, foot}
	var still: Array = [] # sons de um pé que não levantou
	var high: Array = [] # sons com o pé no ar
	var heard := 0
	var start := clock
	var want := 0.0
	for st in seq + [[[], 0.6]]:
		_release()
		for a in st[0]:
			Input.action_press(a)
		want += st[1]
		while clock - start < want - 0.0001:
			var ang := deg_to_rad(deg + (randf_range(-shake, shake) if shake > 0.0 else 0.0))
			p.global_position = GRASS_SPOT
			p.aim_point = GRASS_SPOT + Vector3(0, Player.GUN_HEIGHT, 0) + Vector3(0, 0, -8).rotated(Vector3.UP, ang)
			p.stamina = 100.0
			await process_frame
			var before := clock # o relógio com que o som do quadro desenhado foi anotado
			clock += p.get_process_delta_time()
			var now := _drawn
			for f in FEET:
				peak[f] = maxf(peak[f], now[f])
				if now[f] > SOLE_UP:
					armed[f] = true
				elif now[f] < SOLE_TOUCH and armed[f]:
					armed[f] = false
					touches.append({"time": before, "foot": f})
			while heard < steps.size():
				var s: Dictionary = steps[heard]
				heard += 1
				if peak[s["foot"]] < 0.012:
					still.append("%.2f s %s %.1f cm" % [s["time"] - start, s["foot"], peak[s["foot"]] * 100.0])
				if now[s["foot"]] > SOLE_AIR:
					high.append("%.2f s %.1f cm" % [s["time"] - start, now[s["foot"]] * 100.0])
				peak[s["foot"]] = now[s["foot"]]
	var matched := {}
	var mute: Array = []
	var worst := 0.0
	for t in touches:
		var best := -1
		for i in steps.size():
			if not matched.has(i) and steps[i]["foot"] == t["foot"] and (best < 0 or absf(steps[i]["time"] - t["time"]) < absf(steps[best]["time"] - t["time"])):
				best = i
		# "time" do som é o relógio no começo do quadro seguinte ao anotado em "before"
		var off := INF if best < 0 else float(steps[best]["time"]) - float(t["time"])
		if absf(off) > 0.051 and not steps.any(func(s: Dictionary) -> bool: return absf(float(s["time"]) - float(t["time"])) <= 0.051):
			mute.append("%.2f s %s" % [t["time"] - start, t["foot"]])
		elif absf(off) <= 0.051:
			matched[best] = true
			worst = maxf(worst, absf(off))
	print("  %-44s %2d pisadas claras, %2d sons, %d mudas, pior %.0f ms" % [label, touches.size(), steps.size(), mute.size(), worst * 1000.0])
	check(mute.size() <= spare, "%s: toda pisada clara tem som (%d de %d mudas: %s)" % [label, mute.size(), touches.size(), str(mute.slice(0, 6))])
	check(still.is_empty(), "%s: nenhum som de pé que não levantou (%d: %s)" % [label, still.size(), str(still.slice(0, 6))])
	check(high.is_empty(), "%s: nenhum som com o pé no ar (%d: %s)" % [label, high.size(), str(high.slice(0, 6))])
	_release()

## Shift contra o muro: as pernas continuam correndo na tela, então cada pisada tem som.
func _test_blocked_sprint() -> void:
	_release()
	for i in 20:
		await _hold(Vector3.ZERO)
	p.global_position = Vector3(3.3, 0, -ArenaLayout.HALF_SIZE + 2.0)
	p.aim_point = p.global_position + Vector3(0, Player.GUN_HEIGHT, -8)
	Input.action_press("move_up")
	Input.action_press("sprint")
	for i in 90:
		p.stamina = 100.0
		p.aim_point = p.global_position + Vector3(0, Player.GUN_HEIGHT, -8)
		await process_frame
		clock += p.get_process_delta_time()
	var at := p.global_position
	steps.clear()
	var touches := await _contacts(at, 6)
	check(p.rig.move_speed < 0.4 and p.state == "sprint", "o muro segura o soldado correndo (%.2f m/s, %s)" % [p.rig.move_speed, p.state])
	var silent := touches.filter(func(t: Dictionary) -> bool:
		return not steps.any(func(s: Dictionary) -> bool: return s["foot"] == t["foot"] and absi(s["frame"] - t["frame"]) <= 1))
	check(touches.size() == 6 and silent.is_empty(), "correndo contra o muro, cada pisada tem som (%d de %d mudas)" % [silent.size(), touches.size()])
	_release()

## O passo não gasta tocador dos tiros (senão corta a cauda da M4).
func _test_own_players() -> void:
	await _start(["move_up"], GRASS_SPOT)
	var before: int = main.sfx._next
	for i in 120:
		await _hold(GRASS_SPOT)
	check(steps.size() >= 3 and main.sfx._next == before, "o passo não anda o rodízio dos tiros (%d passos, rodízio andou %d)" % [steps.size(), posmod(main.sfx._next - before, Sfx.POOL_SIZE)])
	_release()

## O atirador e o piloto usam o mesmo boneco: os pés deles avisam, mas ninguém ouve.
func _test_others() -> void:
	var other := SoldierRig.new()
	main.world.add_child(other)
	RescuePuppet.make(other)
	await _frames(60) # o pé do soldado, que acabou de parar, ainda pousa
	var told: Array = []
	other.footstep.connect(func(f: String) -> void: told.append(f))
	steps.clear()
	other.anim.play(other._an("Run"))
	await _frames(100)
	check(steps.is_empty(), "o boneco do atirador e do piloto não faz passo (%d)" % steps.size())
	check(told.size() >= 3, "(a animação dele anda: %d avisos, ninguém ouvindo)" % told.size())
	other.queue_free()

# ---------------- arquivos ----------------

func _samples(path: String) -> PackedFloat32Array:
	var stream: AudioStream = load(path)
	var pb := stream.instantiate_playback()
	pb.start()
	var want := int(stream.get_length() * AudioServer.get_mix_rate())
	var out := PackedFloat32Array()
	for v in pb.mix_audio(1.0, want):
		out.append(v.x)
	return out

func _peak(x: PackedFloat32Array) -> float:
	var pk := 0.0
	for v in x:
		pk = maxf(pk, absf(v))
	return pk

func _ear(x: PackedFloat32Array) -> PackedFloat32Array:
	var a := 1.0 / (1.0 + TAU * EAR_HZ / AudioServer.get_mix_rate())
	var y := PackedFloat32Array()
	var lx := 0.0
	var ly := 0.0
	for v in x:
		ly = a * (ly + v - lx)
		lx = v
		y.append(ly)
	return y

## Onde começa a janela de `ms` milissegundos com mais força, e a força dela.
func _strongest(x: PackedFloat32Array, ms: float) -> Array:
	var w := int(ms / 1000.0 * AudioServer.get_mix_rate())
	var sum := 0.0
	var best := 0.0
	var at := 0
	for i in x.size():
		sum += x[i] * x[i]
		if i >= w:
			sum -= x[i - w] * x[i - w]
		if i >= w - 1 and sum > best:
			best = sum
			at = i - w + 1
	return [at, linear_to_db(sqrt(best / w))]

func _test_files() -> void:
	var rate := AudioServer.get_mix_rate()
	var loud := {}
	var top := 0.0
	var files := ResourceLoader.list_directory("res://assets/sounds")
	for floor_name in ["concrete", "grass"]:
		var list: Array = []
		for f in files:
			if f.begins_with("step_%s_" % floor_name) and f.ends_with(".ogg"):
				list.append(f)
		check(list.size() >= 5, "pelo menos 5 variações de %s (%d)" % [floor_name, list.size()])
		var levels: Array = []
		for f in list:
			var x := _samples("res://assets/sounds/" + f)
			var secs := x.size() / rate
			var pk := _peak(x)
			top = maxf(top, pk)
			check(secs >= 0.1 and secs <= 0.3, "%s dura de 0,1 a 0,3 s (%.3f)" % [f, secs])
			check(pk < db_to_linear(-1.0) and pk > db_to_linear(-20.0), "%s sem estouro (pico %.1f dB)" % [f, linear_to_db(pk)])
			check(absf(x[0]) < 0.01 and _peak(x.slice(x.size() - 40)) < 0.01, "%s sem clique no começo nem no fim" % f)
			if floor_name == "concrete":
				var onset := 0
				while onset < x.size() - 1 and absf(x[onset]) < pk * 0.25:
					onset += 1
				check(onset / rate <= 0.010, "%s: ataque a no máximo 10 ms do começo (%.1f ms)" % [f, onset / rate * 1000.0])
			else:
				var crest: float = (_strongest(_ear(x), 10.0)[0] / rate + 0.005) * 1000.0
				check(crest >= 40.0 and crest <= 70.0, "%s: a crista a 40–70 ms do começo (%.1f ms)" % [f, crest])
			levels.append(_strongest(_ear(x), 50.0)[1])
		if levels.is_empty():
			continue
		check(levels.max() - levels.min() <= 1.5, "%s: variações com volume parecido (%.1f a %.1f dB)" % [floor_name, levels.min(), levels.max()])
		var sum := 0.0
		for v in levels:
			sum += v
		loud[floor_name] = sum / levels.size()
		print("  %s: força média %.1f dB" % [floor_name, loud[floor_name]])
	if loud.size() == 2:
		check(absf(loud["concrete"] - loud["grass"]) <= 1.5, "os dois pisos parecidos no ouvido")
	# o volume no jogo: o pico do passo mais alto contra o tiro de M4 mais fraco, como saem no jogo
	var consts: Dictionary = (load("res://scripts/player.gd") as GDScript).get_script_constant_map()
	check(consts.has("STEP_SPRINT_DB") and consts.has("STEP_WALK_DB"), "o volume do passo tem nome no Player")
	if not consts.has("STEP_SPRINT_DB") or top <= 0.0:
		return
	var m4 := INF
	for f in files:
		if f.begins_with("rifle_") and f.ends_with(".ogg"):
			m4 = minf(m4, linear_to_db(_peak(_samples("res://assets/sounds/" + f))))
	m4 += Weapons.TABLE["rifle"]["volume"]
	var run: float = linear_to_db(top) + consts["STEP_SPRINT_DB"]
	var walk: float = linear_to_db(top) + consts["STEP_WALK_DB"]
	check(m4 - run >= 18.0, "com Shift, pico 18 dB abaixo da M4 (%.1f)" % (m4 - run))
	check(m4 - walk <= 26.0, "mas ainda se ouve: nem andando fica mais de 26 dB abaixo da M4 (%.1f)" % (m4 - walk))
	check(run - walk >= 1.0 and run - walk <= 3.0, "andando, uns 2 dB abaixo do Shift (%.1f)" % (run - walk))
	print("  abaixo do tiro da M4 (%.1f dB): com Shift %.1f dB, andando %.1f dB" % [m4, m4 - run, m4 - walk])
