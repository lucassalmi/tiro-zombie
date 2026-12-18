extends "res://tools/tests/test_base.gd"
## Rodar com --fixed-fps 60. Cobre o sorteio, a vida e o combate dos cinco infectados.

var main: Node

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.waves.break_left = 999.0 # sem ondas: o teste controla os zumbis
	main.auto_aim = Vector3(0, Player.GUN_HEIGHT, -8)
	await physics_frame
	_check_horde()
	await physics_frame
	for kind in Zombie.PROFILES:
		await _check_combat(kind)
	await _check_shot_at_dog()
	main.queue_free()
	await process_frame
	finish()

## A horda vem das ondas: ao longo das 8 ondas da lista, os cinco tipos aparecem,
## e cada onda traz exatamente o que a tabela diz.
func _check_horde() -> void:
	var tipos := {}
	for n in range(1, Waves.ROUNDS.size() + 1):
		var fila := Waves.build_queue(n)
		var conta := {}
		for k in fila:
			conta[k] = int(conta.get(k, 0)) + 1
			tipos[k] = true
		var esperado := {}
		for g in Waves.round_data(n)["grupos"]:
			esperado[g[0]] = int(esperado.get(g[0], 0)) + int(g[1])
		check(conta == esperado, "onda %d traz o que a tabela diz (%s)" % [n, conta])
	check(tipos.size() == Zombie.PROFILES.size(), "as ondas usam os cinco tipos (%d)" % tipos.size())
	# e um zumbi solto nasce do tipo pedido
	main._spawn_zombie(Zombie.Kind.DOG)
	var nascido: Zombie = main.zombies_node.get_child(0)
	check(nascido.kind == Zombie.Kind.DOG, "_spawn_zombie nasce do tipo pedido")
	nascido.queue_free()
	var expected := [100.0, 100.0, 200.0, 300.0, 65.0]
	for kind in Zombie.PROFILES:
		for difficulty in [0.0, 10.0, 50.0]:
			var z := Zombie.new()
			z.setup(main, main.player, difficulty, kind)
			var hp: float = expected[kind] * (1.0 + minf(difficulty * 0.015, 0.6))
			check(is_equal_approx(z.hp, hp), "tipo %d com %.1f de vida após %.0f abates" % [kind, hp, difficulty])
			if kind == Zombie.Kind.DOG:
				check(z.runner and z.speed > 4.9, "cachorro mais rápido que os corredores")
			z.free()

func _check_combat(kind: Zombie.Kind) -> void:
	var label: String = Zombie.Kind.keys()[kind]
	var z := Zombie.new()
	z.setup(main, main.player, 0.0, kind)
	z.runner = kind == Zombie.Kind.DOG
	z.position = Vector3(0, 0, -6)
	main.zombies_node.add_child(z)
	var shape := z.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
	var cap := shape.shape as CapsuleShape3D
	check(z.collision_layer == 0 and z.anim.current_animation == "z/Rise", label + " surge sem colisão")
	if kind in [Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK]:
		check(cap.radius > 0.38 and cap.height > 2.0, label + " tem colisão maior")
	for i in 60:
		await physics_frame
	check(z.state == "chase" and z.collision_layer == 4, label + " saiu do chão e persegue")
	if kind != Zombie.Kind.DOG:
		check(z.anim.current_animation == "z/Walk", label + " anda")
		z.runner = true
		z.speed = 3.8
		await physics_frame
	check(z.anim.current_animation == "z/Run", label + " corre")
	for i in 180:
		if z.state == "attack":
			break
		await physics_frame
	check(z.state == "attack" and z.anim.current_animation == "z/Attack", label + " ataca")
	var before: float = main.player.health
	for i in 45:
		await physics_frame
	check(is_equal_approx(before - main.player.health, 12.0), label + " causa dano uma vez por golpe")
	z.take_damage(100.0, Vector3.FORWARD, z.global_position + Vector3.UP)
	var heavy := kind in [Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK]
	check((z.hp > 0.0) == heavy, label + " resistência a 100 de dano")
	z.queue_free()
	main.player.health = 100.0
	await physics_frame

## Regra do cachorro: em pé a arma fica a 1,35 m e o tiro passa por cima das costas dele;
## agachado a arma desce para 0,72 m e o tiro pega.
func _check_shot_at_dog() -> void:
	var player: Player = main.player
	# a cápsula do cachorro é deitada: vai de DOG_BODY_HEIGHT - raio até DOG_BODY_HEIGHT + raio
	var costas: float = Zombie.DOG_BODY_HEIGHT + float(Zombie.PROFILES[Zombie.Kind.DOG]["radius"])
	check(Player.CROUCH_GUN_HEIGHT < costas, "agachado a arma fica abaixo das costas do cachorro (%.2f < %.2f)" % [Player.CROUCH_GUN_HEIGHT, costas])
	check(Player.GUN_HEIGHT > costas, "em pé a arma passa por cima do cachorro (%.2f > %.2f)" % [Player.GUN_HEIGHT, costas])

	for agachado in [false, true]:
		var dog := Zombie.new()
		dog.setup(main, player, 0.0, Zombie.Kind.DOG)
		dog.position = Vector3(3, 0, 0)
		main.zombies_node.add_child(dog)
		for i in 54:
			await physics_frame
		player.crouching = agachado
		player.aim_point = dog.global_position
		player.aim_point.y = player.gun_height()
		player._shoot()
		if agachado:
			check(dog.hp < 65.0, "agachado: o tiro pega no cachorro (vida %.0f)" % dog.hp)
		else:
			check(is_equal_approx(dog.hp, 65.0), "em pé: o tiro passa por cima do cachorro (vida %.0f)" % dog.hp)
		dog.queue_free()
		await physics_frame
	player.crouching = false
