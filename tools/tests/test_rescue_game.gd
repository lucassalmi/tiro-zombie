extends "res://tools/tests/test_base.gd"
## O começo do resgate dentro do jogo: o 250º da fase 7 abre a corrida de 60 s, a horda sobe até 450, o relógio
## respeita o Esc, e recomeçar (outra fase ou a loja) desfaz tudo.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_resgate_jogo.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(5)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Fecha a fase 7: o 250º cai.
func _close_seven() -> void:
	main.start_phase(7)
	main.pending = 0
	_clear_zombies()
	var z: Zombie = main._make_zombie(Vector3(10, 0, 10))
	main.campaign.phase_kills = Phases.get_phase(7)["goal"] - 1
	main._on_zombie_killed(z)
	_clear_zombies()

func _initialize() -> void:
	await process_frame
	await _new_main()
	await _test_start()
	await _test_horde()
	await _test_pause()
	await _test_restart()
	await _test_shortcut()
	await _test_gunner_calls_more()
	await _test_restart_after_landing()
	finish()

func _test_start() -> void:
	p.grenades = 1
	p.ammo[p.weapon] = 1
	p.health = 50.0
	main.hud.logic.message = ""
	_close_seven()
	var c: Campaign = main.campaign
	check(c.state == "rescue" and not main.shop_open and main._shop_wait < 0.0, "o 250º abre o resgate, sem loja")
	check(main.hud.logic.message == RescueRules.START_MESSAGE, "a faixa diz RESGATE EM 60s (%s)" % main.hud.logic.message)
	check(main.pending == RescueRules.START_CALL, "chama 12 (%d)" % main.pending)
	check(p.grenades == 3 and p.ammo[p.weapon] == Player.WEAPONS[p.weapon]["mag"], "granadas e pente cheios")
	check(is_equal_approx(p.health, 50.0), "a vida não enche")
	check(is_equal_approx(p.sprint_speed, 6.0) and not p.flashlight_on, "corrida 6,0 e lanterna apagada")
	TestImmortal.set_on(p, true) # daqui em diante a horda não mata o soldado
	await _frames(150)
	check(is_zero_approx(main.arena.lighting.lamps), "os postes apagam em uns 2 s (%.2f)" % main.arena.lighting.lamps)
	check(is_equal_approx(main.arena.lighting.lamps, 0.0) and not main.arena.lighting.is_changing(), "e a troca acabou")
	check(not is_equal_approx(DayCycle.hour(7)["lamps"], 0.0), "a tabela do DayCycle não foi mexida")

func _test_horde() -> void:
	_clear_zombies()
	main.pending = 400
	await _frames(900)
	check(main.alive_count() <= 90, "no máximo 90 vivos (%d)" % main.alive_count())
	check(main.alive_count() >= 75, "e a horda sobe (%d)" % main.alive_count())
	_clear_zombies()
	var c: Campaign = main.campaign
	main.pending = 0
	c.rescue_called = 0
	var z: Zombie = main._make_zombie(Vector3(10, 0, 10))
	var k: int = main.kills
	main._on_zombie_killed(z)
	check(main.kills == k + 1 and main.pending == 2 and c.rescue_called == 2, "cada morte soma 1 nas MORTES e chama 2")
	c.rescue_called = RescueRules.TOTAL - 1
	main.pending = 0
	main._on_zombie_killed(z)
	check(main.pending == 1 and c.rescue_called == RescueRules.TOTAL, "o total para em 450")
	main._on_zombie_killed(z)
	check(main.pending == 1, "depois de 450, ninguém mais")
	_clear_zombies()

func _test_pause() -> void:
	main.pending = 0
	var c: Campaign = main.campaign
	var before := c.rescue_left
	paused = true
	await _frames(120)
	check(is_equal_approx(c.rescue_left, before), "com o Esc o relógio do resgate não anda")
	paused = false
	await _frames(30)
	check(c.rescue_left < before, "despausado, o relógio anda")

func _test_restart() -> void:
	main.start_phase(3)
	var c: Campaign = main.campaign
	check(c.state == "fight" and is_equal_approx(p.sprint_speed, 7.8) and not p.flashlight_on and not p.untouchable, "start_phase(3) desfaz o resgate (anoitecendo: lanterna apagada)")
	check(main.arena.lighting.current == DayCycle.hour(3), "a luz é a da fase 3")
	main.start_phase(5)
	check(p.flashlight_on, "na fase 5 a lanterna acende")
	check(c.rescue_left == 0.0 and c.rescue_called == 0 and not c.landed, "o relógio e o total zeram")
	_close_seven()
	check(c.state == "rescue" and not p.flashlight_on, "de volta ao resgate")
	main.start_at_shop(4)
	check(c.state == "shop" and is_equal_approx(p.sprint_speed, 7.8) and not p.flashlight_on, "start_at_shop(4) também desfaz (a hora ainda é a da fase 3)")
	await _frames(5)
	main.close_shop()

func _test_shortcut() -> void:
	main.start_rescue_test()
	check(main.campaign.state == "rescue" and not main.shop_open, "o 7r começa no resgate, sem loja")
	check(p.primary == ReiDosEsporos.TEST_WEAPON and p.pistol_level == 2, "com a bullpup grande e a pistola nível 2")
	check(main.pending == RescueRules.START_CALL, "e 12 chamados")

## O atirador do resgate também chama mais 2 (como o soldado), mas as MORTES ficam iguais.
func _test_gunner_calls_more() -> void:
	main.start_rescue_test(0)
	main.pending = 0
	_clear_zombies()
	var c: Campaign = main.campaign
	c.rescue_called = 0
	var z: Zombie = main._make_zombie(Vector3(10, 0, 10))
	z.last_hit_by = DoorGunner.SOURCE
	var k: int = main.kills
	main._on_zombie_killed(z)
	check(main.kills == k, "uma morte do atirador no resgate deixa as MORTES iguais")
	check(main.pending == RescueRules.PER_KILL and c.rescue_called == RescueRules.PER_KILL, "e chama mais 2 (%d)" % main.pending)
	_clear_zombies()

## Morrer no resgate depois do pouso e apertar Enter: a cena nova é a de sempre; e outra fase no meio do resgate desfaz tudo.
func _test_restart_after_landing() -> void:
	main.start_rescue_test(0)
	main.pending = 0
	_clear_zombies()
	main.campaign.rescue_left = 0.0
	await _frames(3)
	check(main.campaign.landed and main.rescue != null, "pousado")
	main.start_phase(2) # sem recarregar: a faixa e o helicóptero somem junto
	check(main.rescue == null and main.hud.logic.message != RescueRules.RUN_TEXT, "start_phase(2) tira o helicóptero e a faixa CORRA PARA O HELICÓPTERO")
	var left_over := 0
	for n in main.world.get_children():
		if n is Rescue or n is Helicopter or n is DoorGunner:
			left_over += 1
	check(left_over == 0 and not ArenaLayout.in_temp_block(ArenaLayout.heli_rest(0).origin, 0.0), "nenhum Rescue, Helicopter ou DoorGunner e nenhum bloqueio temporário")

	main.start_rescue_test(0)
	main.pending = 0
	_clear_zombies()
	main.campaign.rescue_left = 0.0
	await _frames(3)
	var old := main
	current_scene = main
	var redirect := func(n: Node) -> void:
		if n.scene_file_path == "res://scenes/main.tscn":
			n.best_path = "user://teste_resgate_jogo.txt"
	node_added.connect(redirect)
	p.take_damage(1.0e9) # a morte no resgate, depois do pouso
	await _frames(3)
	Input.action_press("restart")
	await process_frame
	await process_frame
	Input.action_release("restart")
	for i in 20:
		await process_frame
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça")
	if current_scene != null:
		var m2: Node = current_scene
		var np: Player = m2.player
		check(m2.shop_open or m2._shop_wait >= 0.0, "a cena nova está na loja")
		check(m2.campaign.phase == 7 or m2.campaign.phase == 6, "antes da fase certa (%d)" % m2.campaign.phase)
		check(is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(np.sprint_speed, Player.SPRINT_SPEED) and np.flashlight_on == m2.arena.lighting.current["flashlight"], "o tempo e a corrida são os de sempre, e a lanterna segue a hora")
		check(not ArenaLayout.in_temp_block(ArenaLayout.heli_rest(0).origin, 0.0), "nenhum bloqueio temporário")
		var left := 0
		for node in m2.get_tree().root.find_children("*", "Node", true, false):
			if node is Helicopter or node is DoorGunner or node is Rescue:
				left += 1
		check(left == 0, "nenhum Helicopter, DoorGunner ou Rescue na árvore (%d)" % left)
		current_scene.queue_free()
	node_added.disconnect(redirect)
	await process_frame
