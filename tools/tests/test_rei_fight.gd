extends "res://tools/tests/test_base.gd"
## A luta com o Rei dos Esporos dentro do jogo: o último infectado da fase 6 chama o Rei, a terra abre, a névoa em
## volume liga, ninguém normal nasce, e os extras que ele chamou seguram o fim da luta ("CAIU", "RESTAM N").
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const HIGH := 9999.0
const FIGHT := "res://scripts/boss/boss_fight.gd"
const REWARD := 4000 # o dinheiro da fase 6

var main: Node
var p: Player
var fight_script: GDScript

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_rei_luta.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(20)
	fight_script = load(FIGHT)
	await _test_close_and_arrival()
	await _test_nobody_normal_is_born()
	await _test_extras_do_not_move_the_campaign()
	await _test_no_extras_closes_at_once()
	await _test_extras_hold_the_end()
	await _test_fell_banner_first()
	await _test_pickup_does_not_erase_remain()
	await _test_same_frame()
	await _test_death_with_extras()
	await _test_volumetric_fog_turns_off()
	await _test_spit_after_the_fight_ends()
	await _test_spit_hurts_while_fight_runs()
	await _test_pause_alive()
	await _test_pause_fell_clock()
	await _test_phase_change()
	_test_arrival_grid()
	_test_arrival_near_mouths()
	await _test_boss_shortcut()
	await _test_two_guns()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _revive() -> void:
	paused = false
	if main.shop_open:
		main.shop_open = false
	main._shop_wait = -1.0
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

## Fecha a horda da fase 6: cai o último do total (o Rei é chamado).
func _close_horde() -> void:
	_revive()
	main.start_phase(6)
	main.pending = 0
	_clear_zombies()
	main._spawn_zombie()
	var z: Zombie = get_nodes_in_group("zombies")[0]
	main.campaign.phase_kills = Phases.get_phase(6)["goal"] - 1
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

## Fecha a horda, espera o Rei sair do buraco e o põe andando, calmo (sem chamar nem cuspir) e com o soldado imortal.
func _start_fight(calm := true) -> CharacterBody3D:
	_close_horde()
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss() != null, 4.0)
	var b: CharacterBody3D = _boss()
	await _until(func() -> bool: return b.state != "rise", 8.0)
	b.start_walking()
	if calm:
		_calm(b)
	return b

func _calm(b: CharacterBody3D) -> void:
	b.summon_cd = HIGH
	b.spit_cd = HIGH
	b._offscreen_summon_left = HIGH

## n extras num anel de 12 m em volta do soldado.
func _extras(n: int, radius := 12.0) -> Array[Zombie]:
	var out: Array[Zombie] = []
	for i in n:
		var a := TAU * float(i) / float(maxi(n, 1))
		out.append(main.spawn_extra(Vector3(cos(a) * radius, 0.0, sin(a) * radius)))
	return out

func _kill(z: Zombie) -> void:
	z.take_damage(9999.0, Vector3.FORWARD, z.global_position, 0.0)

func _message() -> String:
	return main.hud.logic.message if main.hud.logic.message_t > 0.0 else ""

func _killing_blow(b: CharacterBody3D) -> void:
	b.take_damage(99999.0, Vector3.FORWARD, b.global_position, 0.0)

# ---------------- testes ----------------

func _test_close_and_arrival() -> void:
	var money: int = main.shop.money
	_close_horde()
	var c: Campaign = main.campaign
	check(c.state == "boss" and main.boss_fight != null, "o último infectado da fase 6 chama o boss")
	check(main.boss_fight.spec.id == "rei_dos_esporos", "e é o Rei dos Esporos (%s)" % main.boss_fight.spec.id)
	check(HudTape.row_numbers(c) == [6, 200, 200], "a fita mostra 200/200 (%s)" % str(HudTape.row_numbers(c)))
	check(main.shop.money == money and c.phase == 6, "a fase ainda não fechou")
	p.health = 40.0
	p._since_hurt = 0.0
	p.ammo[p.primary] = 0
	p.reserve[p.primary] = 0
	p.ammo["pistol"] = 0
	p.grenades = 1
	await _until(func() -> bool: return main.boss_fight.ground != null, 3.0)
	check(not main.arena.lighting.spore_fog_on(), "antes do estouro a névoa em volume está desligada")
	var t := await _until(func() -> bool: return _boss() != null, 3.0)
	if t < 0:
		check(false, "o Rei chega quando o chão estoura")
		return
	var boss := _boss()
	var ground: Node3D = main.boss_fight.ground
	check(boss.state == "rise", "o Rei sai do buraco (%s)" % boss.state)
	check(boss.aura != null and Vector2(boss.aura.global_position.x - ground.global_position.x, boss.aura.global_position.z - ground.global_position.z).length() < 0.6, "com a aura no ponto da terra")
	check(main.hud.logic.message == "O REI DOS ESPOROS CHEGOU", "a faixa avisa (%s)" % main.hud.logic.message)
	check(p.ammo[p.primary] == Weapons.TABLE[p.primary]["mag"] and p.reserve[p.primary] == p.max_reserve[p.primary], "a munição enche")
	check(p.grenades == 3 and absf(p.health - 40.0) < 0.01, "3 granadas e a vida continua 40 (%.1f)" % p.health)
	var env: Environment = main.arena.lighting.env
	check(main.arena.lighting.spore_fog_on() and env.volumetric_fog_density == 0.0, "a névoa em volume liga, sem encher a arena")
	check(main.boss_fight.bar_name() == "REI DOS ESPOROS", "a barra mostra o nome (%s)" % main.boss_fight.bar_name())
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return boss.state != "rise", 8.0)
	boss.start_walking()
	_calm(boss)
	boss.take_damage(1200.0, Vector3.FORWARD, boss.global_position, 0.0)
	check(absf(HudBossBar.fill(boss.hp, main.boss_fight.spec.max_hp) - 0.9) <= 0.001, "a barra acompanha o dano: 1.200 de 12.000 = 0,9")

func _test_nobody_normal_is_born() -> void:
	var b := await _start_fight(false) # com os chamados acontecendo
	b.summon_cd = 0.0
	b.spit_cd = HIGH
	var worst := 0
	for second in 15:
		await _frames(60)
		var normal := 0
		for z in get_nodes_in_group("zombies"):
			if not z.is_in_group(BossFight.EXTRA_GROUP):
				normal += 1
		worst = maxi(worst, normal)
	check(worst == 0 and main.pending == 0, "em 15 s ninguém normal nasce (%d)" % worst)
	check(BossFight.count_extras(self) > 0, "e os chamados do Rei acontecem (%d extras)" % BossFight.count_extras(self))
	check(main.campaign.state == "boss" and main.campaign.phase_kills == 200, "a campanha fica onde estava")

func _test_extras_do_not_move_the_campaign() -> void:
	var b := await _start_fight()
	var c: Campaign = main.campaign
	var kills: int = main.kills
	var row := HudTape.row_numbers(c)
	for z in _extras(5):
		_kill(z)
	check(main.kills == kills + 5, "matar 5 extras soma 5 nas mortes (%d)" % (main.kills - kills))
	check(c.phase_kills == 200 and c.state == "boss" and HudTape.row_numbers(c) == row, "mas não anda a campanha nem a fita")
	check(not main.boss_fight.is_over() and b.hp > 0.0, "e a luta continua")

func _test_no_extras_closes_at_once() -> void:
	var money: int = main.shop.money
	var b := await _start_fight()
	var kills: int = main.kills
	var boxes: int = main.world.find_children("*", "Pickup", false, false).size()
	var overs := [0]
	main.boss_fight.fight_over.connect(func() -> void: overs[0] += 1)
	_killing_blow(b)
	var c: Campaign = main.campaign
	check(main.kills == kills + 1, "o boss conta 1 nas mortes")
	check(overs[0] == 1 and main.boss_fight.is_over(), "sem extras, a luta fecha na hora")
	check(c.state == "shop" and c.phase == 7 and main.shop.money == money + REWARD, "a fase fecha no mesmo quadro e paga os $4.000 (%s, fase %d, $%d)" % [c.state, c.phase, main.shop.money - money])
	check(main.world.find_children("*", "Pickup", false, false).size() == boxes, "nenhuma caixa nova")
	check(main.boss_fight.boss_falling() and not main.shop_open, "a loja não abre enquanto ele cai")

func _test_extras_hold_the_end() -> void:
	var money: int = main.shop.money
	var b := await _start_fight()
	var extras := _extras(5)
	var c: Campaign = main.campaign
	var overs := [0]
	main.boss_fight.fight_over.connect(func() -> void: overs[0] += 1)
	var seen: Array[String] = []
	var watch := func() -> void: seen.append(_message())
	process_frame.connect(watch)
	_killing_blow(b)
	check(_message() == "O REI DOS ESPOROS CAIU", "a faixa mostra que ele caiu (%s)" % _message())
	check(c.state == "boss" and c.phase == 6 and main.shop.money == money and overs[0] == 0, "a fase NÃO fecha e o dinheiro não muda")
	var t := await _until(func() -> bool: return _message() == "RESTAM 5 INFECTADOS", 4.0)
	check(absi(t - 120) <= 2, "2 s depois a faixa vira RESTAM 5 INFECTADOS (%d quadros)" % t)
	await _frames(20 * 60)
	check(BossFight.count_extras(self) == 5 and overs[0] == 0, "nenhum extra some sozinho em 20 s (%d)" % BossFight.count_extras(self))
	check(_message() == "RESTAM 5 INFECTADOS", "e a faixa fica (%s)" % _message())
	for i in 3:
		_kill(extras[i])
	check(_message() == "RESTAM 2 INFECTADOS", "matar 3: RESTAM 2 (%s)" % _message())
	_kill(extras[3])
	check(_message() == "RESTA 1 INFECTADO", "matar mais 1: RESTA 1 INFECTADO (%s)" % _message())
	check(c.state == "boss" and overs[0] == 0, "ainda não fechou")
	_kill(extras[4])
	process_frame.disconnect(watch)
	check(overs[0] == 1 and c.state == "shop" and c.phase == 7, "matar o último fecha a fase (uma vez)")
	check(main.shop.money == money + REWARD, "com o dinheiro uma vez só ($%d)" % (main.shop.money - money))
	check(not seen.has("RESTAM 0 INFECTADOS"), "e a faixa nunca mostra RESTAM 0")

func _test_fell_banner_first() -> void:
	var b := await _start_fight()
	var extras := _extras(3)
	_killing_blow(b)
	await _frames(30)
	_kill(extras[0]) # dentro dos 2 s do "CAIU"
	check(_message() == "O REI DOS ESPOROS CAIU", "matar um extra dentro dos 2 s não troca a faixa (%s)" % _message())
	var t := await _until(func() -> bool: return _message() != "O REI DOS ESPOROS CAIU", 4.0)
	check(_message() == "RESTAM 2 INFECTADOS" and absi(t - 90) <= 3, "depois dos 2 s a faixa mostra RESTAM 2 (%s, %d quadros)" % [_message(), t])

## Uma caixa pega no meio da espera troca o aviso por uns segundos; depois a faixa RESTAM volta.
func _test_pickup_does_not_erase_remain() -> void:
	var b := await _start_fight()
	var extras := _extras(2)
	_killing_blow(b)
	await _until(func() -> bool: return _message() == "RESTAM 2 INFECTADOS", 4.0)
	main.hud.notify("+1 GRANADA")
	check(_message() == "+1 GRANADA", "a caixa troca o aviso (%s)" % _message())
	var t := await _until(func() -> bool: return _message() == "RESTAM 2 INFECTADOS", HudLogic.MESSAGE_TIME + 2.0)
	check(t >= 0 and absi(t - int(HudLogic.MESSAGE_TIME / DT)) <= 4, "e a faixa RESTAM volta quando o aviso acaba (%d quadros)" % t)
	for z in extras:
		_kill(z)

## Uma granada mata o Rei e os 3 extras no mesmo quadro: a luta fecha uma vez só.
func _test_same_frame() -> void:
	var money: int = main.shop.money
	var b := await _start_fight()
	b.hp = 10.0
	var at: Vector3 = b.global_position
	var extras: Array[Zombie] = []
	for i in 3:
		extras.append(main.spawn_extra(at + Vector3(cos(TAU * i / 3.0), 0.0, sin(TAU * i / 3.0)) * 0.8))
	var overs := [0]
	main.boss_fight.fight_over.connect(func() -> void: overs[0] += 1)
	var seen: Array[String] = []
	var watch := func() -> void: seen.append(_message())
	process_frame.connect(watch)
	main.explode(at)
	await _frames(40)
	process_frame.disconnect(watch)
	check(b.is_dead and BossFight.count_extras(self) == 0, "a granada mata o Rei e os 3 extras")
	check(overs[0] == 1 and main.campaign.state == "shop" and main.campaign.phase == 7, "a luta fecha uma vez só")
	check(main.shop.money == money + REWARD, "com o dinheiro uma vez ($%d)" % (main.shop.money - money))
	check(not seen.has("RESTAM 0 INFECTADOS"), "a faixa nunca mostra RESTAM 0")
	check(get_nodes_in_group("crawlers").size() > 0 and not main.shop_open, "a metade rastejando dos extras segura a loja")

func _test_death_with_extras() -> void:
	var b := await _start_fight()
	TestImmortal.set_on(p, false)
	p.take_damage(999.0)
	var c: Campaign = main.campaign
	check(HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)) == "FASE 6 · FALTAVA O REI DOS ESPOROS", "com o boss vivo: %s" % HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)))
	b = await _start_fight()
	var extras := _extras(12)
	_killing_blow(b)
	TestImmortal.set_on(p, false)
	p.burn(999.0)
	check(p.dead, "o soldado morre na névoa")
	check(HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)) == "FASE 6 · FALTAVAM 12 INFECTADOS", "com o boss morto e 12 extras: %s" % HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)))
	for i in 11:
		_kill(extras[i])
	check(HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)) == "FASE 6 · FALTAVA 1 INFECTADO", "com 1: %s" % HudScreens.death_subtitle_of(c, HudScreens._live_fight(main)))
	_kill(extras[11])
	await _frames(10)
	check(c.state == "boss" and c.phase == 6 and not main.shop_open, "matar todos depois da morte não fecha a fase nem abre a loja")
	_revive()

func _test_volumetric_fog_turns_off() -> void:
	var b := await _start_fight()
	var lighting: ArenaLighting = main.arena.lighting
	var spit := SporeSpit.new()
	spit.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position)
	_killing_blow(b)
	main._shop_wait = -1.0 # a loja abriria uns 4,8 s depois e pausaria o jogo (e a névoa) antes da nuvem da bola acabar
	var bad := 0
	var off := -1
	for i in int(7.5 / DT):
		await process_frame
		if not lighting.spore_fog_on():
			if not get_nodes_in_group(SporeFog.GROUP).is_empty() or not get_nodes_in_group(SporeSpit.GROUP).is_empty():
				bad += 1
			if off < 0:
				off = i
	check(off >= 0, "a névoa em volume desliga em até 7,5 s")
	check(off > int(3.5 / DT), "e não antes de a nuvem da bola acabar (%.1f s)" % (off * DT))
	check(bad == 0, "nunca desliga com nuvem ou bola ainda no ar (%d quadros)" % bad)

## Bola no ar quando a luta fecha: cai e solta a nuvem (o desenho acaba), mas não machuca nem queima mais o soldado.
## Senão ele morria durante a espera da loja, a loja não abria e a morte contava como fase 7.
func _test_spit_after_the_fight_ends() -> void:
	var b := await _start_fight()
	TestImmortal.set_on(p, false)
	var spit := SporeSpit.new()
	spit.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position)
	var landed := [0, false] # quantas vezes caiu, e se acertou
	spit.landed.connect(func(hit: bool) -> void:
		landed[0] += 1
		landed[1] = hit)
	_killing_blow(b) # sem extras: a luta fecha agora, com a bola ainda no ar
	check(main.boss_fight.is_over(), "a luta fechou com a bola ainda no ar (condição do teste)")
	main._shop_wait = -1.0 # a loja abriria e pausaria o jogo antes de a nuvem acabar
	var hurts := [0]
	p.hurt.connect(func(_amount: float) -> void: hurts[0] += 1)
	p.health = 40.0
	await _frames(int((SporeSpit.FLIGHT_TIME + SporeSpit.CLOUD_TIME + 0.5) / DT))
	check(landed[0] == 1, "a bola caiu mesmo assim (%d vezes)" % landed[0])
	check(not landed[1], "sem acertar o soldado, mesmo ele estando embaixo")
	check(hurts[0] == 0 and not p.dead and p.health >= 40.0 - 0.01, "e a nuvem não queima: nenhuma dor e a vida não caiu (%d dores, vida %.1f)" % [hurts[0], p.health])
	p.hurt.disconnect(p.hurt.get_connections()[p.hurt.get_connections().size() - 1]["callable"])

## O contrário: com a luta ainda aberta (extras vivos), a bola que já estava no ar continua machucando.
func _test_spit_hurts_while_fight_runs() -> void:
	var b := await _start_fight()
	TestImmortal.set_on(p, false)
	var extras := _extras(2)
	var spit := SporeSpit.new()
	spit.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position)
	_killing_blow(b)
	check(not main.boss_fight.is_over() and main.boss_fight.extras_alive() == 2, "o Rei caiu e os extras seguram a luta (condição do teste)")
	var hurts := [0]
	p.hurt.connect(func(_amount: float) -> void: hurts[0] += 1)
	p.health = 100.0
	await _frames(int((SporeSpit.FLIGHT_TIME + 0.3) / DT))
	check(hurts[0] >= 1, "a bola continua machucando com a luta aberta (%d dores)" % hurts[0])
	p.hurt.disconnect(p.hurt.get_connections()[p.hurt.get_connections().size() - 1]["callable"])
	for z in extras:
		if is_instance_valid(z):
			_kill(z)
	await _frames(5)

func _test_pause_alive() -> void:
	var b := await _start_fight()
	var spit := SporeSpit.new()
	spit.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position + Vector3(6, 0, 0))
	b.summon_cd = 0.0
	var t := await _until(func() -> bool: return not b.pending_spawns.is_empty(), 4.0)
	check(t >= 0, "um chamado no meio, com extra esperando (condição do teste)")
	if t < 0:
		return
	var ball_at: Vector3 = spit.global_position
	var left: float = float(b.pending_spawns[0]["left"])
	var flow: float = b.aura.flow_time
	var spit_flow: float = spit.flow_time
	paused = true
	await _frames(60)
	check(spit.global_position == ball_at and spit.flow_time == spit_flow, "pausado, a bola não anda")
	check(b.pending_spawns.size() > 0 and float(b.pending_spawns[0]["left"]) == left, "o extra que espera não conta tempo")
	check(b.aura.flow_time == flow, "a névoa não corre")
	paused = false

func _test_pause_fell_clock() -> void:
	var b := await _start_fight()
	var extras := _extras(3)
	_killing_blow(b)
	await _frames(30)
	paused = true
	await _frames(60)
	check(_message() == "O REI DOS ESPOROS CAIU", "pausado, a faixa CAIU continua (%s)" % _message())
	paused = false
	var t := await _until(func() -> bool: return _message() == "RESTAM 3 INFECTADOS", 4.0)
	check(absi(t - 90) <= 3, "e os 2 s contam só o tempo sem pausa (%d quadros)" % t)
	for z in extras:
		_kill(z)
	_revive()

func _test_phase_change() -> void:
	var b := await _start_fight(false)
	var s1 := SporeSpit.new()
	s1.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position + Vector3(5, 0, 0))
	var s2 := SporeSpit.new()
	s2.launch(main, b.global_position + Vector3(0, 2, 0), p.global_position + Vector3(-5, 0, 0))
	b.summon_cd = 0.0
	await _until(func() -> bool: return b.state == "summon", 3.0)
	_extras(6)
	await _frames(40)
	TestImmortal.set_on(p, false)
	p.health = p.max_health
	main.start_phase(2)
	await _frames(2)
	_check_nothing_left("em plena luta")
	var hp: float = p.health
	await _frames(120)
	check(p.health == hp, "nos 2 s seguintes a vida do soldado não muda (%.1f)" % p.health)
	# com o boss morto e a faixa RESTAM na tela
	var b2 := await _start_fight()
	_extras(4)
	_killing_blow(b2)
	await _until(func() -> bool: return _message().begins_with("RESTAM"), 4.0)
	main.start_phase(2)
	await _frames(2)
	check(not _message().contains("RESTA"), "a faixa RESTAM não sobra na fase seguinte (%s)" % _message())
	_check_nothing_left("com o boss morto")

func _check_nothing_left(when: String) -> void:
	var left: Array = main.world.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return (n is ReiDosEsporos or n is SporeFog or n is SporeSpit or n is GroundBreak) and not n.is_queued_for_deletion())
	check(left.is_empty(), "%s: trocar de fase tira o Rei, as nuvens, as bolas e a terra (%d nós)" % [when, left.size()])
	check(BossFight.count_extras(self) == 0 and get_nodes_in_group(BossFight.EXTRA_GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "%s: e os extras" % when)
	check(get_nodes_in_group("bosses").is_empty(), "%s: e nada em bosses" % when)
	check(not main.arena.lighting.spore_fog_on() and main.boss_fight == null, "%s: a névoa em volume desliga e a luta some" % when)

## Em qualquer canto da arena há um lugar para ele nascer inteiro na tela (com 3 m, a altura do Rei).
func _test_arrival_grid() -> void:
	main.set_process(false) # a câmera fica onde o teste puser
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad: Array[String] = []
	var tried := 0
	for x in range(-27, 28, 4):
		for z in range(-27, 28, 4):
			var at := Vector3(x, 0, z)
			if ArenaLayout.is_blocked(at, 0.4):
				continue
			tried += 1
			main.cam.global_position = at + main.CAM_OFFSET
			main.cam.look_at(at)
			var point: Vector3 = fight_script.pick_arrival_point(at, main.cam, 3.0, rng)
			var dist := Vector2(point.x - at.x, point.z - at.z).length()
			if not fight_script.arrival_ok(point, main.cam, 3.0) or dist < 4.0 or dist > 10.0 or ArenaLayout.in_any_tunnel(point, GroundBreak.CRACK_REACH_PER_HEIGHT * 3.0):
				bad.append("%s → %s" % [str(at), str(point)])
	check(tried > 150, "a grade cobre a arena (%d pontos)" % tried)
	check(bad.is_empty(), "com 3 m sempre há lugar para ele nascer (%d falhas: %s)" % [bad.size(), str(bad.slice(0, 4))])
	main.set_process(true)

## As rachaduras da chegada vão até 1,3 × a altura do chefe e são desenhadas no chão: não podem alcançar o poço aberto.
func _test_arrival_near_mouths() -> void:
	main.set_process(false)
	var reach: float = GroundBreak.CRACK_REACH_PER_HEIGHT * 3.0
	var bad: Array[String] = []
	for t in ArenaLayout.TUNNELS:
		var front := ArenaLayout.tunnel_mouth(t)
		var d := ArenaLayout.tunnel_dir(t)
		for gap in [2.4, 3.0, 3.6]: # acima da folga das placas (2,25 m) e abaixo do alcance das rachaduras (3,9 m)
			var p: Vector3 = front + d * float(gap)
			main.cam.global_position = p + main.CAM_OFFSET
			main.cam.look_at(p)
			if fight_script.arrival_ok(p, main.cam, 3.0):
				bad.append("%s a %.1f m da frente" % [t["id"], gap])
		var far: Vector3 = front + d * (reach + 0.4)
		check(ArenaLayout.in_any_tunnel(far, reach) == false, "%s: a %.1f m da frente já está fora do alcance das rachaduras" % [t["id"], reach + 0.4])
	check(bad.is_empty(), "o chefe não chega a menos do alcance das rachaduras de uma boca (%s)" % str(bad))
	main.set_process(true)

func _test_boss_shortcut() -> void:
	_revive()
	main.start_boss_test(6)
	check(main.campaign.state == "boss" and p.weapon == "bullpup_big" and main.shop.owned.has("bullpup_big"), "6b começa a luta, com a bullpup grande na mão")
	check(main.arena.lighting.current == DayCycle.hour(6), "na luz da fase 6")
	check(main.boss_fight != null and main.boss_fight.spec.id == "rei_dos_esporos", "com o Rei começando")
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and main.alive_count() == 0 and not main.shop_open, "o Rei chega, sem horda e sem loja")

## Com duas armas o Rei tem mais vida, e a fúria é na metade da vida DA LUTA.
func _test_two_guns() -> void:
	p.set_primaries(["bullpup", "bullpup_big"])
	var b := await _start_fight()
	check(main.boss_fight.spec.max_hp == 20910.0 and b.spec.max_hp == 20910.0 and b.hp == 20910.0, "com Bullpup + Bullpup Grande: 20.910 (%.0f)" % b.hp)
	b.hp = 10456.0
	check(not b._try_rage() and not b.raged, "com mais da metade (10.456) ele não enfurece")
	b.hp = 10455.0
	check(b._try_rage() and b.raged, "na metade (10.455) enfurece")
	if main.get_method_argument_count("start_boss_test") < 2:
		check(false, "start_boss_test aceita as duas armas")
		return
	_revive()
	main.start_boss_test(6, true)
	check(main.shop.extra_slot and Array(p.primaries) == ["bullpup_big", "bullpup"] and p.weapon == "bullpup_big", "6b2: as duas, a grande na mão (%s)" % str(p.primaries))
	TestImmortal.set_on(p, true)
	await _until(func() -> bool: return _boss() != null, 4.0)
	check(_boss() != null and _boss().hp == 20910.0, "e o Rei vem com 20.910")
