extends "res://tools/tests/test_base.gd"
## O muro velho: leve para a placa (até 8 leituras de textura por pixel), cinza de concreto, um material só, e o
## tiro nele levanta uma poeira mais clara que o muro, para se ver da câmera do jogo.

func _initialize() -> void:
	await process_frame
	var code := FileAccess.get_file_as_string("res://scripts/arena/wall.gdshader")
	var comments := RegEx.create_from_string("//[^\n]*")
	code = comments.sub(code, "", true)
	var reads := RegEx.create_from_string("\\btexture\\w*\\s*\\(").search_all(code).size()
	check(reads > 0 and reads <= 8, "o shader do muro lê no máximo 8 texturas por pixel (%d)" % reads)
	check(not code.contains("for (") and not code.contains("discard") and not code.contains("ALPHA"), "sem laço nem buraco no muro")

	var mean := WallMaterial.MEAN
	check(mean.s < 0.05, "a cor do muro é cinza de concreto (saturação %.2f)" % mean.s)
	for phase in [1, 2]:
		var tint: Color = DayCycle.hour(phase)["wall_tint"]
		check(tint.b > tint.r, "de dia o muro compensa a luz quente (fase %d, %s)" % [phase, tint])

	var fx := Fx.new()
	root.add_child(fx)
	await create_timer(2.0).timeout # as partículas do aquecimento somem pelo relógio, não por quadros
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "stone")
	var emitters := fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D and (c as Node3D).visible)
	check(emitters.size() == 3, "os mesmos três emissores (%d)" % emitters.size())
	for p: CPUParticles3D in emitters:
		if p.mesh is QuadMesh: # a poeira
			var color: Color = (p.material_override as ShaderMaterial).get_shader_parameter("color")
			check(color.v > mean.v + 0.12, "a poeira é mais clara que o muro, senão some nele (%.2f, muro %.2f)" % [color.v, mean.v])
			check((p.mesh as QuadMesh).size.x >= 0.7 and p.amount >= 9 and p.lifetime >= 0.8, "nuvem grande o bastante e que dura")
		elif p.gravity.y < -10.0: # as lascas
			check(not p.mesh is BoxMesh and p.mesh.get_aabb().get_longest_axis_size() <= 0.1, "a lasca é um caco torto e pequeno, não um bloco (%s)" % p.mesh.get_aabb().size)
			check(p.get_instance_shader_parameter("shard") == 1.0, "cada lasca sai com um formato e um giro")
	fx.queue_free()
	await process_frame
	finish()
