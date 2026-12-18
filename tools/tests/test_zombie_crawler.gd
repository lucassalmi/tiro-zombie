extends "res://tools/tests/test_base.gd"
## Testa a morte por granada: a metade de cima rasteja, some sozinha e não conta como zumbi vivo.
## Rodar com: --fixed-fps 60

var main: Node

func _make(pos: Vector3, kind := Zombie.Kind.ROMERO) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0, kind)
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _tick(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla os zumbis
	main.player.global_position = Vector3.ZERO

	# (e) morto a tiro: morte normal
	var shot := _make(Vector3(0, 0, -12))
	await _tick(80)
	shot.hp = 1.0
	shot.take_damage(50.0, Vector3(0, 0, 1), shot.global_position + Vector3(0, 1, 0))
	check(shot.anim.current_animation == ZombieLook.anim_name("Death"), "tiro: toca z/Death")
	check(not shot.is_in_group("crawlers"), "tiro: não rasteja")

	# (a) morto por granada
	var z := _make(Vector3(0, 0, -6))
	await _tick(80)
	var alive_before: int = main.alive_count()
	var d0 := z.global_position.distance_to(main.player.global_position)
	z.hp = 1.0
	z.explode_damage(300.0, Vector3(0, 0, -3))
	check(z.is_in_group("crawlers"), "granada: entra no grupo crawlers")
	check(z.anim.current_animation == ZombieLook.anim_name("CrawlHalf"), "granada: toca z/CrawlHalf")
	check(not z.is_in_group("zombies") and main.alive_count() == alive_before - 1, "granada: fora de zombies e não conta como vivo")
	check(z.collision_layer == 0 and z.collision_mask == 0, "granada: sem colisão")
	# (b) rasteja na direção do soldado
	z.global_position = Vector3(0, 0, -6)
	await _tick(60)
	var moved := Vector3(0, 0, -6).distance_to(z.global_position)
	var closer := Vector3(0, 0, -6).distance_to(Vector3.ZERO) - z.global_position.distance_to(Vector3.ZERO)
	check(moved >= 0.4 and moved <= 0.8 and closer > 0.3, "rasteja ~0,6 m por segundo para o soldado (andou %.2f, chegou %.2f mais perto)" % [moved, closer])
	# (c) some sozinho
	await _tick(int((Zombie.CRAWL_TIME + Zombie.CRAWL_SINK_TIME + 0.5) * 60.0))
	check(not is_instance_valid(z), "depois do tempo, o rastejador some")

	# O cachorro cai de lado, inclusive quando morre por explosão.
	var dog := _make(Vector3(0, 0, -10), Zombie.Kind.DOG)
	await _tick(60)
	dog.explode_damage(300.0, Vector3.FORWARD)
	check(dog.state == "dead" and not dog.is_in_group("crawlers"), "cachorro morre sem rastejar")
	check(dog.anim.current_animation == ZombieLook.anim_name("Death"), "cachorro toca a própria queda")

	# (d) 8 mortos pela mesma explosão: só 6 rastejam
	var crowd: Array[Zombie] = []
	var kinds := [Zombie.Kind.ZOMBIEGIRL, Zombie.Kind.ROMERO, Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK]
	for i in 8:
		crowd.append(_make(Vector3(-8 + i * 2.0, 0, -14), kinds[i % kinds.size()]))
	await _tick(80)
	for c in crowd:
		c.hp = 1.0
		c.explode_damage(300.0, Vector3(0, 0, -2))
	var crawl := 0
	var normal := 0
	for c in crowd:
		if c.is_in_group("crawlers"):
			crawl += 1
		elif c.anim.current_animation == ZombieLook.anim_name("Death"):
			normal += 1
	check(crawl == Zombie.MAX_CRAWLERS and normal == 8 - Zombie.MAX_CRAWLERS, "8 mortos: %d rastejam e %d morrem normal" % [crawl, normal])

	# (f) fim de partida com rastejadores na tela: sem erro, e eles somem junto
	main.queue_free()
	await process_frame
	await process_frame
	check(get_nodes_in_group_count("crawlers") == 0, "ao fechar a partida, nenhum rastejador sobra")
	finish()

func get_nodes_in_group_count(g: String) -> int:
	return get_nodes_in_group(g).size()
