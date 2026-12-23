extends "res://tools/tests/test_base.gd"
## Sangue líquido: gotas que voam esticadas, manchas que se espalham e secam, poça na morte, fios no muro. A chuva
## não muda nada disso.
## Rodar com: --fixed-fps 60

var fx: Fx

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	await process_frame
	seed(11)
	fx = Fx.new()
	root.add_child(fx)
	await _frames(2)
	await _test_drops()
	await _test_stains()
	_test_edges()
	fx.queue_free()
	await process_frame
	_test_wall()
	_test_no_rain_code()
	await _test_game()
	finish()

# ---------------- gotas ----------------

func _emitters(amount: int) -> Array:
	return fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D and c.visible and c.amount == amount and c.material_override == fx._blood_mat)

func _test_drops() -> void:
	for amount: int in [8, 10, 14, 16, 20]:
		fx.blood_hit(Vector3(0, 1, 0), Vector3(1, 0, 0), amount)
		var found := _emitters(amount)
		check(found.size() >= 1, "há um emissor de %d gotas" % amount)
		if found.is_empty():
			continue
		var p: CPUParticles3D = found[0]
		check(not p.mesh is BoxMesh, "a gota não é um cubo")
		check(p.particle_flag_align_y, "a gota se alinha com o voo")
		var box := p.mesh.get_aabb().size
		check(box.y > box.x * 2.0 and box.y < 0.2, "gota comprida e pequena (%s)" % str(box))
		var arrays := (p.mesh as ArrayMesh).surface_get_arrays(0)
		var inward := 0
		var outward := 0
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var from_axis: Vector3 = arrays[Mesh.ARRAY_VERTEX][i] * Vector3(1, 0, 1)
			if from_axis.length() < 0.003:
				continue # as pontas, em cima do eixo
			var dot: float = from_axis.dot(arrays[Mesh.ARRAY_NORMAL][i])
			outward += int(dot > 0.0)
			inward += int(dot <= 0.0)
		check(outward > 0 and inward == 0, "a gota não está do avesso (%d normais para fora, %d para dentro)" % [outward, inward])
		var id := p.get_instance_id()
		for i in 20:
			fx.blood_hit(Vector3(0, 1, 0), Vector3(1, 0, 0), amount)
		check((instance_from_id(id) as CPUParticles3D).amount == amount, "a quantidade do emissor não muda (%d)" % amount)
	await _frames(90)
	check(fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D and c.visible).is_empty(), "gota parada fica escondida")

# ---------------- manchas ----------------

func _test_stains() -> void:
	var pools: BloodPools = fx.pools
	check(pools != null and pools.get_parent() == fx, "as manchas são um filho do Fx")
	pools.clear()
	check(not pools.visible, "sem mancha, escondido")
	fx.blood_pool(Vector3(2, 0, 2), 2.0, 3.5)
	check(pools.count() == 1 and pools.visible, "uma poça")
	check(pools.multimesh.instance_count == Fx.MAX_DECALS, "um MultiMesh só, com lugares fixos")
	check(fx.get_children().filter(func(c: Node) -> bool: return c is Decal).is_empty(), "sangue não é mais Decal")
	var areas: Array[float] = []
	var clock := 0.0
	for at: float in [0.1, 1.0, 4.0]:
		await _frames(roundi((at - clock) * 60.0))
		clock = at
		areas.append(pools.area(0))
	check(areas[0] > 0.0 and areas[1] > areas[0] * 1.5 and areas[2] > areas[1], "a poça cresce com o tempo (%s)" % str(areas))
	check(areas[1] - areas[0] > areas[2] - areas[1], "depressa no começo, devagar no fim (%s)" % str(areas))
	check(pools.stain(0)["dry"] == 0.0, "aos 4 s ainda molhada")
	await _frames(roundi(7.0 * 60.0))
	check(pools.stain(0)["dry"] == 0.0, "aos 11 s ainda molhada")
	await _frames(roundi(7.0 * 60.0))
	var mid: float = pools.stain(0)["dry"]
	check(mid > 0.1 and mid < 0.9, "aos 18 s secando (%.2f)" % mid)
	await _frames(roundi(8.0 * 60.0))
	check(pools.stain(0)["dry"] == 1.0, "aos 26 s seca")
	check(pools.area(0) >= areas[2], "seca do mesmo tamanho")
	var m := pools.material_override as ShaderMaterial
	check(float(m.get_shader_parameter("wet_rough")) <= 0.3 and float(m.get_shader_parameter("dry_rough")) >= 0.85, "molhada lisa, seca fosca")
	var code := m.shader.code
	check(not code.contains("EMISSION") and not code.contains("unshaded"), "não acende sozinho: só brilha com luz")
	check(code.contains("depth_draw_never"), "não briga com o chão")
	var atlas := m.get_shader_parameter("atlas") as Texture2D
	check(atlas.get_image().has_mipmaps(), "atlas com mipmaps")
	# guardado em imagem, como as marcas de tiro: montar na abertura custava mais de um segundo
	check(atlas.resource_path == "res://assets/textures/fx/manchas_de_sangue.png", "o atlas vem da imagem guardada (%s)" % atlas.resource_path)
	var builder: GDScript = load("res://tools/build_blood_atlas.gd") if ResourceLoader.exists("res://tools/build_blood_atlas.gd") else null
	check(builder != null, "e há o script que a gera")
	if builder != null:
		var saved := atlas.get_image()
		saved.clear_mipmaps()
		saved.convert(Image.FORMAT_RGB8)
		check(saved.get_data() == (builder.build() as Image).get_data(), "a imagem guardada é a que o script gera hoje")

	# o respingo espalha em 0,35 s
	pools.clear()
	fx.blood_decal(Vector3.ZERO, 1.0)
	await _frames(3)
	var early := pools.area(0)
	await _frames(20)
	var full := pools.area(0)
	await _frames(60)
	check(early < full and is_equal_approx(full, pools.area(0)), "respingo para de crescer depois de 0,35 s (%.3f, %.3f, %.3f)" % [early, full, pools.area(0)])

	# pausa congela
	pools.clear()
	fx.blood_pool(Vector3.ZERO, 2.0, 3.5)
	await _frames(30)
	var before := pools.data()
	paused = true
	await _frames(120)
	check(pools.data() == before, "com o jogo parado a mancha não anda")
	paused = false
	await _frames(10)
	check(pools.data() != before, "e volta a andar")

	# limite
	pools.clear()
	for i in Fx.MAX_DECALS + 10:
		fx.blood_decal(Vector3(-20.0 + (i % 17) * 0.1, 0, -20.0 + i * 0.1), 1.0)
	await _frames(2)
	check(pools.count() == Fx.MAX_DECALS and pools.multimesh.visible_instance_count == Fx.MAX_DECALS, "no máximo %d manchas (%d)" % [Fx.MAX_DECALS, pools.count()])
	check(is_equal_approx(pools.stain(0)["pos"].z, -19.0), "a mais velha saiu (a primeira agora é a 11ª: %s)" % str(pools.stain(0)["pos"]))
	pools.clear()

# ---------------- beiradas: túnel, muro, obstáculo ----------------

## Os pontos do chão onde o quadrado da mancha i ainda desenha.
func _shown(i: int) -> Array[Vector3]:
	var s: Dictionary = fx.pools.stain(i)
	var out: Array[Vector3] = []
	for y in 41:
		for x in 41:
			var p: Vector3 = s["pos"] + Basis(Vector3.UP, s["yaw"]) * (Vector3(x / 40.0 - 0.5, 0, y / 40.0 - 0.5) * float(s["size"]))
			if fx.pools.shows_at(i, p):
				out.append(p)
	return out

func _test_edges() -> void:
	var half := ArenaLayout.HALF_SIZE
	for t: Dictionary in ArenaLayout.TUNNELS:
		var dir := ArenaLayout.tunnel_dir(t)
		var side := Vector3.UP.cross(dir)
		for at: Vector3 in [ArenaLayout.tunnel_mouth(t) + dir * 0.4, ArenaLayout.tunnel_mouth(t) - dir * 0.3,
				(t["pos"] as Vector3) + dir * 1.5 + side * 2.0]:
			fx.pools.clear()
			fx.blood_pool(at, 3.0, 3.5)
			var shown := _shown(0)
			var bad := shown.filter(func(p: Vector3) -> bool: return ArenaLayout.in_any_tunnel(p, -0.02)).size()
			check(bad == 0 and shown.size() > 200, "poça junto de %s: nada em cima da boca (%d de %d)" % [str(at), bad, shown.size()])
	fx.pools.clear()
	fx.blood_pool(Vector3(half - 0.3, 0, -half + 0.3), 3.0, 3.5) # no canto
	var out := _shown(0).filter(func(p: Vector3) -> bool: return maxf(absf(p.x), absf(p.z)) > half + 0.02).size()
	check(out == 0, "não atravessa o muro (%d pontos fora)" % out)
	for o: Dictionary in ArenaLayout.OBSTACLES:
		for b: Dictionary in ArenaLayout.boxes(o):
			var turn := Basis(Vector3.UP, deg_to_rad(b["rot_y"]))
			var s: Vector3 = b["size"]
			var across := turn * (Vector3.RIGHT if s.x < s.z else Vector3.BACK) # o lado fino
			var along := Vector3.UP.cross(across)
			var thin := minf(s.x, s.z) / 2.0
			var half_long := maxf(s.x, s.z) / 2.0
			var c: Vector3 = b["pos"]
			fx.pools.clear()
			fx.blood_pool(c + across * (thin + 0.2), 2.2, 3.5)
			var through := _shown(0).filter(func(p: Vector3) -> bool: return (p - c).dot(across) < thin - 0.02 and absf((p - c).dot(along)) < half_long - 0.02).size()
			check(through == 0, "%s: a poça não passa para dentro nem para o outro lado (%d)" % [o["id"], through])
	fx.pools.clear()
	fx.blood_pool(Vector3.ZERO, 2.0, 3.5)
	check(_shown(0).size() == 41 * 41, "no chão livre o quadrado fica inteiro")
	fx.pools.clear()

# ---------------- muro ----------------

func _test_wall() -> void:
	var drips := WallBlood.build_drips()
	check(drips.mesh.get_surface_count() == 1 and drips.material_override != null, "fios: uma chamada de desenho a mais")
	check(drips.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "fios sem sombra")
	var half := ArenaLayout.HALF_SIZE
	var low := 9.0
	var off := 0
	for v: Vector3 in drips.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var face := half - maxf(absf(v.x), absf(v.z)) # quanto está para dentro da face
		off += int(face <= 0.0 or face > 0.01 or v.y > ArenaLayout.WALL_HEIGHT or v.y < 0.1)
		low = minf(low, v.y)
	check(off == 0, "fios só na face de dentro, acima de 0,1 m (%d pontos fora)" % off)
	check(low < 0.4, "alguns bem compridos (o mais baixo a %.2f m)" % low)
	var m := drips.material_override as ShaderMaterial
	check(not m.shader.code.contains("unshaded") and not m.shader.code.contains("EMISSION") and not m.shader.code.contains("TIME"), "molhados pela luz, sem acender e sem se mexer")
	check((m.get_shader_parameter("atlas") as ImageTexture).get_image().has_mipmaps(), "fios com mipmaps")
	drips.free()

# ---------------- chuva ----------------

func _test_no_rain_code() -> void:
	for path in ["res://scripts/fx/blood_pools.gd", "res://scripts/fx/blood_pools.gdshader", "res://scripts/fx/blood_light.gdshaderinc",
			"res://scripts/arena/wall_drips.gdshader"]:
		var text := FileAccess.get_file_as_string(path)
		var reads := RegEx.create_from_string("Rain|rain|\\.wet\\b|wetness").search(text)
		check(text != "" and reads == null, "%s não lê a chuva" % path)

# ---------------- no jogo ----------------

func _blood_run(main: Node) -> Array:
	main.fx.pools.clear()
	seed(5)
	for i in 6:
		main.fx.blood_hit(Vector3(i - 3, 1, 2), Vector3(0, 0, 1), 10)
		main.fx.blood_decal(Vector3(i - 3, 0, 4), 1.0)
	main.fx.blood_pool(Vector3(0, 0, -3), 2.0, 3.5)
	await _frames(300)
	var params := []
	var m := main.fx.pools.material_override as ShaderMaterial
	for u: Dictionary in m.shader.get_shader_uniform_list():
		params.append([u["name"], m.get_shader_parameter(u["name"])])
	return [main.fx.pools.data(), params]

func _test_game() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_sangue.txt" # nunca o recorde de verdade
	root.add_child(main)
	await _frames(3)
	main.pending = 0
	main.player.set_physics_process(false)

	main.arena.lighting.rain.set_strength(0.0)
	main.arena.lighting.ground.set_rain(0.0)
	await _blood_run(main) # esquenta: um emissor novo gasta um sorteio, o reusado não
	var dry := await _blood_run(main)
	main.arena.lighting.rain.set_strength(1.0)
	main.arena.lighting.ground.set_rain(1.0)
	var rainy := await _blood_run(main)
	check(dry[0] == rainy[0], "com chuva os dados do sangue são os mesmos")
	check(dry[1] == rainy[1], "e os parâmetros também")

	# morte do zumbi: poça debaixo do tronco, que cai para trás
	var z: Zombie = main.spawn_extra(Vector3(6, 0, -3))
	z.set_physics_process(false)
	z.rotation.y = 1.0
	main.fx.pools.clear()
	z.die_whole(Vector3(1, 0, 0))
	var pool := _slow_pool(main.fx.pools)
	check(not pool.is_empty(), "a morte do zumbi cria uma poça")
	if not pool.is_empty():
		check(pool["size"] >= 1.4 and pool["size"] <= 2.2, "do tamanho de hoje (%.2f)" % pool["size"])
		var torso: Vector3 = z.global_transform * ZombieLook.TORSO
		check(Vector2(pool["pos"].x - torso.x, pool["pos"].z - torso.z).length() < 0.05, "no lugar do tronco deitado")
	for id: String in ["rei_dos_esporos", "abominacao"]:
		var spec: BossSpec = BossFight.spec_of(id)
		check(spec.lie_at.length() > 1.0, "%s: o cartão diz onde o tronco deita" % id)
		var boss: Boss = BossFight.BOSSES[id].new()
		boss.setup(main, main.player)
		boss.position = Vector3(-6, 0, 3)
		main.world.add_child(boss)
		boss.set_physics_process(false)
		main.fx.pools.clear()
		boss.state = "walk"
		boss.take_damage(1.0e9, Vector3(1, 0, 0), boss.global_position)
		pool = _slow_pool(main.fx.pools)
		check(not pool.is_empty() and pool["size"] == 3.0, "%s: a morte cria a poça maior, de 3 m" % id)
		boss.queue_free()
		await _frames(2)
	await _test_ground_break(main)
	main.queue_free()
	await process_frame

## A terra que estoura onde o chefe nasce leva junto as manchas que estavam ali: senão ficavam boiando no buraco.
func _test_ground_break(main: Node) -> void:
	var pools: BloodPools = main.fx.pools
	pools.clear()
	var at := Vector3(0, 0, -1)
	main.fx.blood_pool(Vector3(-9, 0, 6), 2.0, 3.5) # longe: a mais velha
	main.fx.blood_pool(at, 2.0, 3.5)
	main.fx.blood_decal(at + Vector3(1.5, 0, 0), 1.0)
	main.fx.blood_decal(Vector3(9, 0, 6), 1.0) # longe
	await _frames(10)
	var ground := GroundBreak.new()
	main.world.add_child(ground)
	ground.start(main, at, 2.7, 7)
	await _frames(20)
	check(pools.count() == 4, "enquanto só racha, as manchas ficam (%d)" % pools.count())
	await _frames(50)
	check(pools.count() == 2 and pools.multimesh.visible_instance_count == 2, "no estouro somem as de cima do buraco (%d)" % pools.count())
	if pools.count() == 2:
		var buffer := pools.data()
		for i in 2:
			var pos: Vector3 = pools.stain(i)["pos"]
			check(absf(pos.x) > 8.0, "ficam as de longe (%s)" % str(pos))
			check(is_equal_approx(buffer[i * BloodPools.STRIDE + 3], pos.x) and is_equal_approx(buffer[i * BloodPools.STRIDE + 11], pos.z), "e o que vai para a placa acompanha")
	ground.queue_free()
	await _frames(2)

## A poça da morte: a única que se espalha devagar.
func _slow_pool(pools: BloodPools) -> Dictionary:
	for i in pools.count():
		if pools.stain(i)["seconds"] > 1.0:
			return pools.stain(i)
	return {}
