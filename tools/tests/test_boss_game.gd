extends "res://tools/tests/test_base.gd"
## A luta com o boss dentro do jogo: o último infectado chama o boss, a terra abre, ele chega (munição
## cheia, vida não), a barra acompanha, a fase só fecha quando ele morre, pausa, troca de fase e o atalho 3b.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const FIGHT := "res://scripts/boss/boss_fight.gd"

var main: Node
var p: Player
var fight_script: GDScript

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_luta.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(20)
	if not ResourceLoader.exists(FIGHT):
		check(false, "existe o " + FIGHT)
		finish()
		return
	fight_script = load(FIGHT)
	await _test_no_stall_on_arrival() # primeiro: nada do chefe foi usado ainda
	await _test_arrival_and_win()
	await _test_soldier_dies_first()
	await _test_pause()
	await _test_phase_change()
	_test_arrival_grid()
	await _test_boss_shortcut()
	_test_hp_for()
	await _test_two_guns_fight()
	await _test_two_guns_shortcut()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _revive() -> void:
	paused = false
	p.dead = false
	TestImmortal.set_on(p, false)
	p.health = p.max_health
	p.state = "aim"
	p.controls_locked = false
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	main._cam_pos = Vector3.ZERO

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Fecha a horda da fase 3: cai o último do total.
func _kill_last() -> void:
	_revive()
	main.start_phase(3)
	main.pending = 0
	_clear_zombies()
	main._spawn_zombie()
	var z: Zombie = get_nodes_in_group("zombies")[0]
	main.campaign.phase_kills = Phases.get_phase(3)["goal"] - 1
	main._on_zombie_killed(z)
	_clear_zombies()

## Quadros até a condição valer (-1 se não valeu a tempo).
func _until(cond: Callable, seconds: float) -> int:
	for i in int(seconds / DT):
		if cond.call():
			return i
		await process_frame
	return -1

func _boss() -> Node3D:
	return main.boss_fight.boss if main.boss_fight != null else null

# ---------------- testes ----------------

## A terra rachando e ele saindo não travam o jogo: o modelo já vem carregado e a rachadura é feita à parte.
func _test_no_stall_on_arrival() -> void:
	check(AbominacaoLook._library != null, "o jogo já carrega o chefe quando abre")
	check(ReiLook._library != null, "e já carrega o Rei dos Esporos também")
	check(ResourceLoader.has_cached(AbominacaoLook.MODEL) and ResourceLoader.has_cached(ReiLook.MODEL), "e guarda os dois modelos para a chegada não recarregar do disco")
	check(GroundBreakMaterials._cracks_shader != null and GroundBreakMaterials._pit_shader != null and GroundBreakMaterials._dust_material != null, "e já deixa prontos os desenhos do chão e da poeira")
	_kill_last()
	var worst := 0.0
	for i in 140: # uns 2,3 s em tempo de verdade: passa pelo racho e pelo estouro
		OS.delay_msec(16)
		var t0 := Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
	check(main.boss_fight != null and main.boss_fight.boss != null, "o chefe chegou nesse tempo")
	# com os testes rodando juntos um quadro comum chega a uns 70 ms; sem o conserto eram uns 190
	check(worst < 120.0, "nenhum quadro trava na chegada (o pior levou %.0f ms)" % worst)
	_revive()

func _test_arrival_and_win() -> void:
	var money: int = main.shop.money
	var kills: int = main.kills
	_kill_last()
	var c: Campaign = main.campaign
	check(c.state == "boss" and main.boss_fight != null, "o último infectado chama o boss")
	check(HudTape.row_numbers(c) == [3, 100, 100], "a fita mostra 100/100 (%s)" % str(HudTape.row_numbers(c)))
	check(main.shop.money == money and c.phase == 3, "a fase ainda não fechou")
	p.health = 40.0
	p._since_hurt = 0.0
	p.ammo[p.primary] = 0
	p.reserve[p.primary] = 0
	p.ammo["pistol"] = 0
	p.grenades = 1
	var t := await _until(func() -> bool: return main.boss_fight.ground != null, 3.0)
	check(absf(t * DT - 1.0) <= 2.0 * DT, "a terra começa a abrir 1 s depois (%.2f)" % (t * DT))
	if t < 0:
		return
	var ground: Node3D = main.boss_fight.ground
	var at := ground.global_position
	var dist := Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length()
	check(fight_script.arrival_ok(at, main.cam, 2.7), "o ponto cabe na tela, na arena e fora dos obstáculos (%s)" % str(at))
	check(dist >= 4.0 and dist <= 10.0 and BossScreen.on_screen(main.cam, at), "a 4–10 m e na tela (%.1f)" % dist)
	check(_boss() == null and main.boss_fight.bar_alpha() == 0.0, "antes do estouro não há boss nem barra")
	t = await _until(func() -> bool: return _boss() != null, 2.0)
	if t < 0:
		check(false, "o boss chega quando o chão estoura")
		return
	var boss := _boss()
	check(boss.state == "rise", "o boss sai do buraco (%s)" % boss.state)
	check(main.hud.logic.message == "O ABOMINAÇÃO CHEGOU", "o aviso na faixa (%s)" % main.hud.logic.message)
	check(p.ammo[p.primary] == Weapons.TABLE[p.primary]["mag"] and p.reserve[p.primary] == p.max_reserve[p.primary] and p.ammo["pistol"] == Weapons.TABLE["pistol"]["mag"], "a munição enche")
	check(p.grenades == 3, "3 granadas (%d)" % p.grenades)
	check(absf(p.health - 40.0) < 0.01, "a vida não enche (%.1f)" % p.health)
	TestImmortal.set_on(p, true)
	await _frames(30)
	check(is_equal_approx(main.boss_fight.bar_alpha(), 1.0), "a barra aparece em 0,4 s")
	check(main.alive_count() == 0, "ninguém mais nasce")
	await _until(func() -> bool: return boss.state != "rise", 3.0)
	boss.take_damage(Abominacao.MAX_HP * 0.1, Vector3.FORWARD, boss.global_position, 0.0)
	check(absf(HudBossBar.fill(boss.hp, Abominacao.MAX_HP) - 0.9) <= 0.001, "a barra acompanha o dano")
	await _frames(int(10.0 / DT))
	check(main.alive_count() == 0 and main.pending == 0 and c.state == "boss", "10 s depois, ainda ninguém nasceu")
	var hp: float = boss.hp
	main.explode(boss.global_position)
	check(is_equal_approx(hp - boss.hp, 1080.0), "a granada pega o boss (%.0f)" % (hp - boss.hp))
	var boxes: int = main.world.find_children("*", "Pickup", false, false).size()
	boss.take_damage(99999.0, Vector3.FORWARD, boss.global_position, 0.0)
	check(main.kills == kills + 2, "o boss conta como 1 nas mortes (%d)" % (main.kills - kills))
	check(c.state == "shop" and c.phase == 4 and main.shop.money == money + 3000, "o boss morto fecha a fase e paga (%s, fase %d, $%d)" % [c.state, c.phase, main.shop.money])
	check(main.world.find_children("*", "Pickup", false, false).size() == boxes, "o boss não solta caixa")
	check(ground.stage == "fading", "a cratera começa a sumir")
	var fell := await _until(func() -> bool: return not main.boss_fight.boss_falling(), 8.0)
	check(fell > 0 and not main.shop_open, "a loja não abre enquanto ele cai")
	var after := await _until(func() -> bool: return main.shop_open, 8.0)
	check(absf(after * DT - 2.0) <= 0.2, "a loja abre 2 s depois de ele cair (%.2f)" % (after * DT))
	var whole: float = (fell + after) * DT
	check(absf(whole - boss._length("Death") - 2.0) <= 0.3, "contando da morte: o tempo de cair mais 2 s (%.2f)" % whole)
	var again: Array = main.world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Abominacao or n is GroundBreak)
	check(again.size() == 1 and again[0] == boss and main.boss_fight.boss == boss, "a cratera some e ele não nasce de novo (%d nós)" % again.size())
	main.close_shop()

func _test_soldier_dies_first() -> void:
	_kill_last()
	await _until(func() -> bool: return _boss() != null and _boss().state != "rise", 8.0)
	var boss := _boss()
	if boss == null:
		check(false, "o boss chegou para o teste de morte")
		return
	TestImmortal.set_on(p, false)
	p.take_damage(999.0)
	var c: Campaign = main.campaign
	check(HudScreens.death_subtitle_of(c) == "FASE 3 · FALTAVA O ABOMINAÇÃO", "a tela de morte diz o que faltava (%s)" % HudScreens.death_subtitle_of(c))
	await _frames(2)
	check(boss.state == "idle", "soldado morto, o boss para (%s)" % boss.state)
	boss.take_damage(99999.0, Vector3.FORWARD, boss.global_position, 0.0)
	await _frames(int(9.0 / DT))
	check(c.state == "boss" and c.phase == 3 and not main.shop_open, "morto depois do soldado, o boss não fecha a fase")

## Esc no meio da terra rachando (e com o boss andando) congela tudo.
func _test_pause() -> void:
	_kill_last()
	await _until(func() -> bool: return main.boss_fight.ground != null, 3.0)
	var ground: Node3D = main.boss_fight.ground
	await _frames(int(0.4 / DT))
	paused = true
	var grow: float = ground._cracks.get_shader_parameter("grow")
	await _frames(60)
	check(ground.stage == "crack" and ground._cracks.get_shader_parameter("grow") == grow and _boss() == null, "pausado, o chão não continua rachando")
	paused = false
	var t := await _until(func() -> bool: return _boss() != null, 2.0)
	check(absf(t * DT - 0.4) <= 2.0 * DT, "despausado, estoura no tempo que faltava (%.2f)" % (t * DT))
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss().state == "walk" or _boss().state == "run", 8.0)
	paused = true
	var at := _boss().global_position
	await _frames(60)
	check(_boss().global_position == at, "pausado, o boss não anda")
	paused = false

func _test_phase_change() -> void:
	_kill_last()
	p.grenades = 5
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(p.grenades == 3, "quem chega com 5 granadas luta com 3")
	await _frames(40)
	main.start_phase(2)
	await _frames(2)
	var left: Array = main.world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Abominacao or n is GroundBreak)
	check(left.is_empty() and get_nodes_in_group("bosses").is_empty(), "trocar de fase tira o boss e a terra (%d)" % left.size())
	check(main.arena.vegetation.hidden_grass() == 0, "e devolve o mato")
	check(main.boss_fight == null and main.campaign.state == "fight", "sem luta pendurada")
	check(p.grenades == 5, "e as 2 guardadas voltam")

## Em qualquer canto da arena há um lugar para ele nascer inteiro na tela.
func _test_arrival_grid() -> void:
	main.set_process(false) # a câmera fica onde o teste puser
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad: Array[String] = []
	var tried := 0
	for x in range(-27, 28, 3):
		for z in range(-27, 28, 3):
			var at := Vector3(x, 0, z)
			if ArenaLayout.is_blocked(at, 0.4):
				continue
			tried += 1
			main.cam.global_position = at + main.CAM_OFFSET
			main.cam.look_at(at)
			var point: Vector3 = fight_script.pick_arrival_point(at, main.cam, 2.7, rng)
			var dist := Vector2(point.x - at.x, point.z - at.z).length()
			if not fight_script.arrival_ok(point, main.cam, 2.7) or dist < 4.0 or dist > 10.0 or ArenaLayout.in_any_tunnel(point, GroundBreak.CRACK_REACH_PER_HEIGHT * 2.7):
				bad.append("%s → %s" % [str(at), str(point)])
	check(tried > 250, "a grade cobre a arena (%d pontos)" % tried)
	check(bad.is_empty(), "sempre há lugar para ele nascer (%d falhas: %s)" % [bad.size(), str(bad.slice(0, 4))])
	main.set_process(true)

func _test_boss_shortcut() -> void:
	_revive()
	main.start_boss_test(3)
	check(main.campaign.state == "boss" and p.weapon == "ak" and main.boss_fight != null and main.shop.owned.has("ak"), "3b começa a luta, com a AK na mão")
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and main.alive_count() == 0 and not main.shop_open, "o boss chega, sem horda e sem loja")

## Uma principal: a vida de hoje. Duas: a soma do dano das duas vezes a parte do chefe, nunca menos que a de hoje.
func _test_hp_for() -> void:
	var abom: BossSpec = fight_script.spec_of("abominacao")
	var rei: BossSpec = fight_script.spec_of("rei_dos_esporos")
	check(abom.two_guns_share == 0.9 and abom.test_second == "rifle", "Abominação: 90%% das duas, e a M4 é a segunda do atalho")
	check(rei.two_guns_share == 0.82 and rei.test_second == "bullpup", "Rei: 82%% das duas, e a Bullpup é a segunda do atalho")
	for id in Weapons.PRIMARIES:
		check(fight_script.hp_for(abom, [id]) == 10540.0 and fight_script.hp_for(rei, [id]) == 12000.0, "só com %s: a vida de hoje" % id)
	check(fight_script.hp_for(abom, ["rifle", "ak"]) == 17820.0, "Abominação com M4 + AK: 17.820 (%.3f)" % fight_script.hp_for(abom, ["rifle", "ak"]))
	check(fight_script.hp_for(rei, ["bullpup", "bullpup_big"]) == 20910.0, "Rei com Bullpup + Bullpup Grande: 20.910 (%.3f)" % fight_script.hp_for(rei, ["bullpup", "bullpup_big"]))
	for spec in [abom, rei]:
		for a in Weapons.PRIMARIES:
			for b in Weapons.PRIMARIES:
				if a == b:
					continue
				var hp: float = fight_script.hp_for(spec, [a, b])
				check(hp >= spec.max_hp and hp < Weapons.full_damage(a) + Weapons.full_damage(b), "%s com %s + %s: %.0f" % [spec.id, a, b, hp])

## Com duas armas a vida vale na luta, no boss e na barra; a constante não muda e a luta seguinte refaz a conta.
func _test_two_guns_fight() -> void:
	p.set_primaries(["rifle", "ak"])
	_kill_last()
	await _until(func() -> bool: return _boss() != null and _boss().state != "rise", 8.0)
	var boss := _boss()
	if boss == null:
		check(false, "o boss chegou para o teste das duas armas")
		return
	TestImmortal.set_on(p, true)
	check(main.boss_fight.spec.max_hp == 17820.0 and boss.spec.max_hp == 17820.0 and boss.hp == 17820.0, "com M4 + AK ele nasce com 17.820 (%.0f, %.0f, %.0f)" % [main.boss_fight.spec.max_hp, boss.spec.max_hp, boss.hp])
	await _frames(2)
	check(is_equal_approx(main.boss_fight.health_ratio(), 1.0), "a barra começa cheia")
	boss.take_damage(1782.0, Vector3.FORWARD, boss.global_position, 0.0)
	await _frames(2)
	check(absf(main.boss_fight.health_ratio() - 0.9) <= 0.001, "e desce certo (%.3f)" % main.boss_fight.health_ratio())
	check(Abominacao.MAX_HP == 10540.0 and fight_script.spec_of("abominacao").max_hp == 10540.0, "a constante do chefe não muda")
	p.set_primaries(["rifle"])
	_kill_last()
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and _boss().hp == 10540.0 and main.boss_fight.spec.max_hp == 10540.0, "a luta seguinte, com uma arma, volta aos 10.540")

func _test_two_guns_shortcut() -> void:
	_revive()
	if main.get_method_argument_count("start_boss_test") < 2:
		check(false, "start_boss_test aceita as duas armas")
		return
	main.start_boss_test(3, true)
	check(main.shop.extra_slot and Array(p.primaries) == ["ak", "rifle"] and p.weapon == "ak", "3b2: espaço comprado, AK na mão e a M4 no outro (%s)" % str(p.primaries))
	check(main.shop.owned.has("ak") and main.shop.owned.count("rifle") == 1, "as duas são dele, sem repetir (%s)" % str(main.shop.owned))
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and _boss().hp == 17820.0, "e o chefe vem com 17.820")
	main.start_boss_test(3)
	check(not main.shop.extra_slot and Array(p.primaries) == ["ak"] and p.weapon == "ak", "3b depois: só a AK, sem o espaço (%s)" % str(p.primaries))
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and _boss().hp == 10540.0, "com a vida de hoje")
