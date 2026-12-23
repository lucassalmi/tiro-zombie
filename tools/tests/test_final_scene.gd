extends "res://tools/tests/test_base.gd"
## A cena final: a entrada, o corte, a horda, os tiros, o fim em "VOCÊ FOI RESGATADO"/"VOCÊ SOBREVIVEU", o Enter, o recomeço no
## meio, e o recorde 8.
## Rodar com: --fixed-fps 60

const RECORD := "user://teste_cena_final.txt"
const FEET_CLEAR := 1.2 # m dos pés do atirador sentado: nenhum vivo chega mais perto
const AIM_MAX_DEG := 12.0 # entre o cano e a linha da bala
const THREAT_UNTIL := FinalScene.THREAT_UNTIL # a conta da cena: até os pés passarem da cabeça (1,75) + FEET_CLEAR

var main: Node
var p: Player
var scene: FinalScene
var _steps: Array = [] # {t, climbing, db, d}: cada passo que saiu na cena

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = RECORD # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main # o Enter recarrega a cena atual
	main.record_enabled = true # o _ready o desliga em teste
	p = main.player
	await _frames(5)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _stop_pool() -> void:
	for s in main.sfx._pool3d:
		(s as AudioStreamPlayer3D).stop()

## Pousa o helicóptero no canto e leva o soldado à porta: a cena final começa.
func _begin(corner: int, before_end := Callable()) -> void:
	Engine.time_scale = 1.0
	_clear_zombies()
	main.start_rescue_test(corner)
	main.pending = 0
	_clear_zombies()
	TestImmortal.set_on(p, true)
	p.controls_locked = false
	await _frames(2)
	main.campaign.rescue_left = 0.0
	await _frames(3) # pousa
	while main.arena.lighting.is_changing():
		await process_frame
	if before_end.is_valid():
		before_end.call()
	main.start_ending()
	scene = main.final_scene
	await _frames(1)

## Anda a cena até o segundo `t` dela, em passos de 1/10 s (as tomadas e os tiros acontecem na hora certa).
func _run_to(t: float) -> void:
	Engine.time_scale = 6.0
	var guard := 0
	while is_instance_valid(scene) and scene.t < t and not scene._ended and guard < 4000:
		await process_frame
		guard += 1
	Engine.time_scale = 1.0

func _dead_in_horde() -> int:
	var n := 0
	for z in main.zombies_node.get_children():
		if z is Zombie and (z as Zombie).state == "dead":
			n += 1
	return n

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	if FileAccess.file_exists(RECORD):
		DirAccess.remove_absolute(RECORD)
	await _new_main()
	await _test_entry()
	await _test_cut()
	await _test_horde_and_shots()
	await _test_takeoff()
	await _test_end()
	await _test_restart_in_the_middle()
	await _test_restart_before_cut()
	await _test_two_primaries()
	await _test_cameras_every_corner()
	await _test_seated_guard()
	_test_record_label()
	finish()

func _test_entry() -> void:
	var note := func(n: String, _positional: bool) -> void:
		if n.begins_with("step_") and main.final_scene != null:
			var sc: FinalScene = main.final_scene
			var pool = main.sfx.get("_step_pool")
			var next = main.sfx.get("_step_next")
			if pool == null:
				pool = main.sfx._pool
				next = main.sfx._next
			_steps.append({"t": sc.t, "climbing": sc._climbing, "db": (pool[(next - 1 + pool.size()) % pool.size()] as AudioStreamPlayer).volume_db,
				"d": sc.cam.global_position.distance_to(p.global_position)})
	main.sfx.played.connect(note)
	await _begin(0)
	check(main.in_ending and scene != null, "a cena começou")
	check(main.campaign.state == "ending", "a campanha está em 'ending' (%s)" % main.campaign.state)
	check(not main.hud.visible, "o HUD some")
	check(p.controls_locked and p.untouchable, "o soldado fica parado e intocável")
	check(main.rescue != null and main.rescue.gunner == null, "o resgate entregou o atirador à cena")
	check(is_instance_valid(scene.overlay), "a faixa de cinema existe")
	main.start_ending()
	check(main.final_scene == scene, "chamar de novo não refaz a cena")

func _test_cut() -> void:
	await _run_to(0.2)
	var rest: Transform3D = ArenaLayout.heli_rest(0)
	check(scene._cut_done, "o corte aconteceu")
	var loose := 0
	for n in main.world.get_children():
		if n is Pickup or n is Grenade:
			loose += 1
	check(loose == 0, "sem pickups nem granadas soltos (%d)" % loose)
	check(main.zombies_node.get_child_count() == FinalScene.HORDE_A, "a horda da chegada tem %d (%d)" % [FinalScene.HORDE_A, main.zombies_node.get_child_count()])
	check(scene.cam.current, "a câmera da cena é a atual")
	check(main.listener.global_position.distance_to(scene.cam.global_position) < 0.01, "o som é ouvido da câmera")
	var want := (rest * RescuePuppet.root_xf(Helicopter.CLIMB_ROOT + Vector3(FinalScene.RUN_FROM, 0, 0), Helicopter.CLIMB_GIRO)).origin
	check(p.global_position.distance_to(want) < 1.2, "o soldado começa a 6,8 m da porta (%s)" % str(p.global_position))
	check(is_equal_approx(main.arena.lighting.env.fog_density, FinalScene.FOG_CINEMA), "a névoa de cinema")
	check(main.pending == 0, "nada de fila de infectados")

func _test_horde_and_shots() -> void:
	var kills_before: int = main.campaign.phase_kills
	await _run_to(FinalScene.TURN_BACK + 0.1)
	check(_dead_in_horde() >= 1, "o atirador de pé derrubou alguém da horda (%d)" % _dead_in_horde())
	check(main.campaign.phase_kills == kills_before, "as mortes da cena não contam")
	check(main.pending == 0, "as mortes da cena não chamam mais infectados")
	await _run_to(FinalScene.GSUB + 7.0)
	check(main.final_scene._climbing, "o soldado subiu")
	var running := _steps.filter(func(s: Dictionary) -> bool: return not s["climbing"])
	check(running.size() >= 3, "a corrida até o helicóptero tem passo (%d)" % running.size())
	check(_steps.size() == running.size(), "subindo, sentado, nenhum passo (%s)" % str(_steps.map(func(s: Dictionary) -> float: return s["t"])))
	# como o tiro da cena, o passo cai com a distância à câmera e fica a mesma folga abaixo da M4
	var trim: float = DoorGunner.SOUND_DB - Weapons.TABLE["rifle"]["volume"]
	var off := running.filter(func(s: Dictionary) -> bool:
		var want: float = Player.STEP_SPRINT_DB + trim - 20.0 * log(maxf(1.0, s["d"] / 6.0)) / log(10.0)
		return absf(s["db"] - want) > 0.5)
	check(off.is_empty(), "o passo da cena cai com a distância à câmera (%s)" % str(off.map(func(s: Dictionary) -> String: return "%.1f dB a %.1f m" % [s["db"], s["d"]])))
	check(_dead_in_horde() >= 3, "o atirador sentado também derruba (%d)" % _dead_in_horde())

func _test_takeoff() -> void:
	await _run_to(FinalScene.LIFT0 + 1.0)
	check(scene.heli.global_position.y > ArenaLayout.heli_rest(0).origin.y + 0.5, "o helicóptero decolou")
	# a horda corre para baixo dele
	var under := 0
	var hull: Vector3 = scene.heli.global_transform.origin
	for z in main.zombies_node.get_children():
		if z is Zombie and (z as Zombie).state != "dead" and Vector2(z.global_position.x - hull.x, z.global_position.z - hull.z).length() < 8.0:
			under += 1
	check(under >= 3, "a horda corre para baixo do helicóptero (%d)" % under)
	check(scene.cam.far >= 400.0, "a câmera enxerga longe")

func _test_end() -> void:
	main.start_phase(1) # limpa antes de começar outra
	await _begin(1)
	await _run_to(FinalScene.BOMB0 - 0.2)
	check(main.campaign.state == "ending", "antes do fim a campanha ainda não acabou")
	var white_before: float = scene.overlay.white
	await _run_to(FinalScene.BOMB0 + 0.05)
	check(scene.bombing != null and main.campaign.state == "ending", "no corte o bombardeio começa e a campanha ainda não acabou")
	var wait0 := Time.get_ticks_msec()
	while not scene._ended and Time.get_ticks_msec() - wait0 < 90000:
		await process_frame
	check(scene._ended, "o bombardeio termina na cena")
	await _frames(2)
	check(main.campaign.state == "won", "no corte para o fim a campanha acabou")
	check(main.best_phase == 0 and FileAccess.get_file_as_string(RECORD) == str(Phases.count() + 1), "grava o recorde 8 (%s)" % FileAccess.get_file_as_string(RECORD))
	check(scene.overlay.white > 0.9, "a tela vai a branco")
	check(not scene.enter_ready(), "o Enter ainda não vale")
	# Esc nunca pausa
	Input.action_press("pause")
	await _frames(2)
	Input.action_release("pause")
	await _frames(2)
	check(not get_root().get_tree().paused, "Esc não pausa a cena")
	# Enter antes da dica não recomeça
	var old := main
	Input.action_press("restart")
	await _frames(2)
	Input.action_release("restart")
	await _frames(2)
	check(is_instance_valid(old) and old == main, "Enter antes da dica não faz nada")
	# a dica
	var t0 := Time.get_ticks_msec()
	while not scene.enter_ready() and Time.get_ticks_msec() - t0 < 12000:
		await process_frame
	check(scene.enter_ready(), "a dica aparece")
	check(scene.overlay.first > 0.99 and scene.overlay.second > 0.99, "as duas frases inteiras")
	check(p.controls_locked, "o soldado continua travado")
	Input.action_press("restart")
	await _frames(2)
	Input.action_release("restart")
	await _frames(10)
	check(not is_instance_valid(old), "Enter depois da dica recomeça")
	check(Engine.time_scale == 1.0, "o tempo volta ao normal")
	check(current_scene != null and current_scene.in_menu, "depois da vitória aparece o menu")
	MainMenu.done = true
	if current_scene != null:
		current_scene.queue_free()
	await process_frame
	await _new_main()

func _test_restart_in_the_middle() -> void:
	for t in [FinalScene.CLIMB + 0.5, FinalScene.SHOTS[5] + 0.5]:
		await _begin(2)
		await _run_to(t)
		main.start_phase(1)
		await _frames(2)
		check(main.final_scene == null and not main.in_ending, "recomeçar em %.1f s desfaz a cena" % t)
		check(is_equal_approx(Engine.time_scale, 1.0), "o tempo normal")
		check(main.cam.current and main.hud.visible, "a câmera e o HUD do jogo voltam")
		check(p.visible and p.collision_layer == 2, "o soldado volta inteiro")
		check(not p.untouchable and not p.controls_locked, "o soldado volta tocável e solto")
		check(main.zombies_node.get_child_count() == 0, "sem restos da horda")

## Recomeçar enquanto as faixas ainda entram (antes do corte): o soldado volta solto e tocável.
func _test_restart_before_cut() -> void:
	await _begin(1)
	check(not scene._cut_done and p.controls_locked, "antes do corte o soldado está travado")
	main.start_phase(1)
	await _frames(3)
	check(not p.controls_locked and not p.untouchable, "recomeçar antes do corte devolve o soldado solto e tocável")
	check(main.final_scene == null and main.hud.visible, "e o HUD volta")

## Com duas principais, a cena usa só a M4; ao desfazer, voltam as duas com a munição de antes.
func _test_two_primaries() -> void:
	main.start_phase(1)
	await _begin(1, func() -> void:
		p.set_primaries(["ak", "rifle"], "ak")
		p.ammo["ak"] = 7
		p.reserve["ak"] = 11
		p.ammo["rifle"] = 3
		p.reserve["rifle"] = 13)
	await _run_to(0.2)
	check(scene._cut_done and p.primaries == (["rifle"] as Array[String]) and p.weapon == "rifle", "na cena só a M4 (%s)" % str(p.primaries))
	main.start_phase(1)
	await _frames(2)
	check(p.primaries == (["ak", "rifle"] as Array[String]) and p.primary == "ak" and p.weapon == "ak", "ao voltar, as duas, com a AK na mão (%s, %s)" % [str(p.primaries), p.weapon])
	check(p.ammo["ak"] == 7 and p.reserve["ak"] == 11 and p.ammo["rifle"] == 3 and p.reserve["rifle"] == 13, "com a munição de antes")
	p.set_primaries(["rifle"])

## A tomada 5 funciona nos 4 cantos: o helicóptero fica no meio da imagem.
func _test_cameras_every_corner() -> void:
	for c in 4:
		main.start_phase(1)
		await _begin(c)
		await _run_to(FinalScene.SHOTS[5] + 0.3)
		var target: Vector3 = scene.heli.global_transform * Vector3(0, 2.0, 0)
		var look: Vector3 = scene.cam.global_transform.basis * Vector3(0, 0, -1)
		var want := (target - scene.cam.global_position).normalized()
		check(look.dot(want) > 0.9, "tomada 5, canto %d: câmera olha para o helicóptero (%.3f)" % [c, look.dot(want)])
		check(scene.cam.global_position.distance_to(scene.heli.global_transform.origin) > 3.0, "canto %d: a câmera fica longe" % c)
	main.start_phase(1)

## Na subida o atirador sentado só atira em quem ameaça encostar: nos 4 cantos ninguém vivo chega aos pés dele nem ao
## helicóptero, o cano aponta para onde a bala vai e a horda continua correndo para baixo.
func _test_seated_guard() -> void:
	for c in 4:
		main.start_phase(1)
		seed(3)
		await _begin(c)
		var kills_before: int = main.campaign.phase_kills
		var shots: Array = [] # [t, ângulo, é ameaça]
		if scene.has_signal("gunner_fired"):
			scene.connect("gunner_fired", _on_shot.bind(shots))
		var nearest := 99.0
		var nearest_t := 0.0
		var in_hull := 0
		var under := -1
		while scene.t < 20.9:
			await process_frame
			if scene.t < 13.3:
				continue
			var sk: Skeleton3D = scene.gunner.skel
			var feet := [GunMount.bone_pos(sk, "LeftToeBase"), GunMount.bone_pos(sk, "RightToeBase")]
			var alive_near := 0
			for z: Zombie in scene._horde:
				if not is_instance_valid(z) or z.state == "dead":
					continue
				for f: Vector3 in feet:
					var d := f.distance_to(z.global_position + Vector3(0, clampf(f.y, 0.0, 1.75), 0))
					if d < nearest:
						nearest = d
						nearest_t = scene.t
				var head := scene.heli.global_transform.affine_inverse() * (z.global_position + Vector3(0, 1.75, 0))
				if absf(head.x) < 1.7 and head.z > -5.1 and head.z < 2.2 and head.y > 0.0:
					in_hull += 1
				var h := scene.heli.global_position
				if Vector2(z.global_position.x - h.x, z.global_position.z - h.z).length() < 8.0:
					alive_near += 1
			if under < 0 and scene.t >= FinalScene.LIFT0 + 1.0:
				under = alive_near
		check(nearest >= FEET_CLEAR, "canto %d: ninguém vivo a menos de %.1f m dos pés (%.2f m em t=%.2f)" % [c, FEET_CLEAR, nearest, nearest_t])
		check(in_hull == 0, "canto %d: ninguém vivo encosta no helicóptero (%d quadros)" % [c, in_hull])
		check(under >= 3, "canto %d: a horda ainda corre para baixo (%d)" % [c, under])
		check(main.campaign.phase_kills == kills_before, "canto %d: as mortes não contam" % c)
		var late := shots.filter(func(s: Array) -> bool: return s[0] >= FinalScene.LIFT0)
		var idle := late.filter(func(s: Array) -> bool: return not s[2]).size()
		var worst := 0.0
		for s: Array in shots:
			worst = maxf(worst, s[1])
		check(idle == 0, "canto %d: depois da decolagem só atira em ameaça (%d tiros, %d à toa)" % [c, late.size(), idle])
		check(not shots.is_empty() and worst <= AIM_MAX_DEG, "canto %d: o cano aponta para a bala (pior %.1f°)" % [c, worst])
		print("canto %d: pé %.2f m (t %.2f), %d tiros sentado, %d depois de LIFT0, %d mortos na horda, %d por perto, cano %.1f°" % [c, nearest, nearest_t, shots.size(), late.size(), _dead_in_horde(), under, worst])
	main.start_phase(1)

## Um tiro do atirador sentado: o ângulo do cano com a linha até o peito do alvo, e se o alvo ainda chegaria a tempo.
func _on_shot(z: Zombie, shots: Array) -> void:
	if scene.t < FinalScene.GSUB:
		return
	if z == null:
		shots.append([scene.t, 180.0, false])
		return
	var muzzle: Vector3 = scene.gunner_gun.muzzle()
	var line := z.global_position + Vector3(0, 1.25, 0) - muzzle
	var sk: Skeleton3D = scene.gunner.skel
	var foot := GunMount.bone_pos(sk, "LeftToeBase").lerp(GunMount.bone_pos(sk, "RightToeBase"), 0.5)
	var d := Vector2(z.global_position.x - foot.x, z.global_position.z - foot.z).length()
	var threat := (d - FEET_CLEAR) / z.speed <= THREAT_UNTIL - scene.t + 0.4 # 0,4: o alvo é escolhido um pouco antes
	shots.append([scene.t, rad_to_deg(scene.gunner_gun.gun.global_basis.x.angle_to(line)), threat])

func _test_record_label() -> void:
	check(HudLogic.record_label(8) == "RESGATADO", "o recorde 8 se chama RESGATADO (%s)" % HudLogic.record_label(8))
