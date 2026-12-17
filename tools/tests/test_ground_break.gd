extends "res://tools/tests/test_base.gd"
## A terra se abrindo: o formato das placas e das rachaduras, e a sequência no jogo (racha, estoura, vira
## cratera, some), sem colisão e devolvendo o mato.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const NODE := "res://scripts/fx/ground_break.gd"
const SHAPES := "res://scripts/fx/ground_break_shapes.gd"
const AT := Vector3(6, 0, 6)
const HEIGHT := 2.7
const HOLE := 1.14 # raio do buraco

var main: Node
var shapes: GDScript
var node_script: GDScript

func _initialize() -> void:
	await process_frame
	if not ResourceLoader.exists(NODE) or not ResourceLoader.exists(SHAPES):
		check(false, "existem o ground_break.gd e o ground_break_shapes.gd")
		finish()
		return
	shapes = load(SHAPES)
	node_script = load(NODE)
	_test_slabs()
	_test_slab_mesh()
	_test_cracks()
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_terra.txt"
	root.add_child(main)
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(20)
	await _test_in_game()
	await _test_proportional()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(sum) / 2.0

## As placas são o anel quebrado em volta do buraco: nenhuma tampa o meio.
func _test_slabs() -> void:
	var ring := PI * (1.75 * 1.75 - HOLE * HOLE)
	var bad_count := 0
	var tiny := 0
	var out := 0
	var cover := 0
	var least := 1e9
	var most := 0.0
	for s in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var n := 7 + s % 3
		var slabs: Array = shapes.slab_polygons(1.75, n, rng, HOLE)
		bad_count += int(slabs.size() != n)
		var total := 0.0
		for poly in slabs:
			tiny += int(_area(poly) < 0.05)
			tiny += int(Geometry2D.triangulate_polygon(poly).is_empty())
			total += _area(poly)
			for p in poly:
				out += int(p.length() > 1.76)
				cover += int(p.length() < HOLE * 0.8)
		least = minf(least, total / ring)
		most = maxf(most, total / ring)
	check(bad_count == 0, "o número de placas pedido sempre sai (%d erros)" % bad_count)
	check(tiny == 0, "nenhuma placa minúscula nem embolada (%d)" % tiny)
	check(out == 0, "nenhuma placa passa do raio (%d pontos)" % out)
	check(cover == 0, "nenhuma placa tampa o buraco (%d pontos no meio)" % cover)
	check(least > 0.7 and most < 1.2, "as placas enchem o anel (a borda é quebrada de propósito) (%.2f a %.2f)" % [least, most])

func _test_slab_mesh() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var poly: PackedVector2Array = shapes.slab_polygons(1.75, 8, rng, HOLE)[2]
	var mesh: ArrayMesh = shapes.slab_mesh(poly, AT, 0.12)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var origin := Vector2.INF
	var wrong := 0
	var tops := 0
	for i in verts.size():
		if normals[i].y < 0.9:
			continue
		tops += 1
		var at := uv2[i] - Vector2(verts[i].x, verts[i].z) # onde fica o meio da placa no mundo
		if origin == Vector2.INF:
			origin = at
		wrong += int(at.distance_to(origin) > 0.001)
	check(tops >= 3 and wrong == 0, "o desenho do chão vai junto com a placa (%d vértices, %d errados)" % [tops, wrong])
	var missing := 0
	for p in poly:
		var found := false
		for i in verts.size():
			found = found or (normals[i].y > 0.9 and uv2[i].distance_to(Vector2(AT.x, AT.z) + p) < 0.001)
		missing += int(not found)
	check(missing == 0, "a tampa usa a posição de onde a placa saiu (%d cantos sem)" % missing)
	var facing := 0 # triângulos virados para dentro sumiriam na tela
	for i in range(0, verts.size(), 3):
		var geo := (verts[i + 1] - verts[i]).cross(verts[i + 2] - verts[i])
		facing += int(geo.dot(normals[i]) > 0.0)
	check(facing == 0, "todas as faces viradas para fora (%d viradas para dentro)" % facing)

func _test_cracks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var paths: Array = shapes.crack_paths(3.5, 1.2, 10, rng)
	check(paths.size() > 10, "10 rachaduras principais e galhos (%d linhas)" % paths.size())
	var out := 0
	var far_start := 0
	for i in paths.size():
		for p in paths[i]:
			out += int(p.length() > 3.55)
		if i < 10:
			far_start += int(paths[i][0].length() >= 1.2)
	check(out == 0, "nenhuma passa do alcance")
	check(far_start == 0, "as principais começam perto do centro")
	var started := Time.get_ticks_msec()
	var textures: Array = shapes.crack_textures(paths, 3.5, 512)
	var cost := Time.get_ticks_msec() - started
	check(cost < 400, "gerar a textura não trava o jogo (%d ms)" % cost)
	check(textures.size() == 2, "máscara e relevo")
	var mask: Image = textures[0].get_image()
	check(mask.get_width() == 512 and mask.get_height() == 512, "512 × 512")
	check(textures[1].get_image().get_width() == 512, "o relevo do mesmo tamanho")
	var edge := Vector2i(-1, -1)
	var cracked := 0
	for y in range(0, 512, 4):
		for x in range(0, 512, 4):
			var c := mask.get_pixel(x, y)
			if c.r > 0.5:
				cracked += 1
				if Vector2(x - 256, y - 256).length() > 150:
					edge = Vector2i(x, y)
	check(cracked > 50 and cracked < 16384 / 4, "há rachadura, sem tomar o chão todo (%d)" % cracked)
	check(edge.x >= 0 and mask.get_pixel(256, 256).g < mask.get_pixel(edge.x, edge.y).g, "o verde cresce do centro para fora")

func _ground_tufts_near(center: Vector3, radius: float) -> int:
	var all: Array[Vector3] = []
	all.append_array(ArenaVegetation.grass_positions())
	for o in ArenaLayout.OBSTACLES:
		all.append_array(ArenaVegetation.ring_positions(o))
	all.append_array(ArenaVegetation.wall_positions())
	var n := 0
	for p in all:
		n += int(Vector2(p.x - center.x, p.z - center.z).length() < radius)
	return n

func _highest(slab: MeshInstance3D) -> float:
	var verts: PackedVector3Array = (slab.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := -1e9
	for v in verts:
		top = maxf(top, (slab.global_transform * v).y)
	return top

func _test_in_game() -> void:
	var radius: float = node_script.SLAB_RADIUS_PER_HEIGHT * HEIGHT
	var near := _ground_tufts_near(AT, radius + 0.2)
	var ground: Node3D = node_script.new()
	var bursts := [0]
	ground.burst.connect(func() -> void: bursts[0] += 1)
	main.world.add_child(ground)
	ground.start(main, AT, HEIGHT, 7)
	check(ground.stage == "crack", "começa rachando")
	check(main.arena.vegetation.hidden_grass() == near and near > 0, "o mato do buraco some (%d de %d)" % [main.arena.vegetation.hidden_grass(), near])
	var n := 0
	while bursts[0] == 0 and n < 120:
		await process_frame
		n += 1
	check(absf(n * DT - 0.8) <= 2.0 * DT, "o chão estoura 0,8 s depois (%.2f)" % (n * DT))
	check(ground.stage == "open" and is_equal_approx(ground.pit_depth(), 3.0), "buraco fundo, por onde ele sai")
	var slabs: Array = ground.slab_nodes()
	check(slabs.size() >= 7 and slabs.size() <= 9, "de 7 a 9 placas (%d)" % slabs.size())
	var wrong := 0
	for s in slabs:
		wrong += int(s.material_override != main.arena.ground.material or s.get_instance_shader_parameter("rest_xz") != true)
	check(wrong == 0, "as placas usam o mesmo desenho do chão, preso à posição de origem (%d erradas)" % wrong)
	check(ground.find_children("*", "CollisionObject3D", true, false).is_empty(), "nada de colisão: ninguém enrosca na terra")
	await _frames(30)
	var tallest := 0.0
	for s in slabs:
		tallest = maxf(tallest, _highest(s))
	check(tallest > 0.3, "as placas levantam e tombam (%.2f m)" % tallest)
	await _frames(int((node_script.CRATER_DELAY + node_script.CRATER_TIME) / DT) - 28)
	check(ground.stage == "crater" and is_equal_approx(ground.pit_depth(), 0.3), "vira cratera rasa (%s, %.2f)" % [ground.stage, ground.pit_depth()])
	var high := 0.0
	var low := 1e9
	for s in slabs:
		high = maxf(high, _highest(s))
		low = minf(low, _highest(s))
	check(high < 0.3, "na cratera nenhuma placa passa de 30 cm (%.2f)" % high)
	check(low > 0.0, "e todas continuam à vista (%.3f)" % low)
	var hole: float = node_script.PIT_RADIUS_PER_SLAB * radius
	var closest := 1e9
	for s in slabs:
		for v in (s.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var w: Vector3 = s.global_transform * v
			closest = minf(closest, Vector2(w.x - AT.x, w.z - AT.z).length())
	check(closest > hole * 0.7, "o buraco fica aberto, à vista (placa mais perto do meio: %.2f de %.2f)" % [closest, hole])
	ground.clear()
	check(ground.stage == "fading", "ao fechar a fase, começa a sumir")
	await _frames(int(node_script.FADE_TIME / DT) + 2)
	check(not is_instance_valid(ground), "some da cena")
	check(main.arena.vegetation.hidden_grass() == 0, "e o mato volta")

## Os tamanhos saem da altura do boss (o Rei dos Esporos vai reaproveitar).
func _test_proportional() -> void:
	var reach: Array[float] = []
	var radius: Array[float] = []
	for h in [HEIGHT, HEIGHT * 2.0]:
		var ground: Node3D = node_script.new()
		main.world.add_child(ground)
		ground.start(main, AT, h, 9)
		var far := 0.0
		for s in ground.slab_nodes():
			var uv2: PackedVector2Array = (s.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			for u in uv2:
				far = maxf(far, u.distance_to(Vector2(AT.x, AT.z)))
		radius.append(far)
		reach.append(((ground.get_node("Cracks") as MeshInstance3D).mesh as PlaneMesh).size.x / 2.0)
		ground.free()
		main.arena.vegetation.restore_grass()
	check(absf(radius[0] - 0.65 * HEIGHT) < 0.02 and absf(radius[1] - 2.0 * radius[0]) < 0.04, "placas proporcionais (%s)" % str(radius))
	check(is_equal_approx(reach[0], 1.3 * HEIGHT) and is_equal_approx(reach[1], 2.0 * reach[0]), "rachaduras proporcionais (%s)" % str(reach))
