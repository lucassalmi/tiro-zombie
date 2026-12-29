extends "res://tools/tests/test_base.gd"
## Infectado estourador (plano 28): incha perto do soldado e estoura; morto, estoura também; fere só o soldado.
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_estourador.txt" # nunca o recorde de verdade
const FAR := Vector3(14, 0, -14)

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = TMP
	root.add_child(main)
	current_scene = main
	p = main.player
	_test_swell_warmup_on()
	await _frames(60)
	_test_swell_warmup_off()
	_test_table()
	await _test_birth()
	await _test_swells_and_bursts()
	await _test_sounds()
	await _test_escape()
	await _test_touching()
	await _test_shot_dead()
	await _test_hurts_no_infected()
	await _test_grenade()
	await _test_fire_and_gunner()
	await _test_counting()
	await _test_last_of_phase()
	await _test_no_damage_when_over()
	await _test_phase_change()
	await _test_own_swell()
	await _test_offscreen()
	await _test_spawn_cap()
	await _test_phase_already_won()
	await _test_dead_soldier_does_not_freeze_it()
	await _test_nothing_left_for_the_final_scene()
	DirAccess.remove_absolute(TMP)
	main.queue_free()
	await process_frame
	finish()

## Ao abrir, um estourador é desenhado escondido debaixo do chão, para o primeiro de verdade não engasgar.
func _test_swell_warmup_on() -> void:
	var holder: Node3D = main.world.get_node_or_null("SwellWarmUp")
	var warm := false
	if holder != null:
		for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			var mat := mi.get_surface_override_material(0) as ShaderMaterial
			warm = warm or (mat != null and mat.shader == ZombieLook.SWELL_SHADER)
		check(holder.position.y < -3.0, "o ensaio fica debaixo do chão")
	check(warm, "o shader do inchaço é desenhado na abertura")

func _test_swell_warmup_off() -> void:
	check(main.world.get_node_or_null("SwellWarmUp") == null, "o ensaio some sozinho")

## O último morreu e a fase fechou: o estouro atrasado não tira a fase vencida.
func _test_phase_already_won() -> void:
	await _reset()
	main.campaign.state = "shop"
	p.health = 5.0
	var before := _hazards().size()
	main.spore_burst(p.global_position)
	await _frames(30)
	check(p.health == 5.0 and _hazards().size() == before, "fase vencida: o estouro não fere (%.1f)" % p.health)

## O soldado caiu enquanto ele inchava: estoura do mesmo jeito e não conta para a fase.
func _test_dead_soldier_does_not_freeze_it() -> void:
	await _reset()
	var z := _walker(Vector3(0, 0, -1.8))
	await _frames(20)
	check(z.state == "swell", "começou a inchar (%s)" % z.state)
	p.dead = true
	var kills: int = main.campaign.phase_kills
	await _frames(90)
	check(not is_instance_valid(z), "com o soldado caído ele estoura, não fica congelado")
	check(main.campaign.phase_kills == kills, "depois de o soldado cair não conta para a fase")

## O corte da cena final não leva nuvem nem gosma junto.
func _test_nothing_left_for_the_final_scene() -> void:
	await _reset()
	main.spore_burst(FAR)
	check(main.fx.burst.active_count() > 0, "há um estouro no ar")
	var scene := FinalScene.new()
	scene.main = main
	scene._clear_loose()
	scene.free()
	check(main.fx.burst.active_count() == 0, "o corte apaga o estouro")

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Soldado no meio, sem infectado, sem colete, vida cheia.
func _reset(phase := 2) -> void:
	Input.action_release("move_down")
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	main.start_phase(phase)
	main.pending = 0
	p.dead = false
	p.state = "aim"
	p.controls_locked = false
	main._release_lock = false
	p.untouchable = false
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	await _frames(3) # o que a troca de fase apagou some de vez
	p.health = p.max_health
	p.armor = 0.0

## Um infectado já fora do chão, ligado à conta da fase.
func _walker(pos: Vector3, burster := true) -> Zombie:
	var z: Zombie = main._make_zombie(pos, burster)
	z.killed.connect(main._on_zombie_killed)
	z.state = "chase"
	z.collision_layer = 4
	z.model.position.y = 0.0
	return z

## Parado no lugar (os testes que não querem perseguição).
func _still(pos: Vector3, burster := true) -> Zombie:
	var z := _walker(pos, burster)
	z.speed = 0.0
	return z

func _hazards() -> Array:
	return get_nodes_in_group(GroundHazard.GROUP)

func _skin(z: Zombie) -> MeshInstance3D:
	return z.model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D

func _shoot(z: Zombie, source := "") -> void:
	z.take_damage(9999.0, Vector3.FORWARD, z.global_position + Vector3.UP, 0.0, source)

# ---------------- regras ----------------

func _test_table() -> void:
	var want := [0.0, 0.04, 0.05, 0.06, 0.07, 0.08, 0.08]
	for n in 7:
		check(is_equal_approx(Phases.TABLE[n].get("burster", -1.0), want[n]), "fase %d: chance de estourador %.2f" % [n + 1, want[n]])
	check(Zombie.MAX_BURSTERS == 4, "no máximo 4 vivos")
	check(not ZombieLook.BURSTER_MODEL in ZombieLook.WALKER_MODELS, "o modelo dele não entra no sorteio comum")

## Anda devagar, aguenta mais, e nascer um não muda o sorteio dos outros.
func _test_birth() -> void:
	await _reset()
	var stats: Dictionary = main.campaign.stats()
	for i in 40:
		var z := _still(FAR)
		check(not z.runner and z.look == ZombieLook.BURSTER_MODEL, "nunca corre e usa o modelo dele")
		check(z.speed == 0.0, "parado no teste")
		check(is_equal_approx(z.hp, stats["hp"] * 1.3), "vida 1,3 da fase (%.0f)" % z.hp)
		z.free()
		var walker: Zombie = main._make_zombie(FAR, true)
		check(walker.speed >= (1.5 + stats["walk_bonus"]) * 0.85 - 0.001 and walker.speed <= (2.2 + stats["walk_bonus"]) * 0.85 + 0.001,
			"0,85 da velocidade de quem anda (%.2f)" % walker.speed)
		walker.free()
	var runs: Array = []
	for burster in [false, true]:
		seed(77)
		var first: Zombie = main._make_zombie(FAR, burster)
		var second: Zombie = main._make_zombie(FAR, false)
		runs.append([second.runner, second.speed, second.hp])
		first.free()
		second.free()
	check(runs[0] == runs[1], "o seguinte sai igual (%s e %s)" % [runs[0], runs[1]])

func _test_swells_and_bursts() -> void:
	await _reset()
	var z := _walker(Vector3(0, 0, -3.5))
	for i in 180:
		if z.state == "swell":
			break
		check(p.health == p.max_health, "não dá soco enquanto chega")
		await physics_frame
	check(z.state == "swell", "perto do soldado ele incha (%s)" % z.state)
	var at := z.global_position
	check(at.distance_to(p.global_position) <= Zombie.SWELL_RANGE + 0.05 and at.distance_to(p.global_position) > 1.8, "começa a 2,3 m (%.2f)" % at.distance_to(p.global_position))
	await _frames(60)
	check(is_instance_valid(z) and z.state == "swell" and z.global_position.distance_to(at) < 0.05, "parado, ainda inchando aos 1,0 s")
	var swell: float = _skin(z).get_instance_shader_parameter("swell")
	check(swell > 0.8, "a barriga está inchada (%.2f)" % swell)
	check(p.health == p.max_health, "sem dano antes do estouro")
	await _frames(10)
	check(not is_instance_valid(z), "estourou aos 1,1 s e o corpo sumiu")
	check(p.health < p.max_health - 8.0, "parado ao lado leva dano (%.0f)" % p.health)
	check(_hazards().size() == 1, "fica a nuvem")
	var cloud: GroundHazard = _hazards()[0]
	check(cloud.radius == 2.2 and cloud.player_dps == 8.0 and cloud.infected_dps == 0.0 and cloud.boss_dps == 0.0, "nuvem de 2,2 m, só no soldado")
	await _frames(170)
	check(_hazards().is_empty(), "a nuvem acaba em 2,5 s")

## O aviso é ouvido quando começa a inchar, e o estouro uma vez; morto a tiro, só o estouro.
func _test_sounds() -> void:
	await _reset()
	var heard: Array[String] = []
	var listen := func(n: String, _positional: bool) -> void: heard.append(n)
	main.sfx.played.connect(listen)
	_still(Vector3(0, 0, -2.0))
	await _frames(10)
	check(heard.count("burster_swell") == 1 and not "burster_pop" in heard, "a pele estica ao inchar")
	await _frames(70)
	check(heard.count("burster_swell") == 1 and heard.count("burster_pop") == 1, "e rasga no estouro")
	heard.clear()
	_shoot(_still(FAR))
	await _frames(25)
	check(heard.count("burster_pop") == 1 and not "burster_swell" in heard, "morto a tiro, só o estouro")
	main.sfx.played.disconnect(listen)

## Quem anda para trás desde o começo do inchaço escapa do estouro e da nuvem.
func _test_escape() -> void:
	await _reset()
	var z := _walker(Vector3(0, 0, -2.3))
	await _frames(3)
	check(z.state == "swell", "já começou a inchar (%s)" % z.state)
	Input.action_press("move_down")
	await _frames(120)
	Input.action_release("move_down")
	check(not is_instance_valid(z), "estourou")
	check(p.health == p.max_health, "quem recua escapa (%.0f)" % p.health)

## Encostado leva quase o máximo, nunca mais que 40; o colete segura.
func _test_touching() -> void:
	await _reset()
	main.spore_burst(Vector3(0.2, 0, 0))
	var taken := p.max_health - p.health
	check(taken > 34.0 and taken <= 40.0, "encostado leva até 40 (%.1f)" % taken)
	await _reset()
	p.armor = 50.0
	main.spore_burst(Vector3(0.2, 0, 0))
	check(p.health == p.max_health and p.armor < 16.0, "o colete segura (%.1f)" % p.armor)
	await _reset()
	main.spore_burst(Vector3(3.5, 0, 0))
	check(p.health == p.max_health, "a 3,5 m não pega")

func _test_shot_dead() -> void:
	await _reset()
	var z := _still(FAR)
	var kills: int = main.kills
	var counted: int = main.campaign.phase_kills
	_shoot(z)
	check(z.state == "pop" and not z.is_in_group("zombies"), "morto a tiro, incha num instante (%s)" % z.state)
	check(main.kills == kills + 1 and main.campaign.phase_kills == counted + 1, "conta nas MORTES e na fase")
	_shoot(z)
	check(main.kills == kills + 1, "atirar de novo não conta outra vez")
	await _frames(5)
	check(is_instance_valid(z) and _hazards().is_empty(), "ainda não estourou")
	await _frames(15)
	check(not is_instance_valid(z) and _hazards().size() == 1, "estoura em 0,25 s")
	check(get_nodes_in_group("crawlers").is_empty(), "sem metade rastejando")

## Nem outro estourador, nem quem está colado: o estouro e a nuvem não ferem infectado.
func _test_hurts_no_infected() -> void:
	await _reset()
	var bomb := _still(FAR)
	var near := _still(FAR + Vector3(0.9, 0, 0), false)
	var other := _still(FAR + Vector3(-0.9, 0, 0))
	var hp := [near.hp, other.hp]
	_shoot(bomb)
	await _frames(200)
	check(near.hp == hp[0] and other.hp == hp[1] and other.state == "chase", "ninguém perto perde vida (%s, %s)" % [near.hp, other.hp])
	check(not near.on_fire() and not other.on_fire(), "nem pega fogo")

## Uma granada no meio de vários: cada um estoura uma vez.
func _test_grenade() -> void:
	await _reset()
	var list: Array = []
	for i in 4:
		list.append(_still(FAR + Vector3(i * 0.8, 0, 0)))
	var before: int = main.campaign.phase_kills
	main.explode(FAR + Vector3(1.2, 0, 0))
	check(list.all(func(z: Zombie) -> bool: return z.state == "pop"), "granada: estouram, não rastejam")
	check(get_nodes_in_group("crawlers").is_empty(), "nenhuma metade rastejando")
	await _frames(20)
	check(main.campaign.phase_kills == before + 4 and _hazards().size() == 4, "um estouro por estourador (%d)" % _hazards().size())

func _test_fire_and_gunner() -> void:
	await _reset()
	var z := _still(FAR)
	z.catch_fire(9999.0, 1.0, 0.0)
	await _frames(2)
	check(is_instance_valid(z) and z.state == "pop" and not z.on_fire(), "morto pelo fogo, estoura")
	await _frames(20)
	var shot := _still(FAR)
	var kills: int = main.kills
	_shoot(shot, DoorGunner.SOURCE)
	await _frames(20)
	check(not is_instance_valid(shot) and main.kills == kills, "o atirador do helicóptero mata, estoura e fica fora das MORTES")

## O que se estoura sozinho fecha a conta da fase, mas não é morte do soldado.
func _test_counting() -> void:
	await _reset()
	var z := _still(Vector3(0, 0, -2.0))
	var kills: int = main.kills
	var counted: int = main.campaign.phase_kills
	await _frames(90)
	check(not is_instance_valid(z), "estourou sozinho")
	check(main.campaign.phase_kills == counted + 1, "conta uma vez para a fase (%d)" % (main.campaign.phase_kills - counted))
	check(main.kills == kills, "não entra nas MORTES")

func _test_last_of_phase() -> void:
	await _reset()
	main.campaign.phase_kills = main.campaign.goal() - 1
	main.campaign.called = main.campaign.goal()
	var z := _still(Vector3(0, 0, -2.0))
	await _frames(90)
	check(main.campaign.state == "shop", "o último é um estourador: a fase fecha (%s)" % main.campaign.state)
	await _frames(400)
	check(main.shop_open and _hazards().is_empty() and get_nodes_in_group(Zombie.BURSTING_GROUP).is_empty(), "a loja abre sem estouro pendente")
	var health := p.health
	main.close_shop()
	await _frames(30)
	check(p.health >= health, "nada atrasado fere depois da loja")

func _test_no_damage_when_over() -> void:
	await _reset()
	main.shop_open = true
	main.spore_burst(p.global_position)
	check(p.health == p.max_health, "com a loja aberta não fere")
	main.shop_open = false
	await _reset()
	main.campaign.state = "won"
	main.spore_burst(p.global_position)
	await _frames(30)
	check(p.health == p.max_health, "depois da vitória não fere")
	await _reset()
	p.dead = true
	p.health = 0.0
	main.spore_burst(p.global_position)
	check(p.health == 0.0, "soldado caído não é ferido de novo")

func _test_phase_change() -> void:
	await _reset()
	var z := _still(Vector3(0, 0, -2.0))
	_shoot(z)
	check(z.is_in_group(Zombie.BURSTING_GROUP), "estourando fica num grupo próprio")
	main.start_phase(3)
	main.pending = 0
	await _frames(30)
	check(not is_instance_valid(z) and _hazards().is_empty() and p.health == p.max_health, "a troca de fase leva o estouro pendente")

## O material é dividido; o inchaço é de cada um.
func _test_own_swell() -> void:
	await _reset()
	var a := _still(Vector3(0, 0, -2.0))
	var b := _still(FAR)
	await _frames(40)
	check(_skin(a).get_surface_override_material(0) == _skin(b).get_surface_override_material(0), "os dois dividem o material")
	var first: float = _skin(a).get_instance_shader_parameter("swell")
	var second: float = _skin(b).get_instance_shader_parameter("swell")
	check(first > 0.3 and second == 0.0, "inchar um não incha o outro (%.2f e %.2f)" % [first, second])

## Fora da tela a animação para; o inchaço e o estouro seguem.
func _test_offscreen() -> void:
	await _reset()
	var z := _still(Vector3(0, 0, -2.0))
	await _frames(3)
	z.set_on_screen(false)
	await _frames(80)
	check(not is_instance_valid(z) and p.health < p.max_health, "estoura mesmo sem a animação")

func _test_spawn_cap() -> void:
	await _reset(7)
	for i in 300:
		main._spawn_zombie()
	var alive := get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.burster).size()
	check(alive == 4, "no máximo 4 vivos (%d)" % alive)
	await _reset(1)
	for i in 100:
		main._spawn_zombie()
	check(not get_nodes_in_group("zombies").any(func(z: Zombie) -> bool: return z.burster), "nenhum na fase 1")
	await _reset(7)
	for i in 60:
		main.spawn_extra(FAR)
	check(not get_nodes_in_group("zombies").any(func(z: Zombie) -> bool: return z.burster), "nunca entre os extras do Rei")
	await _reset()
