extends "res://tools/tests/test_base.gd"
## Os infectados extras da luta do Rei (nascem fora da campanha): nascem como os outros, não contam na fila nem na
## fita, a metade rastejando não conta como viva e eles só soltam munição, nunca granada.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_extras.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	main.start_phase(6)
	main.pending = 0 # a horda normal não nasce
	_clear()
	await _frames(10)
	if not main.has_method("spawn_extra"):
		check(false, "o main tem o spawn_extra(pos)")
		finish()
		return
	await _test_spawn()
	await _test_death()
	await _test_crawl_does_not_count()
	await _test_only_ammo()
	_test_horde_unchanged()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _clear() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _kill(z: Zombie) -> void:
	z.take_damage(99999.0, Vector3.FORWARD, z.global_position + Vector3.UP)

func _test_spawn() -> void:
	var z: Zombie = main.spawn_extra(Vector3(4, 0, 4))
	check(z.is_in_group("zombies") and z.is_in_group(BossFight.EXTRA_GROUP), "nasce nos grupos zombies e boss_extras")
	check(absf(z.global_position.x - 4.0) < 0.01 and absf(z.global_position.z - 4.0) < 0.01, "começa onde mandaram, na horizontal")
	check(z.state == "rise" and z.model.position.y < -1.0, "sai do chão como os outros")
	check(is_equal_approx(z.hp, main.campaign.stats()["hp"]), "tem a vida da fase 6 (%.0f)" % z.hp)
	check(BossFight.count_extras(self) == 1, "conta 1 extra")
	_kill(z)
	z.queue_free()
	await _frames(2)

func _test_death() -> void:
	_clear()
	var z: Zombie = main.spawn_extra(Vector3(4, 0, 4))
	var kills: int = main.kills
	var phase_kills: int = main.campaign.phase_kills
	var tape := HudTape.row_numbers(main.campaign)
	_kill(z)
	check(main.kills == kills + 1, "o extra morto entra em kills")
	check(main.campaign.phase_kills == phase_kills, "mas não anda a fase")
	check(HudTape.row_numbers(main.campaign) == tape, "nem mexe na fita")
	check(BossFight.count_extras(self) == 0, "e some da conta dos vivos")
	z.queue_free()
	await _frames(2)

func _test_crawl_does_not_count() -> void:
	_clear()
	var z: Zombie = main.spawn_extra(Vector3(4, 0, 4))
	check(BossFight.count_extras(self) == 1, "um extra vivo")
	z.explode_damage(99999.0, Vector3(1, 0, 0))
	check(z.state == "crawl", "a granada deixa a metade rastejando (%s)" % z.state)
	check(BossFight.count_extras(self) == 0, "a metade rastejando não conta como viva")
	z.queue_free()
	await _frames(2)

func _test_only_ammo() -> void:
	_clear()
	p.grenades = 0
	p.reserve[p.primary] = p.max_reserve[p.primary] / 2
	for i in 300:
		var z: Zombie = main.spawn_extra(Vector3(9, 0, 9))
		_kill(z)
		z.queue_free()
	var pickups: Array = main.world.get_children().filter(func(n: Node) -> bool: return n is Pickup)
	var grenades: int = pickups.filter(func(n: Node) -> bool: return n.kind == "grenade").size()
	var ammo: int = pickups.filter(func(n: Node) -> bool: return n.kind == "ammo").size()
	check(grenades == 0, "300 extras mortos: nenhuma granada no chão (%d)" % grenades)
	check(ammo >= 1, "e pelo menos uma caixa de munição (%d)" % ammo)
	await _frames(2)

func _test_horde_unchanged() -> void:
	_clear()
	main._spawn_zombie()
	var z: Zombie = main.zombies_node.get_child(main.zombies_node.get_child_count() - 1)
	check(not z.is_in_group(BossFight.EXTRA_GROUP), "o infectado da horda não é extra")
	check(z.killed.is_connected(main._on_zombie_killed), "e continua ligado ao _on_zombie_killed")
	check(not z.killed.is_connected(main._on_extra_killed), "sem o _on_extra_killed")
