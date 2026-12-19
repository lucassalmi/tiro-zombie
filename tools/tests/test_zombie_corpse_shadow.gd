extends "res://tools/tests/test_base.gd"
## O corpo faz sombra até começar a afundar no chão; afundando, não faz mais (menos desenho por zumbi).
## Rodar com: --fixed-fps 60

var main: Node

func _tick(seconds: float) -> void:
	for i in int(seconds * 60.0):
		main.player.health = main.player.max_health
		await physics_frame

func _zombie(look: String, pos: Vector3) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = look == ZombieLook.RUNNER_MODEL
	z.look = look
	z.position = pos
	main.zombies_node.add_child(z)
	return z

## Quantas malhas do corpo ainda fazem sombra.
func _casting(z: Zombie) -> int:
	return z.model.find_children("*", "MeshInstance3D", true, false).filter(
		func(m): return (m as MeshInstance3D).skin != null and (m as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).size()

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	main.player.global_position = Vector3.ZERO

	var dead := _zombie("homem", Vector3(0, 0, -12))
	var half := _zombie("magro", Vector3(4, 0, -12))
	await _tick(1.5)
	check(_casting(dead) > 0 and _casting(half) > 0, "vivos fazem sombra")
	dead.die_whole(Vector3(0, 0, -1))
	half.explode_damage(9999.0, Vector3(0, 0, -1))
	check(half.state == "crawl", "a metade rasteja")
	await _tick(Zombie.CRAWL_TIME - 0.3)
	check(_casting(half) > 0, "rastejando, ainda faz sombra")
	await _tick(0.6)
	check(is_instance_valid(half) and _casting(half) == 0, "a metade afundando não faz sombra")
	await _tick(5.5 - (Zombie.CRAWL_TIME + 0.3))
	check(_casting(dead) > 0, "o corpo deitado faz sombra")
	await _tick(1.0)
	check(is_instance_valid(dead) and _casting(dead) == 0, "o corpo afundando não faz sombra")
	main.queue_free()
	await process_frame
	finish()
