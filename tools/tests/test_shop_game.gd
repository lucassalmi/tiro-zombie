extends "res://tools/tests/test_base.gd"
## A loja dentro do jogo: espera depois do último infectado, abrir, comprar, equipar, melhorar, fechar.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var sounds: Array[String] = []
var opened := 0
var changed := 0
var closed := 0

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame

## Quadros até a loja abrir (no máximo 8 s); devolve os segundos.
func _until_open() -> float:
	for i in 480:
		if main.shop_open:
			return i / 60.0
		await _frames(1)
	return 99.0

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Fecha a fase n matando o último do total e tira os vivos do caminho.
func _close_phase(n: int) -> void:
	main.start_phase(n)
	for i in 600:
		if main.alive_count() > 0:
			break
		await _frames(1)
	var z: Zombie = get_nodes_in_group("zombies")[0]
	main.campaign.phase_kills = Phases.get_phase(n)["goal"] - 1
	main._on_zombie_killed(z)
	_clear_zombies()

## Uma metade rastejando de mentira.
func _fake_crawler() -> Node3D:
	var c := Node3D.new()
	c.add_to_group("crawlers")
	main.zombies_node.add_child(c)
	return c

## Uma caixa caída aos pés do soldado, como as dos infectados.
func _drop_box(kind: String) -> void:
	var box := Pickup.new()
	box.kind = kind
	box.main = main
	box.player = p
	box.position = Vector3(p.global_position.x, 0.0, p.global_position.z)
	main.world.add_child(box)

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(2)

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	p = main.player
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: sounds.append(n))
	main.shop_opened.connect(func() -> void: opened += 1)
	main.shop_changed.connect(func() -> void: changed += 1)
	main.shop_closed.connect(func() -> void: closed += 1)
	await _frames(10)
	_test_start()
	await _test_phase_done_and_wait()
	await _test_buy_and_equip()
	await _test_slot()
	_test_gear()
	await _test_close()
	await _test_double_click_next()
	await _test_crawlers()
	await _test_escape_while_waiting()
	await _test_last_phase()
	await _test_dev_start()
	await _test_death_while_waiting()
	main.queue_free()
	await process_frame
	finish()

## É assim que o jogo fica depois de morrer: morrer recarrega a cena.
func _test_start() -> void:
	check(main.shop.money == 0 and main.shop.owned == ["rifle"], "começa sem dinheiro e só com a M4")
	check(p.pistol_level == 0 and p.primary == "rifle", "pistola sem melhoria e M4 na mão")
	check(not main.shop_open and main._shop_wait < 0.0, "sem loja no começo")

func _test_phase_done_and_wait() -> void:
	await _close_phase(1)
	var c: Campaign = main.campaign
	check(c.state == "shop" and main.shop.money == 1000 and main.shop_reward == 1000, "a fase 1 paga $1.000 (%d)" % main.shop.money)
	check(main.hud.logic.message == "FASE 1 CONCLUÍDA  +$1.000", "aviso do dinheiro (%s)" % main.hud.logic.message)
	check(HudTape.row_numbers(c) == [1, 50, 50] and not main.hud.logic.banner_on(), "a fita mostra a fase 1 completa, sem faixa")
	check(not main.shop_open and not paused, "a loja não abre na hora")
	var grenades: int = p.grenades
	_drop_box("ammo")
	_drop_box("grenade")
	await _frames(3)
	check(sounds.has("ammo_pickup") and p.grenades == mini(grenades + 1, 6), "na espera as caixas ainda são pegas (%d granadas)" % p.grenades)
	check(main.hud.logic.message == "FASE 1 CONCLUÍDA  +$1.000", "pegar caixa não apaga o aviso do dinheiro (%s)" % main.hud.logic.message)
	await _frames(201)
	check(not main.shop_open, "com 3,4 s a loja ainda não abriu")
	await _frames(12)
	check(main.shop_open and paused and opened == 1, "com 3,6 s a loja abriu uma vez e o jogo parou (%d)" % opened)
	await _tap("pause")
	check(paused and main.shop_open, "Esc com a loja aberta não faz nada")

func _test_buy_and_equip() -> void:
	var shop: Shop = main.shop
	shop.money = 1000
	check(main.shop_buy("shotgun"), "compra a escopeta")
	check(p.primary == "shotgun" and p.weapon == "shotgun" and shop.money == 0 and changed == 1, "a escopeta vai para a mão")
	check(sounds.has("pickup"), "comprar toca o pickup")
	check(not main.shop_buy("shotgun") and shop.money == 0 and changed == 1, "comprar de novo não faz nada")
	check(main.shop_equip("rifle") and p.primary == "rifle" and p.weapon == "rifle", "volta para a M4 de graça")
	check(not main.shop_equip("rifle"), "equipar a que já está não faz nada")
	check(not main.shop_equip("ak") and p.primary == "rifle", "não equipa o que não é seu")
	shop.money = 800
	check(main.shop_upgrade_pistol() and p.pistol_level == 1 and shop.money == 0, "melhora a pistola")
	shop.money = 5000
	check(not main.shop_upgrade_pistol() and p.pistol_level == 1 and shop.money == 5000, "o nível 2 só na fase 7")
	shop.money = 0

## O segundo espaço: comprar, escolher qual trocar, comprar e equipar em cada um.
func _test_slot() -> void:
	var shop: Shop = main.shop
	var rifle_ak: Array[String] = ["rifle", "ak"]
	main.campaign.phase = 3
	shop.money = 0
	changed = 0
	check(not main.shop_buy_slot() and changed == 0 and not shop.extra_slot, "sem dinheiro não vende o espaço")
	check(not main.shop_pick_slot(1) and not main.shop_pick_slot(0) and shop.slot == 0, "não escolhe espaço que não existe nem o já escolhido")
	shop.money = 1000
	sounds.clear()
	check(main.shop_buy_slot() and shop.money == 0 and changed == 1 and sounds.has("pickup"), "compra o espaço, com o som")
	check(shop.slot == 1 and p.primaries == (["rifle"] as Array[String]), "o espaço novo fica escolhido e vazio")
	check(not main.shop_buy_slot() and changed == 1, "comprar de novo não faz nada")
	check(main.shop_equip("shotgun") and p.primaries == (["rifle", "shotgun"] as Array[String]), "equipar no espaço vazio o preenche (%s)" % str(p.primaries))
	p.set_primaries(["rifle"])
	shop.money = 2000
	check(main.shop_buy("ak") and p.primaries == rifle_ak and p.weapon == "ak", "a compra vai para o espaço 2 e deixa a 1 (%s)" % str(p.primaries))
	sounds.clear()
	check(main.shop_pick_slot(0) and shop.slot == 0 and sounds.has("click"), "escolhe o espaço 1, com o som")
	check(not main.shop_equip("ak") and p.primaries == rifle_ak, "a arma levada não equipa no outro espaço")
	check(not main.shop_equip("rifle"), "nem a que já está no espaço")
	check(not main.shop_buy("ak") and p.primaries == rifle_ak, "a arma levada não se compra de novo")
	check(main.shop_equip("shotgun") and p.primaries == (["shotgun", "ak"] as Array[String]), "equipar no 1 troca só a 1 (%s)" % str(p.primaries))
	check(main.shop_pick_slot(1) and main.shop_equip("rifle") and p.primaries == (["shotgun", "rifle"] as Array[String]), "e no 2 só a 2 (%s)" % str(p.primaries))
	main.close_shop()
	main.campaign.enter_shop()
	main.open_shop()
	check(shop.slot == 0, "com os dois cheios a loja abre no espaço 1")
	p.set_primaries(["shotgun"])
	main.close_shop()
	main.campaign.enter_shop()
	main.open_shop()
	check(shop.slot == 1, "com o espaço comprado e vazio a loja abre no 2")
	shop.extra_slot = false
	shop.slot = 0
	shop.owned.assign(["rifle", "shotgun"])
	p.set_primaries(["rifle"])
	main.campaign.phase = 2
	closed = 0 # a loja fica aberta, como o _test_close espera

## Comprar e levar equipamento: com som, com aviso de mudança, e recusando o que não dá.
func _test_gear() -> void:
	var shop: Shop = main.shop
	changed = 0
	shop.money = 0
	check(not main.shop_buy_gear("molotov") and changed == 0, "sem dinheiro não vende o molotov")
	check(not main.shop_carry_gear("mina") and changed == 0, "sem mina, nada a levar")
	shop.money = 1050
	sounds.clear()
	check(main.shop_buy_gear("molotov") and changed == 1 and sounds.has("pickup"), "compra o molotov, com o som")
	check(main.shop_buy_gear("mina") and main.shop_buy_gear("colete") and shop.money == 0 and p.armor == 50.0, "compra a mina e o colete")
	sounds.clear()
	check(main.shop_carry_gear("molotov") and shop.carried == "molotov" and sounds.has("click") and changed == 4, "LEVAR troca, com o som")
	shop.stock = {"molotov": 0, "mina": 0}
	shop.carried = ""
	p.armor = 0.0

## Fechar começa a contagem, apaga o aviso e o clique não vira tiro.
func _test_close() -> void:
	p.ammo["rifle"] = 30
	sounds.clear()
	Input.action_press("shoot")
	main.close_shop()
	var c: Campaign = main.campaign
	check(not main.shop_open and not paused and closed == 1, "loja fechada, jogo solto")
	check(c.state == "break" and c.break_t == 6.0 and main.hud.logic.banner_t == 6.0, "contagem de 6 s com a faixa")
	check(main.hud.logic.message_t == 0.0, "o aviso do dinheiro some")
	check(p.controls_locked and sounds.has("click"), "soldado travado e som de clique")
	await _frames(10)
	check(p.controls_locked and p.ammo["rifle"] == 30, "com o botão apertado não sai tiro")
	Input.action_release("shoot")
	await _frames(30)
	check(not p.controls_locked, "solto o botão, o soldado volta")
	main.close_shop()
	check(closed == 1, "fechar com a loja fechada não faz nada")

## O segundo clique de um clique duplo em PRÓXIMA FASE chega com a loja já fechada: não pode virar tiro.
func _test_double_click_next() -> void:
	main.open_shop()
	p.ammo["rifle"] = 30
	main.close_shop()
	await _frames(6)
	Input.action_press("shoot")
	await _frames(6)
	check(p.ammo["rifle"] == 30, "o segundo clique não atira (%d balas)" % p.ammo["rifle"])
	Input.action_release("shoot")
	await _frames(30)
	check(not p.controls_locked, "meio segundo depois o soldado está solto")
	Input.action_press("shoot")
	await _frames(6)
	check(p.ammo["rifle"] < 30, "um clique depois atira normal (%d balas)" % p.ammo["rifle"])
	Input.action_release("shoot")

## A metade da granada some antes; e a loja nunca deixa de abrir. A munição abre cheia.
func _test_crawlers() -> void:
	await _close_phase(1)
	var fake := _fake_crawler()
	p.ammo["rifle"] = 4 # gastou durante a espera
	p.reserve["rifle"] = 10
	p.health = 40.0
	for i in 240:
		await process_frame
	check(not main.shop_open, "com metade rastejando a loja espera")
	p.health = 40.0
	fake.queue_free()
	for i in 3:
		await process_frame
	check(main.shop_open, "sumiu a metade, a loja abre")
	check(p.ammo["rifle"] == 30 and p.reserve["rifle"] == p.max_reserve["rifle"], "a loja abre com a munição cheia (%d / %d)" % [p.ammo["rifle"], p.reserve["rifle"]])
	check(p.health < 50.0, "abrir a loja não cura de novo (%.0f)" % p.health)
	main.close_shop()

	await _close_phase(1)
	fake = _fake_crawler()
	var t := await _until_open()
	check(t >= 5.0 and t <= 5.2, "com a metade que não some, abre aos 5 s (%.2f)" % t)
	main.close_shop()
	fake.queue_free()

func _test_escape_while_waiting() -> void:
	await _close_phase(1)
	await _tap("pause")
	check(paused and not main.shop_open, "Esc na espera pausa normal")
	for i in 180:
		await process_frame
	check(not main.shop_open, "a espera congela na pausa")
	Input.action_press("pause")
	await process_frame
	Input.action_release("pause")
	var t := 0.0
	if not paused:
		t = await _until_open()
	check(t >= 3.3 and t <= 3.7, "despausado, abre em cerca de 3,5 s (%.2f)" % t)
	main.close_shop()

func _test_last_phase() -> void:
	await _close_phase(7)
	check(main.campaign.state == "rescue", "a fase 7 leva ao resgate")
	await _frames(360)
	check(not main.shop_open, "não há loja depois da fase 7")

## O Jogar fase.bat começa na loja, com o dinheiro das fases anteriores.
func _test_dev_start() -> void:
	main.start_at_shop(4)
	check(main.shop.money == 6000 and main.campaign.phase == 4 and main.campaign.state == "shop", "loja da fase 4 com $6.000 (%d)" % main.shop.money)
	check(main.pending == 0 and main.shop_reward == 0 and main.alive_count() == 0, "ninguém na fila nem vivo")
	await _frames(2)
	check(main.shop_open, "a loja abre logo")
	main.close_shop()

func _test_death_while_waiting() -> void:
	await _close_phase(1)
	p.take_damage(999.0)
	for i in 360:
		await process_frame
	check(p.dead and not main.shop_open, "morreu na espera: a loja não abre")
