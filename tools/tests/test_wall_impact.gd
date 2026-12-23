extends "res://tools/tests/test_base.gd"
## O tiro no muro solta grãos, lascas e poeira da cor do concreto (nada laranja), que recebem a luz da hora; o metal
## continua com a faísca laranja. Rodar com: --fixed-fps 60

var fx: Fx

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shown(type: String) -> Array:
	return fx.get_children().filter(func(c: Node) -> bool: return c.is_class(type) and (c as Node3D).visible)

func _colors(p: CPUParticles3D) -> Array:
	var base: Color = (p.material_override as ShaderMaterial).get_shader_parameter("color")
	var ramp := p.color_initial_ramp
	if ramp == null:
		return [base]
	return Array(ramp.colors).map(func(c: Color) -> Color: return c * base)

func _initialize() -> void:
	await process_frame
	fx = Fx.new()
	root.add_child(fx)
	# o aquecimento já prepara os três emissores da pedra, debaixo do chão
	var warm := _shown("CPUParticles3D")
	check(warm.size() == 3 and warm.all(func(p: Node3D) -> bool: return p.position.y < -1.0), "a batida na pedra é ensaiada debaixo do chão (%d emissores)" % warm.size())
	await _frames(90)
	var nodes := fx.find_children("*", "CPUParticles3D", true, false).size()

	# a cor média do muro é a da textura depois da exposure e da saturation do shader, e do desgaste
	var img := Image.load_from_file("res://assets/textures/wall/color.jpg")
	var sum := Vector3.ZERO
	var n := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var l := img.get_pixel(x, y).srgb_to_linear()
			var gray := l.r * 0.3 + l.g * 0.6 + l.b * 0.1
			sum += Vector3(gray, gray, gray).lerp(Vector3(l.r, l.g, l.b), 0.08) * 0.74 * WallMaterial.WEAR
			n += 1
	sum /= n
	var concrete := Color(sum.x, sum.y, sum.z).linear_to_srgb()
	var mean := WallMaterial.MEAN
	check(absf(mean.r - concrete.r) < 0.02 and absf(mean.g - concrete.g) < 0.02 and absf(mean.b - concrete.b) < 0.02, "WallMaterial.MEAN é a cor do muro (%s, muro %s)" % [mean, concrete])
	concrete = mean

	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "stone")
	var emitters := _shown("CPUParticles3D")
	check(emitters.size() == 3, "pedra: grãos, lascas e poeira (%d)" % emitters.size())
	check(fx.find_children("*", "CPUParticles3D", true, false).size() == nodes, "a primeira batida usa os emissores do ensaio")
	for p: CPUParticles3D in emitters:
		var code := (p.material_override as ShaderMaterial).shader.code
		check(not code.contains("unshaded"), "o que sai do muro recebe a luz (de noite não acende)")
		check(not code.contains("blend_add") and not code.contains("EMISSION"), "e não brilha")
		check(p.get_instance_shader_parameter("wall_normal") == Vector3(0, 0, 1), "a luz bate nele como na face do muro")
		for c: Color in _colors(p):
			check(c.s < 0.2 and c.r <= 1.0, "cor de concreto, sem laranja nem marrom (saturação %.2f)" % c.s)
			check(c.v - concrete.v > -0.25 and c.v - concrete.v < 0.3, "no tom do muro, o pó um pouco mais claro (%.2f, muro %.2f)" % [c.v, concrete.v])
	check(emitters.filter(func(p: CPUParticles3D) -> bool: return p.color_initial_ramp != null).size() >= 2, "lascas e grãos variam de tom")
	for flash: MeshInstance3D in _shown("MeshInstance3D"):
		var c := (flash.material_override as StandardMaterial3D).albedo_color
		check(c.b / c.r > 0.85 and (flash.mesh as QuadMesh).size.x <= 0.25, "ponto quente pequeno e quase branco")
	for l: OmniLight3D in _shown("OmniLight3D"):
		check(l.light_color.b > 0.8, "luz curta quase branca")

	# de noite o muro puxa para o azul: o que sai dele leva a mesma cor
	var wall := WallMaterial.build()
	WallMaterial.set_tint(wall, DayCycle.hour(4)["wall_tint"])
	await _frames(90)
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "stone")
	var night: Color = DayCycle.hour(4)["wall_tint"]
	for p: CPUParticles3D in _shown("CPUParticles3D"):
		var got: Color = (p.material_override as ShaderMaterial).get_shader_parameter("tint")
		check(got.is_equal_approx(night), "de noite sai na cor do muro da hora (%s, quer %s)" % [got, night])
	WallMaterial.set_tint(wall, Color.WHITE)

	await _frames(90)
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "metal")
	var metal := _shown("CPUParticles3D")
	check(metal.size() == 1, "metal: um emissor (%d)" % metal.size())
	var mm := (metal[0] as CPUParticles3D).material_override as StandardMaterial3D
	check(mm.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and mm.albedo_color.is_equal_approx(Fx.SPARK_COLOR), "metal continua com a faísca laranja")
	check((_shown("OmniLight3D")[0] as OmniLight3D).light_color.b < 0.5, "e a luz laranja")

	fx.queue_free()
	await process_frame
	finish()
