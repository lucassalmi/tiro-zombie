extends "res://tools/tests/test_base.gd"
## O chão molhado como aparece na tela (o test_rain.gd só vê o número em "wet"): seco, a conta de luz própria do
## chão é igual à do motor; molhado, escurece, ganha manchinhas de até 0,4 m (nada de poça) e a lanterna não perde
## força nele.
## Rodar COM JANELA (sem --headless: sem janela nada é desenhado e o teste é pulado), com --fixed-fps 60

const PIXELS := 512
const SIDE := 8.0 # lado do pedaço de chão fotografado (m)
const MAX_SPOT := 0.4 # m
const CHANGED := 0.09 # quanto um pixel tem de fugir do resto para contar como mancha
const NEAR_LAMP := 96.0 # px (1,5 m): onde o reflexo do poste chega à câmera

var view: SubViewport
var cam: Camera3D
var plane: MeshInstance3D
var env: Environment
var spot: SpotLight3D
var mat: ShaderMaterial

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("PULADO: test_rain_ground.gd precisa de janela (rode sem --headless)")
		quit(0)
		return
	await process_frame
	var ground := ArenaGround.new()
	root.add_child(ground)
	ground.build()
	mat = ground.material.duplicate()
	ground.queue_free()
	mat.set_shader_parameter("patch_count", 0) # tudo concreto, sem manchas de grama nem buracos
	mat.set_shader_parameter("hole_count", 0)
	_stage()
	var places: Array[Vector2] = [Vector2(-12, -8), Vector2(0, 8), Vector2(16, -16)]
	await _test_dry(places[0])
	await _test_wet(places)
	await _test_flashlight(places[0])
	await _test_lamp(places)
	finish()

func _stage() -> void:
	view = SubViewport.new()
	view.size = Vector2i(PIXELS, PIXELS)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	plane = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(SIDE, SIDE) * 2.0
	plane.mesh = pm
	plane.material_override = mat
	view.add_child(plane)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SIDE
	cam.rotation_degrees = Vector3(-90, 0, 0)
	view.add_child(cam)
	spot = SpotLight3D.new() # como a lanterna: à altura do ombro, apontada para a frente e um pouco para baixo
	spot.spot_range = 20.0
	spot.spot_angle = 30.0
	spot.light_energy = 6.0
	spot.visible = false
	view.add_child(spot)

func _shot(at: Vector2, wet: float) -> Image:
	mat.set_shader_parameter("wet", wet)
	plane.position = Vector3(at.x, 0, at.y)
	cam.position = Vector3(at.x, 10, at.y)
	spot.position = Vector3(at.x, 1.4, at.y + 4.5)
	spot.rotation_degrees = Vector3(-14, 0, 0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

## A luz de cada pixel, linear.
func _light(img: Image) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for y in img.get_height():
		for x in img.get_width():
			out.append(img.get_pixel(x, y).srgb_to_linear().get_luminance())
	return out

func _mean(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in x:
		sum += v
	return sum / x.size()

## Seco, o chão com a conta de luz própria é o mesmo que com a do motor.
func _test_dry(at: Vector2) -> void:
	env.ambient_light_energy = 1.0
	spot.visible = true
	var mine := await _shot(at, 0.0)
	var code := mat.shader.code
	var engine := Shader.new()
	engine.code = code.substr(0, code.find("void light()")) if code.contains("void light()") else code
	var own := mat.shader
	mat.shader = engine
	var theirs := await _shot(at, 0.0)
	mat.shader = own
	spot.visible = false
	var worst := 0.0
	var sum := 0.0
	for y in PIXELS:
		for x in PIXELS:
			var d := absf(mine.get_pixel(x, y).get_luminance() - theirs.get_pixel(x, y).get_luminance())
			worst = maxf(worst, d)
			sum += d
	print("seco, luz própria contra a do motor: diferença média %.5f, máxima %.4f" % [sum / (PIXELS * PIXELS), worst])
	check(sum / (PIXELS * PIXELS) < 0.003 and worst < 0.03, "seco, o chão é igual ao de antes da chuva")

## Molhado escurece; o que foge do escurecimento geral é mancha, e nenhuma passa de MAX_SPOT.
func _test_wet(places: Array[Vector2]) -> void:
	env.ambient_light_energy = 4.0
	var widest := 0.0
	var spots := 0
	var covered := 0.0
	for at in places:
		var dry := _light(await _shot(at, 0.0))
		var wet := _light(await _shot(at, 1.0))
		var drop := _mean(wet) / _mean(dry)
		check(drop < 0.85 and drop > 0.6, "%s: molhado o chão escurece, sem apagar (%.2f do seco)" % [at, drop])
		var ratio := PackedFloat32Array()
		for i in dry.size():
			ratio.append(wet[i] / maxf(dry[i], 0.001))
		var sorted := ratio.duplicate()
		sorted.sort()
		var usual: float = sorted[sorted.size() / 2]
		var mask := PackedByteArray()
		mask.resize(ratio.size())
		for i in ratio.size():
			# as rachaduras (quase pretas) ficam de fora: nelas a razão é só arredondamento
			mask[i] = 1 if dry[i] > 0.06 and absf(ratio[i] / usual - 1.0) > CHANGED else 0
		for blob in _blobs(mask):
			widest = maxf(widest, blob.x)
			spots += 1
			covered += blob.y
	var total := places.size() * PIXELS * PIXELS
	print("manchas: %d, a maior com %.2f m, %.1f%% do chão" % [spots, widest, covered * 100.0 / total])
	check(widest <= MAX_SPOT + SIDE / PIXELS, "nenhuma mancha passa de %.1f m (%.2f)" % [MAX_SPOT, widest])
	check(spots >= 30 and covered / total > 0.01 and covered / total < 0.12,
			"há manchinhas úmidas, discretas (%d, %.1f%%)" % [spots, covered * 100.0 / total])

## Grupos de pixels marcados e vizinhos: (maior largura em metros, quantos pixels). Ignora migalhas.
func _blobs(mask: PackedByteArray) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for start in mask.size():
		if mask[start] == 0:
			continue
		mask[start] = 0
		var todo: Array[int] = [start]
		var low := Vector2i(PIXELS, PIXELS)
		var high := Vector2i.ZERO
		var count := 0
		while not todo.is_empty():
			var i: int = todo.pop_back()
			var at := Vector2i(i % PIXELS, i / PIXELS)
			low = low.min(at)
			high = high.max(at)
			count += 1
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := at + step
				if n.x >= 0 and n.y >= 0 and n.x < PIXELS and n.y < PIXELS and mask[n.y * PIXELS + n.x] == 1:
					mask[n.y * PIXELS + n.x] = 0
					todo.append(n.y * PIXELS + n.x)
		if count >= 20:
			var size := high - low + Vector2i.ONE
			out.append(Vector2(maxi(size.x, size.y) * SIDE / PIXELS, count))
	return out

## Debaixo de um poste, a manchinha não acende: os mesmos pixels nunca ficam mais claros do que sem mancha nenhuma.
func _test_lamp(places: Array[Vector2]) -> void:
	var lamp := OmniLight3D.new() # bem em cima, onde o reflexo volta direto para a câmera: o pior caso
	lamp.omni_range = 20.0
	lamp.light_energy = 4.0
	view.add_child(lamp)
	var spotted := mat.shader
	var plain := Shader.new() # o mesmo chão sem as manchinhas
	plain.code = spotted.code.replace("const float SPOT_CHANCE = 0.5;", "const float SPOT_CHANCE = -1.0;")
	check(plain.code != spotted.code, "o teste conseguiu tirar as manchinhas")
	for wet in [ArenaGround.wetness(0.5), ArenaGround.wetness(1.0)]:
		var with_spots := 0.0
		var without := 0.0
		for at in places:
			lamp.position = Vector3(at.x, 3, at.y)
			var shots: Array[PackedFloat32Array] = []
			for lit: bool in [false, true]: # primeiro na luz por igual (para achar as manchas), depois no poste
				lamp.visible = lit
				env.ambient_light_energy = 0.4 if lit else 4.0
				for sh: Shader in [spotted, plain]:
					mat.shader = sh
					shots.append(_light(await _shot(at, wet)))
			for i in shots[0].size():
				var away := Vector2(i % PIXELS, i / PIXELS).distance_to(Vector2(PIXELS, PIXELS) / 2.0)
				if away <= NEAR_LAMP and shots[1][i] > 0.03 and shots[0][i] < shots[1][i] * (1.0 - CHANGED):
					with_spots += shots[2][i]
					without += shots[3][i]
		var ratio := with_spots / maxf(without, 0.001)
		print("manchinha debaixo do poste, molhado %.2f: %.2f do chão sem ela" % [wet, ratio])
		check(without > 0.0 and ratio < 1.0, "molhado %.2f: a manchinha não acende debaixo do poste (%.2f)" % [wet, ratio])
	mat.shader = spotted
	lamp.queue_free()

## No escuro, o cone da lanterna no chão molhado é pelo menos tão claro quanto no seco.
func _test_flashlight(at: Vector2) -> void:
	env.ambient_light_energy = 0.4
	spot.visible = true
	for wet in [ArenaGround.wetness(0.5), ArenaGround.wetness(0.8)]:
		var dry := _light(await _shot(at, 0.0))
		var damp := _light(await _shot(at, wet))
		var a := 0.0
		var b := 0.0
		var sorted := dry.duplicate()
		sorted.sort()
		var lit: float = sorted[sorted.size() - 1]
		for i in dry.size():
			if dry[i] > lit * 0.3: # dentro do cone
				a += dry[i]
				b += damp[i]
		print("cone da lanterna, molhado %.2f: %.2f do seco" % [wet, b / a])
		check(b > a * 1.03 and b < a * 1.6, "molhado %.2f: a lanterna brilha no chão (%.2f do seco)" % [wet, b / a])
	spot.visible = false
