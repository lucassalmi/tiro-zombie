extends "res://tools/tests/test_base.gd"
## Som de passo do soldado: sai no quadro em que o pé toca o chão (medido nos ossos na hora), no piso certo,
## só quando ele anda, e baixo. Rodar com: --fixed-fps 60
## (os 30 quadros por segundo são feitos aqui dentro, com o tempo do jogo em dobro por quadro)

const FEET := ["Left", "Right"]
const HIGH := 0.04 # o pé precisa ter subido isto para o próximo contato valer
const TOUCH := 0.02 # contato: a menos disto do ponto mais baixo
const GRASS_SPOT := Vector3(3.3, 0, -0.5)
const EAR_HZ := 500.0 # o mesmo filtro de ouvido de tools/sons/passos.py

var main: Node
var p: Player
var floors := {} # animação -> {pé: [chão do dedo, sobra do calcanhar]}
var steps: Array = [] # {frame, time, name, foot, pos, db}
var clock := 0.0
var _foot := ""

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

	await _test_sync()
	Engine.time_scale = 2.0
	await _test_sync()
	Engine.time_scale = 1.0
	await _test_rate()
	await _test_floor()
	await _test_silence()
	await _test_direction_changes()
	await _test_others()
	_test_files()
	finish()

func _on_sound(n: String, _positional: bool) -> void:
	if not n.begins_with("step_"):
		return
	var player: AudioStreamPlayer = main.sfx._pool[(main.sfx._next - 1 + Sfx.POOL_SIZE) % Sfx.POOL_SIZE]
	steps.append({"frame": Engine.get_process_frames(), "time": clock, "name": n, "foot": _foot,
		"pos": _toe(_foot), "db": player.volume_db})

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
	for c: String in ["Run", "Run_Back", "Run_Left", "Run_Right"]:
		var full := rig._an(c)
		var length := rig.anim.get_animation(full).length
		rig.anim.play(full, 0.0)
		rig.anim.speed_scale = 0.0
		var low := {"Left": [INF, INF], "Right": [INF, INF]}
		for i in 241:
			rig.anim.seek(length * i / 240.0, true)
			for f in FEET:
				low[f][0] = minf(low[f][0], _toe(f).y)
				low[f][1] = minf(low[f][1], GunMount.bone_pos(rig.skel, f + "Foot").y)
		floors[full] = {}
		for f in FEET:
			floors[full][f] = [low[f][0], low[f][1] - low[f][0]]
	rig.set_game_layers(true)
	p.set_physics_process(true)

func _height(foot: String) -> float:
	var f: Array = floors[p.rig._cur_anim][foot]
	return minf(_toe(foot).y, GunMount.bone_pos(p.rig.skel, foot + "Foot").y - f[1]) - f[0]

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

## Acompanha os pés nos ossos até juntar `count` contatos e devolve os contatos.
func _contacts(at: Vector3, count: int, reload := false) -> Array:
	var armed := {"Left": false, "Right": false}
	var out: Array = []
	var first := Engine.get_process_frames()
	while out.size() < count and Engine.get_process_frames() - first < 900:
		await _hold(at, reload)
		for f in FEET:
			var h := _height(f)
			if h > HIGH:
				armed[f] = true
			elif h < TOUCH and armed[f]:
				armed[f] = false
				# os ossos vistos agora são os do quadro que acabou
				out.append({"frame": Engine.get_process_frames() - 1, "foot": f})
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
		# nenhum som sem contato (dentro da janela medida)
		var lone := 0
		for i in steps.size():
			if not matched.has(i) and steps[i]["frame"] > touches[0]["frame"] + 1 and steps[i]["frame"] < touches[-1]["frame"] - 1:
				lone += 1
		check(lone == 0, "%s: nenhum som sem contato (%d)" % [label, lone])
		print("  %-32s %d contatos, pior diferença %d quadro(s)" % [label, touches.size(), worst])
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
		var at := Vector3(g.x - g.z - 1.5, 0, g.y)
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

## O atirador e o piloto usam o mesmo boneco (e a mesma biblioteca): a pista é uma só e eles não fazem som.
func _test_others() -> void:
	var other := SoldierRig.new()
	main.world.add_child(other)
	RescuePuppet.make(other)
	var told: Array = []
	other.footstep.connect(func(f: String) -> void: told.append(f))
	steps.clear()
	other.anim.play(other._an("Run"))
	await _frames(100)
	check(steps.is_empty(), "o boneco do atirador e do piloto não faz passo (%d)" % steps.size())
	check(told.size() >= 3, "(a animação dele anda: %d avisos, ninguém ouvindo)" % told.size())
	for n in ["Run", "Run_Back", "Run_Left", "Run_Right"]:
		var a := other.anim.get_animation(other._an(n))
		var tracks := 0
		var keys := 0
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_METHOD:
				tracks += 1
				keys += a.track_get_key_count(i)
		check(tracks == 1 and keys == 2, "%s: uma pista de passo com 2 marcas, mesmo com vários bonecos (%d, %d)" % [n, tracks, keys])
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
	check(run - walk >= 1.0 and run - walk <= 3.0, "andando, uns 2 dB abaixo do Shift (%.1f)" % (run - walk))
	print("  abaixo do tiro da M4 (%.1f dB): com Shift %.1f dB, andando %.1f dB" % [m4, m4 - run, m4 - walk])
