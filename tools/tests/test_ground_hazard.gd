extends "res://tools/tests/test_base.gd"
## Chão que queima: dano por segundo no infectado, no chefe e no soldado, o fogo que continua no infectado depois
## de sair, duas poças sem somar, a morte pelo fogo contando uma vez e o fogo sumindo na troca de fase.
## Rodar com: --fixed-fps 60

const RADIUS := 3.0
const LIFE := 6.0
const INFECTED := 60.0
const BOSS := 25.0
const SOLDIER := 12.0
const AFTER := 1.5
const FAR := Vector3(14, 0, -14) # longe do soldado: ninguém ataca

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fogo.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(10)
	_reset()
	if not ResourceLoader.exists("res://scripts/ground_hazard.gd"):
		check(false, "existe o chão que queima")
		finish()
		return
	await _test_infected_rate()
	await _test_outside()
	await _test_afterburn()
	await _test_two_pools()
	await _test_burn_damage_is_quiet()
	await _test_counts_once()
	await _test_soldier()
	await _test_boss()
	await _test_life()
	await _test_phase_change()
	await _test_last_of_phase()
	main.queue_free()
	await process_frame
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Soldado inteiro no meio da arena, sem ninguém vivo nem fogo, na fase 1.
func _reset() -> void:
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	main.start_phase(1)
	main.pending = 0
	p.dead = false
	p.health = p.max_health
	p.armor = 0.0
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.untouchable = false

func _pool(at: Vector3, infected := INFECTED, boss := BOSS, soldier := SOLDIER, life := LIFE) -> Node3D:
	var h: Node3D = load("res://scripts/ground_hazard.gd").new()
	h.position = at
	h.setup(main, RADIUS, life, infected, boss, soldier, AFTER)
	main.world.add_child(h)
	return h

## Um infectado parado em `at`, com vida de sobra, contando como os da horda.
func _zombie(at: Vector3, hp := 10000.0) -> Zombie:
	var z: Zombie = main._make_zombie(at)
	z.killed.connect(main._on_zombie_killed)
	z.speed = 0.0
	z.hp = hp
	z.state = "chase"
	z.collision_layer = 4
	z.model.position.y = 0.0
	return z

func _pools() -> int:
	return get_nodes_in_group("ground_hazards").size()

func _test_infected_rate() -> void:
	_reset()
	var z := _zombie(FAR)
	_pool(FAR + Vector3(2.8, 0, 0))
	await _frames(120)
	var lost := 10000.0 - z.hp
	check(absf(lost - 2.0 * INFECTED) <= 4.0, "infectado perde 60 por segundo (%.1f em 2 s)" % lost)

func _test_outside() -> void:
	_reset()
	var z := _zombie(FAR)
	_pool(FAR + Vector3(RADIUS + 0.2, 0, 0))
	p.health = 100.0
	await _frames(60)
	check(z.hp == 10000.0, "fora do raio não queima (%.1f)" % z.hp)
	check(p.health == 100.0, "nem o soldado longe")

func _test_afterburn() -> void:
	_reset()
	var z := _zombie(FAR)
	var h := _pool(FAR)
	await _frames(30)
	h.remove_from_group("ground_hazards")
	h.queue_free() # como quem saiu da poça
	var before := z.hp
	await _frames(60)
	var one := before - z.hp
	await _frames(120)
	var total := before - z.hp
	check(one > INFECTED * 0.35 and one < INFECTED * 0.65, "fora da poça continua com metade da força (%.1f em 1 s)" % one)
	var most := INFECTED * 0.5 * AFTER + INFECTED * 0.3
	check(total > INFECTED * 0.5 * AFTER - 3.0 and total < most, "por uns 1,5 s e apaga (%.1f no total)" % total)
	var settled := z.hp
	await _frames(30)
	check(z.hp == settled, "apagou")

func _test_two_pools() -> void:
	_reset()
	var z := _zombie(FAR)
	_pool(FAR)
	_pool(FAR)
	await _frames(60)
	var lost := 10000.0 - z.hp
	check(absf(lost - INFECTED) <= 3.0, "duas poças não somam no infectado (%.1f)" % lost)
	_reset()
	_pool(p.global_position)
	_pool(p.global_position, INFECTED, BOSS, SOLDIER * 2.0)
	p.health = 100.0
	await _frames(60)
	check(absf((100.0 - p.health) - SOLDIER * 2.0) <= 1.0, "no soldado vale a mais forte (%.1f)" % (100.0 - p.health))

func _test_burn_damage_is_quiet() -> void:
	_reset()
	var z := _zombie(FAR)
	var heard: Array[String] = []
	var on_play := func(n: String, _pos: bool) -> void: heard.append(n)
	main.sfx.played.connect(on_play)
	var at := z.global_position
	z.burn_damage(10.0)
	main.sfx.played.disconnect(on_play)
	check(z.hp == 9990.0, "burn_damage tira vida")
	check(not heard.has("hit") and z._stagger == 0.0 and z._knock == Vector3.ZERO, "sem som, tropeço nem empurrão (%s)" % str(heard))
	check(z.global_position == at, "sem sair do lugar")

## A morte pelo fogo conta uma vez para a fase e nas MORTES, e o infectado cai inteiro.
func _test_counts_once() -> void:
	_reset()
	var z := _zombie(FAR, 20.0)
	var kills: int = main.kills
	var phase_kills: int = main.campaign.phase_kills
	_pool(FAR)
	_pool(FAR)
	await _frames(90)
	check(z.state == "dead", "morreu inteiro, sem virar metade rastejando (%s)" % z.state)
	check(main.kills == kills + 1 and main.campaign.phase_kills == phase_kills + 1, "contou uma vez (%d, %d)" % [main.kills - kills, main.campaign.phase_kills - phase_kills])

func _test_soldier() -> void:
	_reset()
	_pool(p.global_position)
	p.health = 100.0
	p.armor = 50.0
	await _frames(120)
	check(absf((100.0 - p.health) - 2.0 * SOLDIER) <= 1.0, "o soldado perde 12 por segundo (%.1f em 2 s)" % (100.0 - p.health))
	check(p.armor == 50.0, "o fogo passa pelo colete")
	_reset()
	_pool(p.global_position)
	main.campaign.state = "won"
	p.health = 100.0
	await _frames(60)
	check(p.health == 100.0, "depois da vitória não fere o soldado")

func _test_boss() -> void:
	_reset()
	var b: Boss = load("res://scripts/boss/abominacao.gd").new()
	b.setup(main, p)
	b.position = FAR
	main.world.add_child(b)
	b.start_walking()
	b.set_physics_process(false) # parado dentro da poça
	b.hp = 5000.0
	_pool(FAR)
	_pool(FAR)
	await _frames(120)
	var lost := 5000.0 - b.hp
	check(absf(lost - 2.0 * BOSS) <= 1.5, "o chefe perde 25 por segundo, sem somar (%.1f em 2 s)" % lost)
	b.hp = 10.0
	var fell := [0]
	b.killed.connect(func(_x: Boss) -> void: fell[0] += 1)
	await _frames(60)
	check(b.is_dead() and fell[0] == 1, "o fogo mata o chefe, uma vez (%d)" % fell[0])
	b.free()

func _test_life() -> void:
	_reset()
	_pool(FAR)
	await _frames(int(LIFE * 60.0) - 20)
	check(_pools() == 1, "a poça dura 6 s")
	await _frames(40)
	check(_pools() == 0, "e apaga")

func _test_phase_change() -> void:
	_reset()
	_pool(p.global_position)
	main.start_phase(2)
	main.pending = 0
	check(_pools() == 0, "some na troca de fase")
	p.health = 100.0
	await _frames(20)
	check(p.health == 100.0, "e não fere mais")
	_reset()
	_pool(p.global_position)
	main.campaign.enter_shop()
	main.open_shop()
	check(_pools() == 0, "a loja aberta apaga o fogo")
	main.close_shop()

## O último da fase morre no fogo: a fase fecha uma vez.
func _test_last_of_phase() -> void:
	_reset()
	var money: int = main.shop.money
	var a := _zombie(FAR, 20.0)
	var b := _zombie(FAR + Vector3(0.5, 0, 0), 20.0)
	main.campaign.phase_kills = main.campaign.goal() - 2
	_pool(FAR)
	await _frames(90)
	check(a.state == "dead" and b.state == "dead", "os dois morreram")
	check(main.campaign.state == "shop" and main.shop.money == money + Phases.get_phase(1)["reward"], "a fase fechou e pagou uma vez (%s, %d)" % [main.campaign.state, main.shop.money - money])
