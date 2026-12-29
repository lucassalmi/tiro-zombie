extends SceneTree
# Medidor de desempenho (plano 10). Placa solta: sem vsync e sem trava de quadros.
# Uso (com janela): godot --path . [--rendering-driver d3d12|vulkan] -s res://tools/stress_test.gd -- <saida.txt> [a|b] [alta|media|baixa] [raio-x]
#   raio-x (plano 12, só medida): desliga uma coisa por vez: sem_animacao, sem_esbarrar, sem_caminho, sem_tiro, sem_poeira, com_vagalumes (liga os insetos da noite), com_fogo (3 poças de molotov sempre acesas na horda), com_estouros (4 estouradores estourando juntos a cada 2,5 s).
#   cena a: fase 7, 90 vivos, soldado andando em círculo, sem atirar.
#   cena b: fase 6 (noite, postes e lanterna), 90 vivos, a AK atirando sem parar na horda.

const CIRCLE_RADIUS := 8.0
const CIRCLE_SPEED := 0.35 # radianos por segundo (andar devagar)
const HORDE := 90
const TARGET_ALIVE := 85
const WAIT_ALIVE_MAX := 40.0
const SETTLE_TIME := 3.0 # com a horda pronta, espera os zumbis saírem do chão antes de medir
const MEASURE_TIME := 15.0
const WORST_PART := 0.01
const SEED := 20261219
const XRAY: Array[String] = ["", "sem_animacao", "sem_esbarrar", "sem_caminho", "sem_tiro", "sem_poeira", "com_vagalumes", "com_fogo", "com_estouros"]
const ZOMBIE_BIT := 4 # o valor de camada em que os infectados se esbarram
const PHASE_OF := {"a": 7, "b": 6}
## Quadros/s: o pior é o menor. Nos outros números o pior é o maior.
const NAMES: Array[String] = ["quadros_s", "placa_ms", "desenho_cpu_ms", "process_ms", "physics_ms", "chamadas", "primitivas", "objetos"]

var main: Node
var out_path := "user://stress.txt"
var scene_id := "a"
var xray := ""
var _t := 0.0
var _ready_t := -1.0
var _angle := 0.0
var _last_usec := 0
var _frame_ms: Array[float] = []
var _samples: Dictionary = {}
var _alive_min := 9999
var _shots := 0
var _ammo_before := -1
var _fire_at := 0.0 # próxima leva de poças ou de estouros

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		scene_id = args[1]
	assert(scene_id in PHASE_OF, "cena desconhecida: " + scene_id)
	seed(SEED)
	GraphicsSettings.capped = false
	if args.size() > 2:
		GraphicsSettings.current = GraphicsSettings.Quality[args[2].to_upper()]
	if args.size() > 3:
		xray = args[3]
		assert(xray in XRAY, "raio-x desconhecido: " + xray)
	await process_frame
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await process_frame
	m._spawn_rng.seed = SEED
	m.auto_aim = Vector3(0, 1.35, -10)
	m.start_phase(PHASE_OF[scene_id])
	m.pending = HORDE
	if scene_id == "b":
		m.player.give_primary("ak")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for n in NAMES:
		_samples[n] = [] as Array[float]
	main = m

func _process(delta: float) -> bool:
	var now := Time.get_ticks_usec()
	var frame_ms := float(now - _last_usec) / 1000.0
	_last_usec = now
	if main == null:
		return false
	_t += delta
	var p: Player = main.player
	p.health = p.max_health # imortal só neste teste
	_angle += CIRCLE_SPEED * delta
	p.global_position = Vector3(cos(_angle), 0, sin(_angle)) * CIRCLE_RADIUS
	var alive: int = main.alive_count()
	main.pending = maxi(main.pending, HORDE - alive) # a horda não diminui durante a medida
	if _ready_t < 0.0:
		if alive >= TARGET_ALIVE or _t > WAIT_ALIVE_MAX:
			_ready_t = _t
			print("horda pronta: %d vivos (t=%.1fs)" % [alive, _t])
		return false
	_apply_xray()
	if scene_id == "b" and xray != "sem_tiro":
		_shoot_horde(p)
	if _t - _ready_t < SETTLE_TIME:
		return false
	_sample(frame_ms)
	_alive_min = mini(_alive_min, alive)
	if _t - _ready_t >= SETTLE_TIME + MEASURE_TIME:
		_finish()
	return false

## Desliga a parte que se quer medir (os que nascem durante a medida também).
func _apply_xray() -> void:
	match xray:
		"sem_animacao":
			for z: Zombie in get_nodes_in_group("zombies"):
				z.anim.active = false
		"sem_esbarrar":
			for z: Zombie in get_nodes_in_group("zombies"):
				z.collision_mask &= ~ZOMBIE_BIT
		"sem_caminho":
			main.arena.navigation = null # o ChasePath anda reto sem a malha
		"sem_poeira":
			(main.arena.lighting.find_child("Dust", true, false) as Node3D).visible = false
		"com_vagalumes":
			main.arena.lighting.fireflies.visible = true
		"com_fogo":
			if _t >= _fire_at:
				_fire_at = _t + 5.5
				var at: Vector3 = main.player.global_position
				for off in [Vector3(-2.5, 0, -3.5), Vector3(0, 0, -4.0), Vector3(2.5, 0, -3.5)]:
					main.break_molotov(at + off)
		"com_estouros":
			if _t >= _fire_at:
				_fire_at = _t + 2.5
				var at: Vector3 = main.player.global_position
				for off in [Vector3(-3.0, 0, -3.5), Vector3(-1.0, 0, -4.0), Vector3(1.0, 0, -4.0), Vector3(3.0, 0, -3.5)]:
					main.spore_burst(at + off)

## A AK sem parar no infectado mais perto, com o pente sempre cheio.
func _shoot_horde(p: Player) -> void:
	var best: Node3D = null
	for z: Node3D in get_nodes_in_group("zombies"):
		if z.state != "rise" and z.state != "dead" and (best == null or z.global_position.distance_squared_to(p.global_position) < best.global_position.distance_squared_to(p.global_position)):
			best = z
	if best != null:
		main.auto_aim = best.global_position + Vector3(0, 1.35, 0)
	if _ammo_before >= 0 and p.ammo[p.weapon] < _ammo_before:
		_shots += _ammo_before - p.ammo[p.weapon]
	if p.ammo[p.weapon] < 8:
		p.refill_ammo()
	_ammo_before = p.ammo[p.weapon]
	Input.action_press("shoot")

func _sample(frame_ms: float) -> void:
	var rid := root.get_viewport_rid()
	var values: Array[float] = [
		frame_ms,
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		RenderingServer.viewport_get_measured_render_time_cpu(rid),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
	]
	_frame_ms.append(frame_ms)
	for i in NAMES.size():
		(_samples[NAMES[i]] as Array[float]).append(values[i])

func _mean(v: Array[float]) -> float:
	var total := 0.0
	for x in v:
		total += x
	return total / maxf(v.size(), 1.0)

## A média do 1% pior (os maiores valores).
func _worst(v: Array[float]) -> float:
	var sorted := v.duplicate()
	sorted.sort()
	var n := maxi(int(sorted.size() * WORST_PART), 1)
	return _mean(sorted.slice(sorted.size() - n))

func _finish() -> void:
	var lines := PackedStringArray()
	lines.append("cena=%s%s qualidade=%s driver=%s vivos_min=%d tiros=%d quadros=%d" % [scene_id, "" if xray.is_empty() else " " + xray, GraphicsSettings.Quality.find_key(GraphicsSettings.current), RenderingServer.get_current_rendering_driver_name(), _alive_min, _shots, _frame_ms.size()])
	for name in NAMES:
		var v: Array[float] = _samples[name]
		var mean := _mean(v)
		var worst := _worst(v)
		if name == "quadros_s": # guardado em ms por quadro
			mean = 1000.0 / maxf(mean, 0.001)
			worst = 1000.0 / maxf(worst, 0.001)
		lines.append("%s media=%.2f pior1=%.2f" % [name, mean, worst])
	var txt := "\n".join(lines) + "\n"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	print(txt)
	main = null
	quit()
