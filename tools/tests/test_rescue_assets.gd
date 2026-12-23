extends "res://tools/tests/test_base.gd"
## Testa as peças prontas do resgate: modelos, animações, sons, a bomba e o estilo "cine" do tracer.

const DIR := "res://assets/resgate/"

func _length_z(root: Node) -> float:
	var box := _merge(root)
	return box.size.z

func _merge(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var local: Transform3D = (n as Node3D).global_transform.affine_inverse() * mi.global_transform
		var b: AABB = local * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

func _initialize() -> void:
	_test_models()
	_test_animations()
	_test_sounds()
	_test_bomb()
	_test_tracer()
	finish()

func _test_models() -> void:
	var heli := load(DIR + "uh1y_camo_selva.glb") as PackedScene
	check(heli != null, "o helicóptero carrega")
	if heli != null:
		var h := heli.instantiate() as Node3D
		get_root().add_child(h)
		for n in ["Corpo", "HeliceGrande", "HelicePequena"]:
			check(h.find_child(n, true, false) != null, "helicóptero tem o nó " + n)
		var corpo := h.find_child("Corpo", true, false)
		if corpo != null:
			var z := _length_z(corpo)
			check(z > 14.0 and z < 16.0, "o corpo tem 14 a 16 m de nariz a cauda (%.2f)" % z)
		var paint := material_named(h, "Tex_0018_1_dds")
		check_jungle_camo(paint.albedo_texture if paint != null else null, "helicóptero")
		# as letras e plaquinhas do pacote continuam, mas sem retângulo quase branco saltando do camuflado
		var decals := material_named(h, "Material__3")
		check(decals != null, "o helicóptero tem as letras")
		if decals != null:
			var img := decals.albedo_texture.get_image()
			if img.is_compressed():
				img.decompress()
			var bright := 0.0
			var drawn := 0
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.5:
						drawn += 1
						bright = maxf(bright, c.get_luminance())
			check(drawn > 1000 and bright <= 0.29, "letras e plaquinhas discretas (%d pontos, o mais claro %.2f)" % [drawn, bright])
		h.queue_free()
	var jet := load(DIR + "f35_camo_selva.glb") as PackedScene
	check(jet != null, "o caça carrega")
	if jet != null:
		var j := jet.instantiate() as Node3D
		get_root().add_child(j)
		var box := _merge(j)
		var longest := maxf(box.size.z, box.size.x)
		check(longest > 15.0 and longest < 16.5, "o caça tem 15 a 16,5 m (%.2f)" % longest)
		var skin := material_named(j, "mat_4")
		check_jungle_camo(skin.albedo_texture if skin != null else null, "caça")
		j.queue_free()

func _test_animations() -> void:
	var expected := {"subida_soldado": 5.4, "subida_atirador": 12.6, "descida_atirador": 2.6, "volta_atirador": 2.6}
	for n in expected:
		var a := load(DIR + n + ".res") as Animation
		check(a != null, n + " carrega como Animação")
		if a == null:
			continue
		check(absf(a.length - float(expected[n])) <= 0.05, "%s dura %.1f s (%.2f)" % [n, expected[n], a.length])
		check(a.find_track(NodePath("Skeleton3D:mixamorig_Hips"), Animation.TYPE_POSITION_3D) >= 0 \
			or a.find_track(NodePath("Skeleton3D:mixamorig_Hips"), Animation.TYPE_ROTATION_3D) >= 0, n + " tem faixa do quadril")
	check(load(DIR + "piloto.res") is Animation, "a pose do piloto carrega")

func _test_sounds() -> void:
	for n in ["helicoptero_loop", "jato_1", "jato_2", "bomba_1", "bomba_2", "bomba_final"]:
		check(load(DIR + "sons/" + n + ".ogg") is AudioStream, n + " carrega como som")
	var loop := load(DIR + "sons/helicoptero_loop.ogg") as AudioStream
	if loop != null:
		check(absf(loop.get_length() - 12.0) <= 0.5, "o loop da hélice tem uns 12 s (%.2f)" % loop.get_length())

func _test_bomb() -> void:
	BombFx.prepare()
	BombFx.prepare()
	check(load(BombFx.SHEET_PATH) is Texture2D, "a folha da bola de fogo carrega do caminho novo")
	check(BombFx.SHEET_PATH == "res://assets/textures/fx/bomba_explosao_8x8.png", "caminho da folha")

func _test_tracer() -> void:
	check(Tracer.STYLES.has("cine"), "o tracer tem o estilo cine")
	if Tracer.STYLES.has("cine"):
		var s: Dictionary = Tracer.STYLES["cine"]
		check(is_equal_approx(s["speed"], 170.0) and is_equal_approx(s["bolt_len"], 6.4) \
			and is_equal_approx(s["bolt_width"], 0.10) and is_equal_approx(s["trail_width"], 0.029) \
			and is_equal_approx(s["glow"], 1.0), "os números do estilo cine")
