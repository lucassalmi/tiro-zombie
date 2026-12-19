extends SceneTree
# Fotos do Abominação para aprovar.
# Uso: godot --path . -s res://tools/boss_shots.gd -- <pasta_saida> <cena>   (precisa de janela)
#      godot --headless --path . -s res://tools/boss_shots.gd -- comparar <a.png> <b.png>
# Cenas: chao (o piso de cima, parado, para conferir que ele não mudou),
#        limpo (o mesmo piso depois de a terra abrir e sumir: tem de sair igual),
#        terra (6 momentos da terra se abrindo), luta (rugido, investida, tonto, caído, cratera),
#        anim <nome> (quadros de lado a cada 0,2 s de uma animação dele),
#        rei_anim <nome> (o mesmo para o Rei dos Esporos, a cada 0,1 s).
# Cenas do Rei dos Esporos (noite fechada, HUD ligado, 1600x900): rei_terra (6 momentos da terra), rei_nevoa (o soldado
#        mirando o Rei a 4 m), rei_perto (câmera a 2,5 m, normal e furioso), rei_bola_perto (a bola no meio do voo),
#        rei_luta (chamado, cuspe em 4 tempos, fúria, caído e RESTAM), rei_peso (fúria + 24 extras + 3 bolas, 5 s;
#        imprime a média de quadros/s: rodar SEM --fixed-fps), chao_nevoa (o piso com a névoa em volume ligada e
#        nenhuma nuvem: compare com `chao`, a diferença tem de ser no máximo 2).
# Rodar as cenas do jogo com --fixed-fps 60, para os momentos saírem sempre iguais.

const SIZE := Vector2i(1600, 900)
const FLOOR_AT := Vector3(6, 0, 6)
const FLOOR_HEIGHT := 14.0
const FLOOR_HOUR := 3
const GROUND_TIMES: Array[float] = [0.3, 0.7, 0.95, 1.4, 2.6, 4.5] # segundos depois de a terra começar
const ARRIVAL_SEED := 11 # o boss nasce sempre no mesmo lugar nas fotos
const GAME_SCENES: Array[String] = ["terra", "luta", "rei_terra", "rei_nevoa", "rei_luta", "rei_peso"] # com a câmera do jogo
const REI_HOUR := 6 # a noite fechada
const FIGHT_NEAR := 4.0 # o Rei a 4 m do soldado nas fotos do chamado, da fúria e da queda (aparece maior na tela)
const SPIT_DIST := 5.6 # ele só cospe de 5 m para longe
const WEIGHT_FRAMES := 300 # 5 s
const WEIGHT_EXTRAS := 24

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	GraphicsSettings.capped = false # as medidas de quadros/s precisam da placa solta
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
	if GAME_SCENES.has(scene):
		await _game_scene(scene)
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
		"chao_nevoa":
			main.arena.lighting.set_spore_fog(true) # ligada, sem nenhuma nuvem: o piso não pode mudar
			await _floor("chao_nevoa")
		"rei_perto":
			await _close_scene()
		"rei_bola_perto":
			await _ball_scene()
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
func _floor(shot := "chao") -> void:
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
	await _save(shot, 30)

# ---------------- o jogo de verdade ----------------

func _start_fight(n := 3) -> void:
	main.start_boss_test(n)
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

func _game_scene(scene: String) -> void:
	match scene:
		"terra":
			await _ground_scene()
		"luta":
			await _fight_scene()
		"rei_terra":
			await _ground_scene(6, "rei_terra")
		"rei_nevoa":
			await _fog_scene()
		"rei_luta":
			await _rei_fight_scene()
		"rei_peso":
			await _weight_scene()

func _ground_scene(n := 3, prefix := "terra") -> void:
	_start_fight(n)
	while main.boss_fight.ground == null:
		await _run(1)
	var done := 0
	for i in GROUND_TIMES.size():
		var frame := roundi(GROUND_TIMES[i] * 60.0)
		await _run(frame - done)
		done = frame
		await _shot("%s_%d" % [prefix, i + 1])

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

# ---------------- o Rei dos Esporos ----------------

## Espera o Rei sair do buraco e o põe andando, calmo (sem chamar nem cuspir sozinho).
func _rei_ready() -> ReiDosEsporos:
	_start_fight(6)
	while main.boss_fight.boss == null:
		await _run(1)
	var boss: ReiDosEsporos = main.boss_fight.boss
	while boss.state == "rise":
		await _run(1)
	boss.start_walking()
	_calm(boss)
	return boss

func _calm(boss: ReiDosEsporos) -> void:
	boss.summon_cd = 999.0
	boss.spit_cd = 999.0
	boss._offscreen_summon_left = 999.0

## Tira os infectados e as bolas que sobraram da foto anterior.
func _clear_scene() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	for s in get_nodes_in_group(SporeSpit.GROUP):
		s.free()

func _enrage(boss: ReiDosEsporos) -> void:
	boss.raged = true
	boss.aura.set_rage(true)
	SporeJets.set_rage(boss.model, true)

## O soldado mirando o Rei a 4 m: a lanterna passa pela névoa.
func _fog_scene() -> void:
	var boss := await _rei_ready()
	boss.set_physics_process(false)
	boss.global_position = Vector3(0, 0, -4.0)
	boss._play("Idle", 0.0)
	_place(Vector3.ZERO)
	await _run(90)
	await _shot("rei_nevoa")

## A câmera a 2,5 m do Rei, na altura do peito, ele parado: olhos, jatos e névoa. Depois o mesmo, furioso.
func _close_scene() -> void:
	var boss := await _rei_ready()
	boss.set_physics_process(false)
	main.player.visible = false
	main.hud.visible = false
	boss.global_position = Vector3(0, 0, -6.0)
	boss.rotation.y = PI # de frente para a câmera, que fica entre ele e o soldado
	boss._play("Idle", 0.0)
	await _run(60)
	_aim_close_camera(boss)
	await _save("rei_perto", 20)
	_enrage(boss)
	await _save("rei_perto_furioso", 60)

func _aim_close_camera(boss: ReiDosEsporos) -> void:
	cam.make_current()
	cam.global_position = boss.global_position + Vector3(0, 1.9, 2.5)
	cam.look_at(boss.global_position + Vector3(0, 2.15, 0))

## Uma bola no meio do voo, com o jogo pausado, vista de lado a 1,5 m.
func _ball_scene() -> void:
	main.arena.lighting.set_hour(REI_HOUR)
	main.player.visible = false
	main.hud.visible = false
	var spit := SporeSpit.new()
	spit.launch(main, Vector3(0, 3.0, -7.0), Vector3(0, 0, -1.5))
	await _run(30)
	paused = true
	cam.make_current()
	var at := spit.ball.global_position
	cam.global_position = at + Vector3(1.5, 0.25, 0)
	cam.look_at(at)
	await _save("rei_bola_perto", 6)
	paused = false

func _rei_fight_scene() -> void:
	var boss := await _rei_ready()
	_place(Vector3.ZERO)
	boss.global_position = Vector3(0, 0, -FIGHT_NEAR)
	await _call_shot(boss)
	await _spit_shots(boss)
	await _rage_shot(boss)
	await _fallen_shots(boss)

## O estouro das nuvens, com os extras começando a subir.
func _call_shot(boss: ReiDosEsporos) -> void:
	boss.summon_cd = 0.0
	while boss.state != "summon":
		await _run(1)
	while boss._t < ReiDosEsporos.SCREAM_BURST_TIME + 0.12:
		await _run(1)
	await _shot("rei_chamado")
	while boss.state == "summon":
		await _run(1)
	await _run(120)
	_clear_scene()
	_calm(boss)

## O círculo logo depois do tranco, a bola no meio do arco, o respingo e a nuvem em cima da poça.
func _spit_shots(boss: ReiDosEsporos) -> void:
	_place(Vector3.ZERO)
	boss.global_position = Vector3(0, 0, -SPIT_DIST)
	boss.spit_cd = 0.0
	while not boss._spit_released:
		await _run(1)
	await _run(8)
	await _shot("rei_cuspe_aviso")
	await _run(24)
	await _shot("rei_cuspe_voo")
	var spits := get_nodes_in_group(SporeSpit.GROUP)
	var spit: SporeSpit = spits[0] if not spits.is_empty() else null
	while spit != null and is_instance_valid(spit) and spit.stage == "flying":
		await _run(1)
	await _run(9)
	await _shot("rei_cuspe_respingo")
	await _run(90)
	await _shot("rei_cuspe_nuvem")
	_clear_scene()
	_calm(boss)

func _rage_shot(boss: ReiDosEsporos) -> void:
	_place(Vector3.ZERO)
	boss.global_position = Vector3(0, 0, -FIGHT_NEAR)
	boss.hp = ReiDosEsporos.MAX_HP * ReiDosEsporos.RAGE_AT - 1.0
	while boss.state != "rage":
		await _run(1)
	await _run(75)
	await _shot("rei_furioso")
	while boss.state == "rage":
		await _run(1)
	_calm(boss)

## Ele cai com extras vivos: "CAIU" e, 2 s depois, "RESTAM N INFECTADOS".
func _fallen_shots(boss: ReiDosEsporos) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		main.spawn_extra(Vector3(cos(a) * 5.0, 0.0, sin(a) * 5.0))
	_place(Vector3.ZERO)
	boss.global_position = Vector3(0, 0, -FIGHT_NEAR)
	boss.take_damage(99999.0, Vector3.FORWARD, boss.global_position + Vector3(0, 1.5, 0))
	await _run(114)
	await _shot("rei_caido")
	await _run(36)
	await _shot("rei_restam")

## O pior momento: fúria, 24 extras, 3 bolas e as nuvens, por 5 s. Imprime a média de quadros por segundo.
func _weight_scene() -> void:
	var boss := await _rei_ready()
	_place(Vector3.ZERO)
	boss.global_position = Vector3(0, 0, -6.0)
	_enrage(boss)
	boss.summon_cd = 0.0
	for i in WEIGHT_EXTRAS:
		var a := TAU * i / float(WEIGHT_EXTRAS)
		main.spawn_extra(Vector3(cos(a) * 9.0, 0.0, sin(a) * 9.0))
	var t0 := Time.get_ticks_usec()
	for i in WEIGHT_FRAMES:
		if i % 60 == 0:
			_three_balls(boss)
		await _run(1)
	var seconds := (Time.get_ticks_usec() - t0) / 1000000.0
	await _shot("rei_peso")
	print("rei_peso: %d extras, média de %.1f quadros por segundo (%d quadros em %.2f s)" % [BossFight.count_extras(self), WEIGHT_FRAMES / seconds, WEIGHT_FRAMES, seconds])

func _three_balls(boss: ReiDosEsporos) -> void:
	for at in ReiDosEsporos.fan_targets(boss.global_position, main.player.global_position, 3):
		SporeSpit.new().launch(main, boss.global_position + Vector3(0, 2.8, 0), at)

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
