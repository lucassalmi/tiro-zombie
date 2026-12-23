extends "res://tools/tests/test_base.gd"
## Checkpoint dentro do jogo: morreu na fase N, o Enter volta à loja antes da fase N-1 com o que se tinha
## lá, e a fase N-1 é jogada inteira. Na fase 1, recomeça a 1 do zero.
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"
const TMP := "user://recorde_teste_checkpoint.txt" # nunca o recorde de verdade

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		if p != null and is_instance_valid(p) and not p.dead:
			p.health = p.max_health
		await process_frame

## Quadros até a loja abrir (no máximo 8 s).
func _until_shop() -> void:
	for i in 480:
		if main.shop_open:
			return
		await _frames(1)
	check(false, "a loja abriu")

## Fecha a loja e espera a luta começar.
func _next_phase() -> void:
	main.close_shop()
	main.campaign.break_t = 0.01
	for i in 60:
		if main.campaign.state == "fight":
			break
		await _frames(1)
	check(main.campaign.state == "fight", "a fase começou")

## Espera alguém nascer e mata o último do total da fase em andamento.
func _finish_phase() -> void:
	for i in 600:
		if main.alive_count() > 0:
			break
		await _frames(1)
	var z: Zombie = get_nodes_in_group("zombies")[0]
	main.campaign.phase_kills = main.campaign.goal() - 1
	main._on_zombie_killed(z)
	if main.campaign.state == "boss": # fases com chefe: dá a luta por vencida
		main._on_fight_over()
	for other in get_nodes_in_group("zombies"):
		other.remove_from_group("zombies")
		other.queue_free()
	await _until_shop()

## Morre e aperta Enter; espera a cena nova.
func _die_and_retry() -> void:
	p.take_damage(10000.0)
	check(p.dead, "o soldado morreu")
	await _frames(3)
	var old := main
	Input.action_press("restart")
	await _frames(2)
	Input.action_release("restart")
	for i in 60:
		if current_scene != null and current_scene != old:
			break
		await process_frame
	main = current_scene
	check(main != null and main != old, "o Enter recarregou a cena")
	p = main.player
	await _frames(3)

func _on_node_added(n: Node) -> void:
	if n.scene_file_path == MAIN:
		n.set("best_path", TMP) # antes do _ready: o teste não escreve no recorde do jogador

func _initialize() -> void:
	await process_frame
	DirAccess.remove_absolute(TMP)
	node_added.connect(_on_node_added)
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(5)
	check(main.campaign.phase == 1 and not main.shop_open, "partida nova começa na fase 1")

	# fase 1 -> loja (compra a escopeta) -> fase 2 -> loja (compra a AK) -> fase 3
	p.grenades = 5
	await _finish_phase()
	var at_shop2 := {"money": main.shop.money, "kills": main.kills, "grenades": p.grenades}
	check(at_shop2["money"] == 1000, "a fase 1 pagou 1000 (%d)" % at_shop2["money"])
	check(main.shop_buy("shotgun"), "comprou a escopeta")
	await _next_phase()
	await _finish_phase()
	check(main.shop_buy("ak"), "comprou a AK")
	await _next_phase()
	check(main.campaign.phase == 3, "está na fase 3")

	# morreu na 3: volta à loja antes da 2, com o que tinha lá
	await _die_and_retry()
	await _until_shop()
	check(main.campaign.phase == 2, "morreu na 3, volta para a 2 (%d)" % main.campaign.phase)
	check(main.shop.money == at_shop2["money"], "com o dinheiro daquela hora (%d)" % main.shop.money)
	check(main.shop.owned == (["rifle"] as Array[String]), "sem as armas compradas depois (%s)" % str(main.shop.owned))
	check(p.primary == "rifle" and p.pistol_level == 0, "com a arma daquela hora")
	check(p.grenades == at_shop2["grenades"], "com as granadas daquela hora (%d)" % p.grenades)
	check(main.kills == at_shop2["kills"], "as mortes da tentativa perdida não contam (%d)" % main.kills)
	check(p.health == p.max_health and not p.dead, "vivo e inteiro")
	await _next_phase()
	check(main.campaign.phase == 2 and main.campaign.phase_kills == 0, "a fase 2 é jogada inteira")

	# morreu na 2: volta para a 1, do zero
	await _die_and_retry()
	check(main.campaign.phase == 1 and main.campaign.phase_kills == 0, "morreu na 2, volta para a 1")
	check(not main.shop_open and main.shop.money == 0 and main.shop.owned == (["rifle"] as Array[String]), "a fase 1 começa do zero")

	# morreu na 1: repete a 1
	await _die_and_retry()
	check(main.campaign.phase == 1 and main.campaign.state == "fight", "morreu na 1, repete a 1")

	# testando pelo Jogar fase.bat não há loja guardada: usa o dinheiro de teste
	var checkpoint: GDScript = load("res://scripts/checkpoint.gd")
	checkpoint.forget()
	main.campaign.start(5)
	await _die_and_retry()
	await _until_shop()
	check(main.campaign.phase == 4 and main.shop.money == Shop.dev_money(4), "sem checkpoint guardado, abre a loja antes da 4 com o dinheiro de teste")

	# zerou o jogo: o Enter começa uma partida nova
	await _next_phase()
	main.campaign.state = "won"
	Input.action_press("restart")
	var old := main
	await _frames(2)
	Input.action_release("restart")
	for i in 60:
		if current_scene != null and current_scene != old:
			break
		await process_frame
	main = current_scene
	p = main.player
	await _frames(3)
	check(main.campaign.phase == 1 and main.shop.money == 0 and not main.shop_open, "depois da vitória, partida nova na fase 1")

	await _check_slot_checkpoint()

	DirAccess.remove_absolute(TMP)
	finish()

## Na loja 3, compra o segundo espaço e a AK.
func _buy_slot_and_ak() -> void:
	check(main.campaign.phase == 3 and main.shop.money == 3000, "na loja 3 com $3.000 (fase %d, %d)" % [main.campaign.phase, main.shop.money])
	check(not main.shop.extra_slot and p.primaries == (["rifle"] as Array[String]), "chega sem o espaço (%s)" % str(p.primaries))
	check(main.shop_buy_slot() and main.shop_buy("ak"), "comprou o espaço e a AK")

## Morrer devolve o espaço e as duas armas, ou tira o espaço comprado depois.
func _check_slot_checkpoint() -> void:
	var both: Array[String] = ["rifle", "ak"]
	if main.in_menu: # depois da vitória o menu abre
		main._on_menu_play()
	await _finish_phase() # fase 1
	await _next_phase()
	await _finish_phase() # fase 2
	_buy_slot_and_ak()
	await _next_phase()
	await _finish_phase() # fase 3
	await _next_phase()
	check(main.campaign.phase == 4, "está na fase 4")
	await _die_and_retry()
	await _until_shop()
	check(main.campaign.phase == 3 and not main.shop.owned.has("ak"), "morreu na 4, volta à loja 3 sem a AK")
	_buy_slot_and_ak()
	await _next_phase()
	await _finish_phase() # fase 3
	await _next_phase()
	await _finish_phase() # fase 4
	await _next_phase()
	check(main.campaign.phase == 5, "está na fase 5")
	await _die_and_retry()
	await _until_shop()
	check(main.campaign.phase == 4 and main.shop.extra_slot, "morreu na 5, volta à loja 4 com o espaço")
	check(p.primaries == both and p.primary == "ak" and p.weapon == "ak", "e com as duas armas (%s, %s)" % [str(p.primaries), p.primary])
	check(main.shop.slot == 0, "com os dois cheios a loja abre no espaço 1")
