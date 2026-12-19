extends "res://tools/tests/test_base.gd"
## Zumbi longe da tela não anima (o processador folga), mas continua andando, perseguindo e atacando igual. A folga da
## caixa que decide isso cobre a sombra mais comprida do sol.
## Rodar com: --fixed-fps 60

var main: Node

func _frames(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _zombie(pos: Vector3, runner: bool) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = runner
	z.look = ZombieLook.RUNNER_MODEL if runner else "homem"
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _lift(z: Zombie) -> ZombieHeadRaise:
	return z.model.find_child(ZombieHeadRaise.NODE_NAME, true, false) as ZombieHeadRaise

func _initialize() -> void:
	await process_frame
	_check_margin()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	main.player.global_position = Vector3.ZERO
	await _check_offscreen()
	main.queue_free()
	await process_frame
	finish()

func _check_margin() -> void:
	var lowest := 90.0
	for h: Dictionary in DayCycle.HOURS:
		lowest = minf(lowest, -(h["sun_rot"] as Vector3).x)
	var expected := ZombieLook.TARGET_HEIGHT / tan(deg_to_rad(lowest))
	check(is_equal_approx(Zombie.shadow_margin(), maxf(2.0, expected)), "a folga é a sombra do sol mais baixo (%.1f m, sol a %.0f°)" % [Zombie.shadow_margin(), lowest])
	check(Zombie.shadow_margin() >= 2.0, "nunca menos de 2 m")

func _check_offscreen() -> void:
	var z := _zombie(Vector3(0, 0, -14), true)
	await _frames(60)
	var box: VisibleOnScreenNotifier3D = z.find_children("*", "VisibleOnScreenNotifier3D", true, false)[0]
	var reach := Zombie.shadow_margin()
	check(box.aabb.size.x >= reach * 2.0 and box.aabb.size.z >= reach * 2.0, "a caixa sobra a folga para cada lado (%s)" % str(box.aabb.size))
	check(box.aabb.end.y >= ZombieLook.TARGET_HEIGHT, "a caixa passa da cabeça")
	check(box.screen_entered.get_connections().size() == 1 and box.screen_exited.get_connections().size() == 1, "a caixa liga e desliga o zumbi")
	box.screen_exited.emit()
	check(not z.anim.active and not _lift(z).active, "fora da tela: sem animação e sem levantar o rosto")
	var at := z.global_position
	var pose := z.anim.current_animation_position
	await _frames(30)
	check(z.global_position.distance_to(at) > 0.5, "continua andando (%.2f m)" % z.global_position.distance_to(at))
	check(is_equal_approx(z.anim.current_animation_position, pose), "a animação fica parada")
	box.screen_entered.emit()
	check(z.anim.active and _lift(z).active, "de volta à tela: anima e levanta o rosto")
	pose = z.anim.current_animation_position
	await _frames(10)
	check(not is_equal_approx(z.anim.current_animation_position, pose), "a animação anda de novo")
	var walker := _zombie(Vector3(5, 0, -14), false)
	walker.set_on_screen(false) # quem não tem rosto para levantar também para
	check(not walker.anim.active, "o zumbi sem feixe também para de animar")
