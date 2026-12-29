extends "res://tools/tests/test_base.gd"
## Testa que a lanterna não projeta a sombra do soldado e da arma no próprio facho.

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var player: Player = main.player
	var meshes := player.rig.find_children("*", "MeshInstance3D", true, false)
	check(meshes.size() > 0, "o soldado tem malhas")
	for mi in meshes:
		check((mi as MeshInstance3D).layers == Player.PLAYER_RENDER_LAYER, "malha do soldado na camada própria (%s)" % mi.name)
	check(player.flashlight.shadow_enabled, "lanterna continua com sombra")
	check(player.flashlight.shadow_caster_mask & Player.PLAYER_RENDER_LAYER == 0, "sombra da lanterna ignora o soldado")
	check(player.flashlight.shadow_caster_mask & 2 != 0, "zumbis continuam fazendo sombra na lanterna")
	check(player.flashlight.light_cull_mask & Player.PLAYER_RENDER_LAYER == 0, "lanterna não acende o soldado nem a arma")
	check(player.flashlight.light_cull_mask & 2 != 0, "lanterna continua acendendo os infectados")
	main.fx.blood_decal(Vector3(3, 0, 3), 1.0)
	var pools: BloodPools = main.fx.pools
	check(pools.stain(pools.count() - 1)["pos"].y == 0.0 and pools.multimesh.mesh is PlaneMesh, "poça de sangue fica deitada no chão: não pinta o soldado")
	_test_phases(main)
	await _test_break(main, 3, false, true)
	await _test_break(main, 7, true, false)
	await _test_death(main)
	main.queue_free()
	await process_frame
	finish()

## A lanterna só acende à noite: apagada nas fases 1, 2 e 7, acesa nas 3, 4, 5 e 6.
func _test_phases(main: Node) -> void:
	for n in range(1, Phases.count() + 1):
		main.start_phase(n)
		check(main.player.flashlight_on == (n >= 3 and n <= 6), "fase %d: lanterna %s" % [n, main.player.flashlight_on])

## De noite o soldado cai: a lanterna apaga e continua apagada.
func _test_death(main: Node) -> void:
	main.start_phase(3)
	main.pending = 0
	var player: Player = main.player
	await physics_frame
	await physics_frame
	check(player.flashlight.visible, "de noite, vivo: acesa")
	player.untouchable = false
	player.take_damage(9999.0)
	for i in 30:
		await physics_frame
	check(player.dead and not player.flashlight.visible, "caído: a lanterna apaga")

## Na loja e na contagem vale a hora da fase que acabou; a da nova entra quando ela começa.
func _test_break(main: Node, n: int, before: bool, after: bool) -> void:
	main.start_at_shop(n)
	check(main.player.flashlight_on == before, "loja antes da fase %d: lanterna %s" % [n, before])
	await process_frame
	await process_frame
	main.close_shop()
	check(main.player.flashlight_on == before, "na contagem da fase %d ainda é a hora anterior" % n)
	var limit := Time.get_ticks_msec() + int((Campaign.BREAK_TIME + 3.0) * 1000.0) # os testes rodam sem a trava: conta tempo, não quadros
	while main.campaign.state != "fight" and Time.get_ticks_msec() < limit:
		await process_frame
	check(main.campaign.state == "fight" and main.player.flashlight_on == after, "fase %d começou: lanterna %s" % [n, after])
