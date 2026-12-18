extends SceneTree
# Fotos do Abominação para aprovar.
# Uso: godot --path . -s res://tools/boss_shots.gd -- <pasta_saida> <cena>   (precisa de janela)
#      godot --headless --path . -s res://tools/boss_shots.gd -- comparar <a.png> <b.png>
# Cenas: chao (o piso de cima, parado, para conferir que ele não mudou),
#        limpo (o mesmo piso depois de a terra abrir e sumir: tem de sair igual),
#        terra (6 momentos da terra se abrindo), luta (rugido, investida, tonto, caído, cratera),
#        anim <nome> (quadros de lado a cada 0,2 s de uma animação dele),
#        rei_anim <nome> (o mesmo para o Rei dos Esporos, a cada 0,1 s).
# Rodar as cenas do jogo com --fixed-fps 60, para os momentos saírem sempre iguais.

const SIZE := Vector2i(1600, 900)
const FLOOR_AT := Vector3(6, 0, 6)
const FLOOR_HEIGHT := 14.0
const FLOOR_HOUR := 3
const GROUND_TIMES: Array[float] = [0.3, 0.7, 0.95, 1.4, 2.6, 4.5] # segundos depois de a terra começar
const ARRIVAL_SEED := 11 # o boss nasce sempre no mesmo lugar nas fotos

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "comparar":
		_compare(args[1], args[2])
		return
	if args.size() > 0:
		out_dir = args[0]
	var scene := args[1] if args.size() > 1 else "chao"
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	if scene == "anim" or scene == "rei_anim":
		await _anim(args[2] if args.size() > 2 else "Walk", scene == "rei_anim")
		print("fotos salvas em ", out_dir)
		quit()
		return
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	if scene == "terra" or scene == "luta": # com a câmera do jogo
		if scene == "terra":
			await _ground_scene()
		else:
			await _fight_scene()
		print("fotos salvas em ", out_dir)
		quit()
		return
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 200.0
	main.world.add_child(cam)
	match scene:
		"chao":
			await _floor()
		"limpo":
			var ground := GroundBreak.new()
			main.world.add_child(ground)
			ground.start(main, FLOOR_AT, AbominacaoLook.TARGET_HEIGHT, 7)
			await create_timer(3.6).timeout
			ground.clear()
			await create_timer(GroundBreak.FADE_TIME + 0.5).timeout
			await _floor()
		_:
			printerr("cena desconhecida: ", scene)
			quit(1)
			return
	print("fotos salvas em ", out_dir)
	quit()

## O piso visto de cima, com tudo o que se mexe desligado, para comparar antes e depois.
func _floor() -> void:
	main.arena.lighting.set_hour(FLOOR_HOUR)
	main.arena.lighting.set_process(false) # o poste que pisca
	main.arena.lighting.fireflies.visible = false
	for grains in main.arena.find_children("*", "CPUParticles3D", true, false): # a poeira no ar
		(grains as CPUParticles3D).visible = false
	main.player.visible = false
	main.hud.visible = false
	cam.make_current()
	cam.global_position = FLOOR_AT + Vector3(0, FLOOR_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	await _save("chao", 30)

# ---------------- o jogo de verdade ----------------

func _start_fight() -> void:
	main.start_boss_test(3)
	main.boss_fight._rng.seed = ARRIVAL_SEED
	_place(Vector3.ZERO)

## Põe o soldado ali, olhando para cima da tela, já com a câmera em cima.
func _place(at: Vector3) -> void:
	main.player.global_position = at
	main._cam_pos = at
	main.auto_aim = at + Vector3(0, Player.GUN_HEIGHT, -8)

## Passa n quadros sem deixar o soldado morrer (o modo imortal escreveria na tela).
func _run(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await process_frame

func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))

func _ground_scene() -> void:
	_start_fight()
	while main.boss_fight.ground == null:
		await _run(1)
	var done := 0
	for i in GROUND_TIMES.size():
		var frame := roundi(GROUND_TIMES[i] * 60.0)
		await _run(frame - done)
		done = frame
		await _shot("terra_%d" % (i + 1))

func _fight_scene() -> void:
	_start_fight()
	while main.boss_fight.boss == null:
		await _run(1)
	var boss: Abominacao = main.boss_fight.boss
	boss.charge_cd = 99.0
	await _run(216) # a cratera assentada, sem ele na frente
	boss.set_physics_process(false)
	boss.visible = false
	_place(main.boss_fight.ground.global_position + Vector3(1.5, 0, 3.0))
	await _run(30)
	await _shot("cratera")
	boss.visible = true
	boss.set_physics_process(true)

	_place(Vector3(2, 0, 2))
	boss.global_position = Vector3(-2.5, 0, -2.5)
	boss.start_walking()
	boss.charge_cd = 99.0
	await _run(60)
	boss._start_warn()
	await _run(30)
	await _shot("rugido")
	await _run(52)
	await _shot("investida")

	_place(Vector3(5, 0, -11)) # o carro fica atrás do soldado: a investida termina nele
	boss._end_charge("walk")
	boss.charge_cd = 99.0
	boss.global_position = Vector3(5, 0, -6)
	await _run(20)
	boss._start_warn()
	for i in 300:
		if boss.is_dazed():
			break
		await _run(1)
	await _run(36)
	await _shot("tonto")

	_place(Vector3(0, 0, -3))
	boss.global_position = Vector3(-1.5, 0, -7)
	boss.take_damage(99999.0, Vector3.FORWARD, boss.global_position + Vector3(0, 1.5, 0))
	await _run(int(boss._length("Death") * 60.0) + 30)
	await _shot("caido")

# ---------------- animação de lado ----------------

func _anim(n: String, rei := false) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.36, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	stage.add_child(sun)
	var model := ReiLook.build() if rei else AbominacaoLook.build()
	stage.add_child(model)
	var side := Camera3D.new()
	side.fov = 40.0 if rei else 35.0
	stage.add_child(side)
	if rei: # 3 m de altura e braços que sobem a 4,3 m no tapa
		side.look_at_from_position(Vector3(10, 2.2, 0), Vector3(0, 1.9, 0))
	else:
		side.look_at_from_position(Vector3(7, 1.5, 0), Vector3(0, 1.35, 0))
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var full := ReiLook.anim_name(n) if rei else AbominacaoLook.anim_name(n)
	var step := 0.1 if rei else 0.2
	player.play(full)
	player.speed_scale = 0.0
	var i := 0
	while i * step < player.get_animation(full).length:
		player.seek(i * step, true)
		await _save("%s_%02d" % [n.to_lower(), i], 2)
		i += 1

func _save(shot: String, frames: int) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))

## A maior diferença de cor (0 a 255) entre duas fotos.
func _compare(a_path: String, b_path: String) -> void:
	var a := Image.load_from_file(a_path)
	var b := Image.load_from_file(b_path)
	if a == null or b == null or a.get_size() != b.get_size():
		printerr("fotos ausentes ou de tamanhos diferentes")
		quit(1)
		return
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da := a.get_data()
	var db := b.get_data()
	var worst := 0
	for i in da.size():
		worst = maxi(worst, absi(da[i] - db[i]))
	print("maior diferença: %d" % worst)
	quit()
