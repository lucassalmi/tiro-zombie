extends "res://tools/tests/test_base.gd"
## Testa que o zumbi novo mantém o jogo igual (cápsula, alcance, dano, sorteio) e usa as animações novas.
## Rodar com: --fixed-fps 60

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0

	# os 4 zumbis ficam prontos ao abrir o jogo, para não engasgar quando cada um aparecer
	check(ZombieLook._sizes.size() == ZombieLook.MODELS.size() and ZombieLook._library != null, "zumbis preparados ao abrir (%d de 4)" % ZombieLook._sizes.size())

	# (a) corredor = o magro; quem anda, um dos outros três
	var ok_run := true
	var seen_runner := false
	var seen_walker := false
	for i in 60:
		var t := Zombie.new()
		t.setup(main, main.player, 0.0)
		if t.runner:
			seen_runner = true
			ok_run = ok_run and t.look == ZombieLook.RUNNER_MODEL
		else:
			seen_walker = true
			ok_run = ok_run and t.look in ZombieLook.WALKER_MODELS
		t.free()
	check(seen_runner and seen_walker and ok_run, "corredor é o magro, quem anda é outro modelo")

	# (c) números de jogo iguais
	check(Zombie.ATTACK_RANGE == 1.35 and Zombie.ATTACK_DAMAGE == 12.0, "alcance e dano do soco iguais")

	# (d) o sorteio de runner/speed/hp é o de antes (mesma semente)
	for difficulty in [0.0, 10.0, 40.0]:
		seed(4242)
		var exp_runner := randf() < clampf(0.35 + difficulty * 0.02, 0.35, 0.8)
		var exp_speed := (randf_range(3.3, 4.3) + minf(difficulty * 0.02, 0.6)) if exp_runner else (randf_range(1.5, 2.2) + minf(difficulty * 0.015, 0.5))
		var exp_hp := 100.0 + minf(difficulty * 1.5, 60.0)
		seed(4242)
		var z0 := Zombie.new()
		z0.setup(main, main.player, difficulty)
		check(z0.runner == exp_runner and is_equal_approx(z0.speed, exp_speed) and is_equal_approx(z0.hp, exp_hp), "sorteio igual ao de antes (dificuldade %.0f)" % difficulty)
		z0.free()

	# (b) cápsula e (e) animações
	main.player.global_position = Vector3(0, 0, 0)
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = false
	z.position = Vector3(0, 0, -9)
	main.zombies_node.add_child(z)
	await physics_frame
	var shape := z.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
	var cap := shape.shape as CapsuleShape3D
	check(is_equal_approx(cap.radius, 0.38) and is_equal_approx(cap.height, 1.75) and is_equal_approx(shape.position.y, 0.92), "cápsula igual (raio 0,38, altura 1,75, y 0,92)")
	for i in 120:
		main.player.health = main.player.max_health
		await physics_frame
	check(z.state == "chase", "zumbi saiu do chão e persegue (estado %s)" % z.state)
	check(z.anim.current_animation == ZombieLook.anim_name("Walk"), "andando toca z/Walk (%s)" % z.anim.current_animation)
	z.runner = true
	for i in 10:
		main.player.health = main.player.max_health
		await physics_frame
	check(z.anim.current_animation == ZombieLook.anim_name("Run"), "correndo toca z/Run (%s)" % z.anim.current_animation)
	var punched := false
	for i in 600:
		main.player.health = main.player.max_health
		await physics_frame
		if z.state == "attack":
			punched = z.anim.current_animation == ZombieLook.anim_name("Punch")
			break
	check(punched, "atacando toca z/Punch")
	main.queue_free()
	await process_frame
	finish()
