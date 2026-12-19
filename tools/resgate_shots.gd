extends SceneTree
# Fotos e medidas do resgate e da cena final, para o Lucas aprovar.
# Uso: godot --path . --fixed-fps 60 -s res://tools/resgate_shots.gd -- <pasta_saida> [<cena>] [<canto>]   (precisa de janela)
# Cenas: chegada, pouso, seta_fora, atirador_perto, descendo, fita_relogio, fita_corra, morte_antes, morte_depois,
#        tomada_0 a tomada_5, bombardeio, clarao, fim, todas (padrão: tira todas as fotos, uma de cada).
#        peso_250 (o quadro em que o 250º morre e o helicóptero é montado) e peso (a cena final inteira, ao vivo):
#        as duas medidas rodam SEM --fixed-fps e escrevem o resultado em <pasta_saida>/<cena>.txt.
# Cantos: 0 = (+,+), 1 = (+,-), 2 = (-,-), 3 = (-,+). O padrão é o 0.

const SIZE := Vector2i(1600, 900)
const ALL := ["chegada", "pouso", "seta_fora", "atirador_perto", "descendo", "fita_relogio", "fita_corra", "morte_antes",
	"morte_depois", "tomada_0", "tomada_1", "tomada_2", "tomada_3", "tomada_4", "tomada_5", "bombardeio", "clarao", "fim"]
## O meio de cada tomada da cena final (segundos da cena)
const SHOT_MIDDLES := [2.4, 7.5, 11.9, 15.2, 18.8, 22.8]
const SIDE_CAM := Vector3(7.5, 2.4, -6.0) # no espaço do helicóptero: de lado, a uns 6 m da porta

var out_dir := "user://"
var main: Node
var p: Player
var corner := 0

func _initialize() -> void:
	GraphicsSettings.capped = false # as medidas de quadros/s precisam da placa solta
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var which := args[1] if args.size() > 1 else "todas"
	corner = int(args[2]) if args.size() > 2 else 0
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	var list: Array = ALL if which == "todas" else [which]
	for scene: String in list:
		await _new_main()
		match scene:
			"peso_250":
				await _weight_250()
			"peso":
				await _weight_scene()
			_:
				await _photo(scene)
		main.queue_free()
		await process_frame
	print("fotos e medidas salvas em ", out_dir)
	quit()

func _new_main() -> void:
	Engine.time_scale = 1.0
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos_resgate.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	p = main.player

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _clear_zombies() -> void:
	for z in main.get_tree().get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _begin_rescue() -> void:
	main.start_rescue_test(corner)
	main.pending = 0
	_clear_zombies()
	TestImmortal.set_on(p, true)
	p.controls_locked = false
	HudLogic.controls_seen = true
	main.hud.logic.controls_t = 0.0
	await _frames(2)

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%s_canto%d.png" % [name, corner]))

func _land() -> void:
	main.campaign.rescue_left = 0.0
	await _frames(3)

## O soldado a uns 4,5 m da porta, de frente para ela (a foto do pouso mostra o helicóptero junto).
func _near_door() -> void:
	var rest := ArenaLayout.heli_rest(corner)
	var door: Vector3 = main.rescue.heli.door_point()
	var out := rest.basis * Vector3.RIGHT
	p.global_position = Vector3(door.x, 0, door.z) + out * 4.5
	await _frames(2)

## A cena final, andada até o segundo `t`.
func _final_to(t: float) -> void:
	await _begin_rescue()
	await _land()
	main.start_ending()
	var scene: FinalScene = main.final_scene
	Engine.time_scale = 6.0
	var guard := 0
	while is_instance_valid(scene) and scene.t < t and not scene._ended and guard < 6000:
		await process_frame
		guard += 1
	Engine.time_scale = 1.0
	await _frames(2)

func _photo(scene: String) -> void:
	match scene:
		"chegada":
			await _begin_rescue()
			main.campaign.rescue_left = 12.0
			await _frames(90)
			await _save(scene)
		"pouso":
			await _begin_rescue()
			await _land()
			await _near_door()
			await _frames(60)
			await _save(scene)
		"seta_fora":
			await _begin_rescue()
			var rest := ArenaLayout.heli_rest(corner)
			p.global_position = Vector3(-rest.origin.x * 0.8, 0, -rest.origin.z * 0.8)
			main.campaign.rescue_left = 30.0
			await _frames(30)
			await _save(scene)
		"atirador_perto", "descendo":
			await _begin_rescue()
			main.campaign.rescue_left = 8.0 if scene == "atirador_perto" else 0.0
			if scene == "descendo":
				await _frames(20)
			else:
				await _frames(90)
			var rest := ArenaLayout.heli_rest(corner)
			var cam := Camera3D.new()
			main.world.add_child(cam)
			cam.fov = 45.0
			cam.look_at_from_position(rest * SIDE_CAM, rest * Vector3(2.0, 1.4, -0.4))
			cam.current = true
			await _frames(3)
			await _save(scene)
		"fita_relogio":
			await _begin_rescue()
			main.campaign.rescue_left = 45.0
			await _frames(30)
			await _save(scene)
		"fita_corra":
			await _begin_rescue()
			await _land()
			await _near_door()
			await _frames(30)
			await _save(scene)
		"morte_antes", "morte_depois":
			await _begin_rescue()
			TestImmortal.set_on(p, false)
			if scene == "morte_depois":
				await _land()
			else:
				main.campaign.rescue_left = 30.0
			p.take_damage(9999.0)
			await _frames(150)
			await _save(scene)
		"tomada_0", "tomada_1", "tomada_2", "tomada_3", "tomada_4", "tomada_5":
			await _final_to(SHOT_MIDDLES[int(scene.trim_prefix("tomada_"))])
			await _save(scene)
		"bombardeio":
			await _final_to(FinalScene.BOMB0 + 6.5)
			await _save(scene)
		"clarao":
			await _final_to(FinalScene.BOMB0 + 1.0)
			var b: FinalBombing = main.final_scene.bombing
			Engine.time_scale = 4.0
			var guard := 0
			while b.final_t < 0.0 and guard < 3000:
				await process_frame
				guard += 1
			Engine.time_scale = 1.0
			await _frames(25)
			await _save(scene)
		"fim":
			await _final_to(FinalScene.BOMB0 + 1.0)
			var s: FinalScene = main.final_scene
			Engine.time_scale = 4.0
			var guard := 0
			while not s.enter_ready() and guard < 6000:
				await process_frame
				guard += 1
			Engine.time_scale = 1.0
			await _frames(30)
			await _save(scene)
		_:
			push_error("cena desconhecida: " + scene)

## O quadro em que o 250º morre: a campanha entra em "rescue" e o helicóptero é montado.
func _weight_250() -> void:
	main.start_phase(Phases.count())
	_clear_zombies()
	await _frames(30)
	var t0 := Time.get_ticks_usec()
	main.campaign.skip_to_rescue()
	main._start_rescue(corner)
	var built := (Time.get_ticks_usec() - t0) / 1000.0
	await process_frame
	var first := (Time.get_ticks_usec() - t0) / 1000.0
	var text := "montar o resgate: %.1f ms (até o primeiro quadro depois: %.1f ms)\n" % [built, first]
	print(text)
	_write("peso_250.txt", text)

## A cena final inteira ao vivo (sem --fixed-fps): o pior quadro e a média de quadros por segundo.
func _weight_scene() -> void:
	await _begin_rescue()
	await _land()
	main.start_ending()
	var scene: FinalScene = main.final_scene
	var worst := 0.0
	var worst_at := 0.0
	var shots_ms := 0.0
	var shots_n := 0
	var bomb_ms := 0.0
	var bomb_n := 0
	var last := Time.get_ticks_usec()
	var guard := 0
	while is_instance_valid(scene) and not scene._ended and guard < 20000:
		await process_frame
		guard += 1
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if ms > worst:
			worst = ms
			worst_at = scene.t
		if scene.bombing != null:
			bomb_ms += ms
			bomb_n += 1
		else:
			shots_ms += ms
			shots_n += 1
	var text := "pior quadro: %.1f ms (cena em %.1f s)\nmédia das tomadas: %.1f quadros/s\nmédia do bombardeio: %.1f quadros/s\n" % [
		worst, worst_at, 1000.0 / maxf(shots_ms / maxf(shots_n, 1), 0.001), 1000.0 / maxf(bomb_ms / maxf(bomb_n, 1), 0.001)]
	print(text)
	_write("peso.txt", text)

func _write(file: String, text: String) -> void:
	var f := FileAccess.open(out_dir.path_join(file), FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
