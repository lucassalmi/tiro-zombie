extends "res://tools/tests/test_base.gd"
## O feixe curtinho dos olhos do magro: montagem, lugar nos olhos e quando liga e desliga no jogo.
## Rodar com: --fixed-fps 60

var main: Node

func _beam(n: Node3D) -> Node3D:
	return n.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D

func _cones(n: Node3D) -> Array:
	var beam := _beam(n)
	return beam.find_children("*", "MeshInstance3D", true, false) if beam != null else []

func _check_built() -> void:
	var a := ZombieLook.build("magro")
	var b := ZombieLook.build("magro")
	var beam := _beam(a)
	check(beam != null and _cones(a).size() == 2, "o magro tem o feixe com 2 cones")
	check(beam != null and not beam.visible, "o feixe nasce apagado")
	for n in ZombieLook.WALKER_MODELS:
		var other := ZombieLook.build(n)
		check(_beam(other) == null, "%s não tem feixe" % n)
		other.free()
	if _cones(a).size() == 2 and _cones(b).size() == 2:
		var ma := _cones(a)[0] as MeshInstance3D
		var mb := _cones(b)[0] as MeshInstance3D
		var mat := (ma.mesh as CylinderMesh).material as ShaderMaterial
		check(ma.mesh == mb.mesh, "dois magros dividem a mesma malha")
		check(mat != null and mat == (mb.mesh as CylinderMesh).material, "dois magros dividem o mesmo material")
		var code := mat.shader.code if mat != null else ""
		check(code.contains("blend_add") and code.contains("unshaded") and code.contains("depth_draw_never"), "o feixe é luz somada, sem sombra própria")
		for cone in _cones(a):
			check((cone as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "o cone não faz sombra")
			check((cone as MeshInstance3D).layers == ZombieLook.RENDER_LAYER, "o cone na camada dos zumbis")
	a.free()
	b.free()

func _check_place() -> void:
	var model := ZombieLook.build("magro")
	get_root().add_child(model)
	for i in 3:
		await process_frame
	var sides := {}
	var h := ZombieLook.TARGET_HEIGHT
	for cone in _cones(model):
		var mi := cone as MeshInstance3D
		var half := (mi.mesh as CylinderMesh).height * 0.5
		var eye := mi.global_transform * Vector3(0, half, 0)
		var mouth := mi.global_transform * Vector3(0, -half, 0)
		var side := signf(eye.x)
		sides[side] = true
		var expected := Vector3(side * ZombieEyeBeam.EYE_SIDE, ZombieEyeBeam.EYE_HEIGHT, ZombieEyeBeam.EYE_FORWARD) * h
		check(eye.distance_to(expected) < 0.03, "o feixe sai do olho (%s, esperado %s)" % [eye, expected])
		var length := eye.distance_to(mouth)
		check(absf(length - ZombieEyeBeam.LENGTH) <= 0.01, "o feixe tem uns 2 cm (%.3f)" % length)
		check(mouth.z > eye.z and mouth.y < eye.y, "o feixe vai para a frente e um pouco para baixo")
	check(sides.size() == 2, "um cone em cada olho")
	model.free()

func _magro(pos: Vector3) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = true
	z.look = ZombieLook.RUNNER_MODEL
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _tick(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _lit(z: Zombie) -> bool:
	var beam := _beam(z.model)
	return beam != null and beam.visible

func _check_in_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	main.player.global_position = Vector3.ZERO

	var shot := _magro(Vector3(0, 0, -12))
	check(shot.state == "rise" and not _lit(shot), "saindo do chão: apagado")
	await _tick(60)
	check(shot.state == "chase" and _lit(shot), "perseguindo: aceso")
	shot.take_damage(9999.0, Vector3(0, 0, 1), shot.global_position + Vector3(0, 1, 0))
	check(shot.state == "dead" and not _lit(shot), "morto a tiro: apagado")

	var blown := _magro(Vector3(4, 0, -12))
	await _tick(80)
	blown.explode_damage(9999.0, Vector3(0, 0, 1))
	check(blown.state == "crawl" and _lit(blown), "a metade rastejando continua com o feixe")
	await _tick(int((Zombie.CRAWL_TIME + 0.2) * 60.0))
	check(is_instance_valid(blown) and not _lit(blown), "quando a metade começa a afundar, apaga")

func _initialize() -> void:
	await process_frame
	_check_built()
	await _check_place()
	await _check_in_game()
	main.queue_free()
	await process_frame
	finish()
