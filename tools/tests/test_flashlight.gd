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
	var decal: Decal = main.fx.get_children().filter(func(c: Node) -> bool: return c is Decal).back()
	check(decal.cull_mask & Player.PLAYER_RENDER_LAYER == 0, "poça de sangue não pinta o soldado")
	main.queue_free()
	await process_frame
	finish()
