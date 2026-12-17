extends "res://tools/tests/test_base.gd"
## Rodar com --fixed-fps 60. Cobre o sorteio, a vida e o combate dos cinco infectados.

var main: Node

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.pending = 0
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

func _check_horde() -> void:
	var counts := {}
	for i in 10:
		main._spawn_zombie()
	for z in main.zombies_node.get_children():
		counts[z.kind] = counts.get(z.kind, 0) + 1
		z.queue_free()
	check(counts == {
		Zombie.Kind.ZOMBIEGIRL: 3, Zombie.Kind.ROMERO: 3, Zombie.Kind.PARASITE: 1,
		Zombie.Kind.PUMPKINHULK: 1, Zombie.Kind.DOG: 2,
	}, "a horda traz os cinco tipos (%s)" % counts)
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

func _check_shot_at_dog() -> void:
	var dog := Zombie.new()
	dog.setup(main, main.player, 0.0, Zombie.Kind.DOG)
	dog.position = Vector3(3, 0, 0)
	main.zombies_node.add_child(dog)
	for i in 54:
		await physics_frame
	var player: Player = main.player
	var point := dog.global_position + Vector3.UP * Zombie.DOG_BODY_HEIGHT
	var origin: Vector3 = main.cam.global_position
	# Projeta o cursor sobre o cachorro no plano usado pelo jogo.
	player.aim_point = origin.lerp(point, (origin.y - Player.GUN_HEIGHT) / (origin.y - point.y))
	player._shoot()
	check(is_equal_approx(dog.hp, 65.0 - Player.WEAPONS["rifle"]["dmg"]), "o tiro da M4 alcança o tronco baixo")
	dog.queue_free()
	await physics_frame
