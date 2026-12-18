extends SceneTree
# Teste de estresse: 90 zumbis perseguindo um soldado imortal que anda em círculo, sem atirar.
# Uso: godot --path . -s res://tools/stress_test.gd -- <arquivo_saida.txt>   (precisa de janela)

const CIRCLE_RADIUS := 8.0
const CIRCLE_SPEED := 0.35 # radianos por segundo (andar devagar)
const TARGET_ALIVE := 85
const WAIT_ALIVE_MAX := 40.0
const MEASURE_TIME := 10.0

var main: Node
var out_path := "user://stress.txt"
var _t := 0.0
var _angle := 0.0
var _measuring := false
var _measure_t := 0.0
var _fps_min := 9999
var _fps_sum := 0.0
var _fps_n := 0
var _alive_min := 9999

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.auto_aim = Vector3(0, 1.35, -10)
	# onda cheia já valendo: 90 infectados nascendo o mais rápido possível
	main.waves.start_next()
	main.waves.queue.resize(90)
	main.waves.queue.fill(Zombie.Kind.ROMERO)
	main.waves.total = 90

func _process(delta: float) -> bool:
	if main == null or main.player == null:
		return false
	_t += delta
	var p: Player = main.player
	p.health = p.max_health # imortal só neste teste
	_angle += CIRCLE_SPEED * delta
	p.global_position = Vector3(cos(_angle), 0, sin(_angle)) * CIRCLE_RADIUS
	var alive: int = main.alive_count()
	if not _measuring:
		if alive >= TARGET_ALIVE or _t > WAIT_ALIVE_MAX:
			_measuring = true
			print("medindo com %d zumbis vivos (t=%.1fs)" % [alive, _t])
		return false
	_measure_t += delta
	var fps := Engine.get_frames_per_second()
	_fps_min = mini(_fps_min, fps)
	_fps_sum += fps
	_fps_n += 1
	_alive_min = mini(_alive_min, alive)
	if _measure_t >= MEASURE_TIME:
		var txt := "alive_min=%d\nfps_min=%d\nfps_media=%.1f\n" % [_alive_min, _fps_min, _fps_sum / maxf(_fps_n, 1)]
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(txt)
		f.close()
		print(txt)
		quit()
	return false
