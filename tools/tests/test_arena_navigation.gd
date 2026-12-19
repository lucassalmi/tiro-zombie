extends "res://tools/tests/test_base.gd"
## Testa o mapa de navegação e os zumbis contornando obstáculos.
## Rodar com: --fixed-fps 60  (para o tempo andar rápido).

var main: Node

func _make_zombie(pos: Vector3, speed := 1.5) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.speed = speed
	z.runner = false
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _keep_alive() -> void:
	main.player.health = main.player.max_health

## Solta 30 zumbis perto de spawn_center, com o soldado em soldier_pos, e conta quantos chegam a 3 m em 15 s.
func _run_crowd(soldier_pos: Vector3, spawn_center: Vector3) -> int:
	main.player.global_position = soldier_pos
	var crowd: Array[Zombie] = []
	for i in 30:
		crowd.append(_make_zombie(spawn_center + Vector3(randf_range(-2.0, 2.0), 0, -randf_range(0.0, 4.0)), randf_range(1.5, 2.2)))
	for i in 900:
		_keep_alive()
		await physics_frame
	var near := 0
	for z in crowd:
		if is_instance_valid(z) and z.global_position.distance_to(main.player.global_position) <= 3.0:
			near += 1
		if is_instance_valid(z):
			z.queue_free()
	await physics_frame
	return near

func _horizontal(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized()

const MAX_DETOUR := 1.6 # o caminho não passa de 1,6 vez a linha reta
const MOUTH_SPAWN_GAP := 1.5 # o ponto de nascimento do meio dos muros fica tanto na frente da boca do túnel
const AROUND_MAX := 15.0 # contornando a boca, o caminho não passa disto
const PATH_STEP := 0.25 # de quanto em quanto se olha o caminho
const CROWD_SEED := 1 # a mesma horda a cada rodada, para o resultado não mudar de um dia para outro
const MIN_PAST_RATIO := 0.3 # dos que passariam em campo aberto, quantos têm de passar contornando uma peça
const MAX_STUCK := 1 # infectados parados encostados na peça
const MIN_OPEN_PAST := 20 # em campo aberto quase todos passam; menos que isto, a régua está errada

## De 8 pontos de nascimento (cantos e meio de cada lado) até o centro: o caminho existe,
## não passa por dentro de obstáculo e não dá volta grande.
## O meio dos muros de cima e de baixo tem uma boca de túnel: o ponto sai de dentro dela, 1,5 m na frente da boca.
func _check_paths_from_spawns(map: RID) -> void:
	var r := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	var before_mouth := ArenaLayout.HALF_SIZE - ArenaLayout.TUNNEL_DEPTH - MOUTH_SPAWN_GAP
	for x in [-r, 0.0, r]:
		for z in [-r, 0.0, r]:
			if x == 0.0 and z == 0.0:
				continue
			var from := Vector3(x, 0, signf(z) * before_mouth if x == 0.0 else z)
			var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, Vector3.ZERO, true)
			var length := 0.0
			var blocked := 0
			for i in range(1, path.size()):
				var seg := path[i - 1].distance_to(path[i])
				length += seg
				for k in int(seg / PATH_STEP) + 1:
					if ArenaLayout.is_blocked(path[i - 1].lerp(path[i], k * PATH_STEP / maxf(seg, PATH_STEP)), 0.0):
						blocked += 1
			var arrives := path.size() >= 2 and Vector2(path[-1].x, path[-1].z).length() < 1.0
			check(arrives, "do nascimento %s há caminho até o centro" % str(from))
			check(blocked == 0, "do nascimento %s: caminho por fora dos obstáculos (%d pontos dentro)" % [str(from), blocked])
			check(length < from.length() * MAX_DETOUR, "do nascimento %s: %.1f m de caminho contra %.1f m em reta" % [str(from), length, from.length()])

## Das 4 bocas: o caminho da frente da boca até o centro existe e não dá volta grande, e de um lado da boca ao outro
## ele contorna a boca sem passar por cima dela.
func _check_tunnel_paths(map: RID) -> void:
	for t in ArenaLayout.TUNNELS:
		var d := ArenaLayout.tunnel_dir(t)
		var side := Vector3(d.z, 0, -d.x)
		var start := ArenaLayout.tunnel_mouth(t) + d * 3.0
		var to_center := NavigationServer3D.map_get_path(map, start, Vector3.ZERO, true)
		var straight := Vector2(start.x, start.z).length()
		var length := _path_length(to_center)
		check(to_center.size() >= 2 and Vector2(to_center[-1].x, to_center[-1].z).length() < 1.0, "%s: da frente da boca há caminho até o centro" % t["id"])
		check(length < straight * MAX_DETOUR, "%s: %.1f m de caminho contra %.1f m em reta" % [t["id"], length, straight])
		var a: Vector3 = (t["pos"] as Vector3) + d * 2.0 - side * 4.0
		var b: Vector3 = (t["pos"] as Vector3) + d * 2.0 + side * 4.0
		var around := NavigationServer3D.map_get_path(map, a, b, true)
		var over := 0
		for i in range(1, around.size()):
			var seg := around[i - 1].distance_to(around[i])
			for k in int(seg / PATH_STEP) + 1:
				if ArenaLayout.in_any_tunnel(around[i - 1].lerp(around[i], k * PATH_STEP / maxf(seg, PATH_STEP)), 0.0):
					over += 1
		check(around.size() >= 2, "%s: há caminho de um lado da boca ao outro" % t["id"])
		check(over == 0, "%s: o caminho contorna a boca (%d pontos em cima dela)" % [t["id"], over])
		check(_path_length(around) < AROUND_MAX, "%s: contornar a boca dá %.1f m (máximo %.0f)" % [t["id"], _path_length(around), AROUND_MAX])

func _path_length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total

## 30 infectados andando no rumo "across", com o soldado 7 m depois de "center" (uma peça ou o campo aberto).
## Devolve quantos passam de "center" ("past") e quantos ficam parados encostados em algo fixo ("stuck"),
## mesmo que também encostem uns nos outros.
func _run_around(center: Vector3, across: Vector3) -> Dictionary:
	seed(CROWD_SEED)
	main.player.global_position = center + across * 7.0
	var side := across.cross(Vector3.UP)
	var crowd: Array[Zombie] = []
	for i in 30:
		crowd.append(_make_zombie(center - across * randf_range(4.5, 8.5) + side * randf_range(-2.0, 2.0), randf_range(1.5, 2.2)))
	var before := {}
	for f in 900:
		_keep_alive()
		await physics_frame
		if f == 600:
			for z in crowd:
				before[z] = z.global_position
	var past := 0
	var stuck := 0
	for z in crowd:
		if (z.global_position - center).dot(across) > 1.0:
			past += 1
		var far: bool = z.global_position.distance_to(main.player.global_position) > 3.0
		var still: bool = z.global_position.distance_to(before[z]) < 0.3
		var on_piece := false
		for k in z.get_slide_collision_count():
			var hit := z.get_slide_collision(k)
			if not hit.get_collider() is Zombie and hit.get_normal().y < 0.7: # o chão não conta
				on_piece = true
		if far and still and on_piece:
			stuck += 1
		z.queue_free()
	await physics_frame
	return {"past": past, "stuck": stuck}

## Contornando uma peça pelo lado fino, a horda passa para o lado do soldado e não fica parada nela.
## (Com o caminho desligado, ninguém passa pela barreira e de 2 a 6 ficam parados em cada peça.)
func _check_not_stuck(id: String, open_past: int) -> void:
	var o: Dictionary = ArenaLayout.OBSTACLES.filter(func(row: Dictionary) -> bool: return row["id"] == id)[0]
	var thin := Vector3.RIGHT if o["size"].x <= o["size"].z else Vector3.BACK
	var run := await _run_around(o["pos"], thin.rotated(Vector3.UP, deg_to_rad(o["rot_y"])))
	var need := int(MIN_PAST_RATIO * open_past)
	check(run["past"] >= need, "%s: %d passam para o lado do soldado (campo aberto: %d; mínimo %d)" % [id, run["past"], open_past, need])
	check(run["stuck"] <= MAX_STUCK, "%s: parados encostados na peça: %d (máximo %d)" % [id, run["stuck"], MAX_STUCK])

const HELI_SIDE := 4.5 # de que lado do helicóptero saem os pontos de prova (a pegada tem 2,24 m para cada lado)
const HELI_CLEAR := 0.5 # o caminho fica pelo menos tanto fora da pegada
const HELI_HEIGHT := 2.4
const BAKE_WAIT_MAX := 600 # quadros esperando o caminho refeito

func _heli_across(xf: Transform3D) -> PackedVector3Array:
	var map: RID = main.arena.navigation.get_navigation_map()
	return NavigationServer3D.map_get_path(map, xf * Vector3(-HELI_SIDE, 0, 2.0), xf * Vector3(HELI_SIDE, 0, 2.0), true)

func _inside_footprint(path: PackedVector3Array, xf: Transform3D, grow: float) -> int:
	var rect := ArenaLayout.HELI_FOOTPRINT.grow(grow)
	var n := 0
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		for k in int(seg / PATH_STEP) + 1:
			var local: Vector3 = xf.affine_inverse() * path[i - 1].lerp(path[i], k * PATH_STEP / maxf(seg, PATH_STEP))
			if rect.has_point(Vector2(local.x, local.z)):
				n += 1
	return n

## Espera o resultado de um refazer (o caminho muda de forma quando ele chega).
func _wait_path(xf: Transform3D, want_around: bool) -> PackedVector3Array:
	var path := _heli_across(xf)
	for i in BAKE_WAIT_MAX:
		var around: bool = _path_length(path) > HELI_SIDE * 2.0 + 2.0
		if around == want_around and not path.is_empty():
			break
		await physics_frame
		path = _heli_across(xf)
	return path

## O casco, o caminho velho: o refazer sem travar contorna a pegada, e o resultado velho nunca cobre o novo.
func _check_heli_paths(nav: ArenaNavigation) -> void:
	var xf := ArenaLayout.heli_rest(0)
	var open := _path_length(_heli_across(xf))
	check(open < HELI_SIDE * 2.0 + 1.0, "sem o helicóptero o caminho passa reto (%.1f m)" % open)
	nav.bake_async(ArenaLayout.heli_outline(xf), HELI_HEIGHT)
	var path := await _wait_path(xf, true)
	check(_path_length(path) > HELI_SIDE * 2.0 + 2.0, "com o casco o caminho contorna (%.1f m)" % _path_length(path))
	check(_inside_footprint(path, xf, HELI_CLEAR) == 0, "nenhum ponto do caminho a menos de 0,5 m da pegada")
	nav.bake_now()
	path = await _wait_path(xf, false)
	check(_path_length(path) < HELI_SIDE * 2.0 + 1.0, "sem o obstáculo, refazendo, o caminho passa reto de novo (%.1f m)" % _path_length(path))
	# caminho velho: o refazer sem travar com a pegada, e logo o bake_now sem ela
	nav.bake_async(ArenaLayout.heli_outline(xf), HELI_HEIGHT)
	nav.bake_now()
	for i in 90:
		await physics_frame
	check(_path_length(_heli_across(xf)) < HELI_SIDE * 2.0 + 1.0, "o caminho velho não cobre o novo: a reta pela pegada antiga existe")

## Recarregar a cena com o bloqueio ligado: nenhum bloqueio sobra e o mato nasce de novo em cima da pegada antiga.
func _check_heli_reload() -> void:
	var xf := ArenaLayout.heli_rest(0)
	var rect := ArenaLayout.HELI_FOOTPRINT
	ArenaLayout.add_temp_block(xf, rect)
	var under := 0
	for g in ArenaVegetation.grass_positions():
		var local: Vector3 = xf.affine_inverse() * g
		if rect.has_point(Vector2(local.x, local.z)):
			under += 1
	check(under == 0, "com o helicóptero pousado nenhum mato nasce na pegada (%d)" % under)
	var fresh := Arena.new()
	get_root().add_child(fresh)
	fresh.build()
	check(not ArenaLayout.is_blocked(ArenaLayout.HELI_CORNERS[0]["mast"], 0.0), "o Arena.build() novo zera os bloqueios temporários")
	for g in ArenaVegetation.grass_positions():
		var local: Vector3 = xf.affine_inverse() * g
		if rect.has_point(Vector2(local.x, local.z)):
			under += 1
	check(under > 0, "e o mato nasce também em cima da pegada antiga (%d)" % under)
	fresh.queue_free()
	await process_frame
	await _check_arena_toggles()

## Postes, folhas e enfeites que o helicóptero pousado esconde (a cena final e o resgate).
func _check_arena_toggles() -> void:
	var arena: Arena = main.arena
	arena.set_posts_visible(false)
	var decor_posts := arena._posts
	check(decor_posts.size() == ArenaLayout.POSTS.size() and decor_posts.all(func(n: Node3D) -> bool: return not n.visible), "os 6 postes somem")
	arena.set_posts_visible(true)
	check(decor_posts.all(func(n: Node3D) -> bool: return n.visible), "e voltam")
	arena.lighting.set_leaves(false)
	var leaves := arena.lighting.get_node("Leaves") as MultiMeshInstance3D
	check(leaves != null and leaves.multimesh.instance_count >= 14 and leaves.multimesh.instance_count <= 20, "as folhas são um desenho só, de 14 a 20")
	if leaves != null:
		var code := ((leaves.multimesh.mesh as PrimitiveMesh).material as ShaderMaterial).shader.code
		check(code.contains("cull_disabled") and not code.contains("unshaded"), "folha com as duas faces e iluminada pela cena")
		check(code.contains("VERTEX * ends"), "a folha encolhe nas pontas do caminho, sem sumir de repente")
		check(code.contains("whole_turns("), "a hora do desenho volta a zero de hora em hora sem as folhas pularem")
		check(not code.contains("TIME *"), "o voo anda pelo relógio das folhas, não pelo TIME (que corre na pausa)")
		var mat := (leaves.multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
		var clock := func() -> float: return float(mat.get_shader_parameter("u_time")) if mat.get_shader_parameter("u_time") != null else 0.0
		var t0: float = clock.call()
		for i in 30:
			await process_frame
		var running: float = clock.call()
		check(running > t0, "em jogo as folhas andam")
		paused = true
		for i in 30:
			await process_frame
		check(is_equal_approx(clock.call(), running), "na pausa as folhas param")
		paused = false
	check(not (arena.lighting.get_node("Leaves") as Node3D).visible, "as folhas somem")
	arena.lighting.set_leaves(true)
	check((arena.lighting.get_node("Leaves") as Node3D).visible, "e voltam")
	var bag: Dictionary = arena._inside_decor.filter(func(d: Dictionary) -> bool: return (d["pos"] as Vector3).is_equal_approx(Vector3(18.3, 0, 21)))[0]
	arena.hide_decor_under(ArenaLayout.heli_rest(0), ArenaLayout.HELI_FOOTPRINT)
	check(not (bag["node"] as Node3D).visible, "o saco de lixo embaixo do helicóptero some")
	arena.restore_decor()
	check((bag["node"] as Node3D).visible, "e volta")

func _initialize() -> void:
	await process_frame
	for v: float in [ArenaNavigation.AGENT_RADIUS, ArenaNavigation.AGENT_HEIGHT]:
		var cells := v / ArenaNavigation.CELL_SIZE
		check(is_equal_approx(cells, roundf(cells)), "medida do mapa de caminhos em casas inteiras, sem aviso do motor (%.2f m)" % v)
	current_scene = null
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	current_scene = main
	main.pending = 0
	var car: Dictionary = ArenaLayout.OBSTACLES[0]
	var car_pos: Vector3 = car["pos"]

	# Foco 2 (antes): servidor de navegação ainda não sincronizou -> reta, sem erro
	main.player.global_position = Vector3(car_pos.x, 0, car_pos.z + 8)
	var early := _make_zombie(Vector3(car_pos.x, 0, car_pos.z - 6))
	var straight := _horizontal(main.player.global_position - early.global_position)
	var d0: Vector3 = early.chase_direction(main.player.global_position)
	check(d0.angle_to(straight) < deg_to_rad(2.0), "antes do mapa ficar pronto: anda reto (%.1f°)" % rad_to_deg(d0.angle_to(straight)))
	check(not main.arena.navigation.is_ready(), "mapa ainda não pronto antes do primeiro frame de física")

	var nav: ArenaNavigation = main.arena.navigation
	var waited := 0
	while not nav.is_ready() and waited < 60:
		await physics_frame
		waited += 1
	check(waited < 60, "o mapa fica pronto em poucos frames (%d)" % waited)
	check(nav.is_ready(), "mapa pronto depois de alguns frames")
	check(nav.navigation_mesh.get_polygon_count() > 0, "o mapa tem polígonos (%d)" % nav.navigation_mesh.get_polygon_count())

	# caminho de um lado do carro ao outro contorna
	var map: RID = nav.get_navigation_map()
	var a := Vector3(car_pos.x, 0, car_pos.z - 6)
	var b := Vector3(car_pos.x, 0, car_pos.z + 6)
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, a, b, true)
	var plen := 0.0
	for i in range(1, path.size()):
		plen += path[i - 1].distance_to(path[i])
	check(plen > a.distance_to(b) + 0.5, "caminho contorna o carro (%.1f m contra %.1f m reto)" % [plen, a.distance_to(b)])
	var inside := 0
	for pt in path:
		if ArenaLayout.is_blocked(pt, 0.0):
			inside += 1
	check(inside == 0, "nenhum ponto do caminho dentro do carro")

	# Foco 2 (depois): agora contorna
	var d1: Vector3 = Vector3.ZERO
	for i in 25:
		await physics_frame
		d1 = early.chase_direction(main.player.global_position)
	var straight1 := _horizontal(main.player.global_position - early.global_position)
	check(d1.angle_to(straight1) > deg_to_rad(5.0), "com o mapa pronto, o zumbi atrás do carro desvia (%.1f°)" % rad_to_deg(d1.angle_to(straight1)))
	early.queue_free()

	# horda como hoje: campo aberto = reta
	main.player.global_position = Vector3(-12, 0, 12)
	var open := _make_zombie(Vector3(-20, 0, 20))
	await physics_frame
	await physics_frame
	var d2: Vector3 = open.chase_direction(main.player.global_position)
	var straight2 := _horizontal(main.player.global_position - open.global_position)
	check(d2.angle_to(straight2) < deg_to_rad(2.0), "campo aberto: direção igual à reta (%.1f°)" % rad_to_deg(d2.angle_to(straight2)))
	open.queue_free()

	# Foco 1: soldado colado na lateral do carro, zumbi do outro lado
	var theta: float = car["rot_y"]
	var side := Vector2(0, 1.0 + 0.4).rotated(-deg_to_rad(theta))
	var far := Vector2(0, -(1.0 + 4.0)).rotated(-deg_to_rad(theta))
	main.player.global_position = Vector3(car_pos.x + side.x, 0, car_pos.z + side.y)
	var z1 := _make_zombie(Vector3(car_pos.x + far.x, 0, car_pos.z + far.y))
	var arrived := false
	for i in 600:
		_keep_alive()
		await physics_frame
		if z1.state != "rise" and z1.global_position.distance_to(main.player.global_position) <= Zombie.ATTACK_RANGE:
			arrived = true
			break
	check(arrived, "soldado colado no carro: o zumbi do outro lado chega e ataca")
	z1.queue_free()

	# amontoamento: 30 zumbis atrás do carro, comparado com a mesma horda em campo aberto.
	# (Em campo aberto nem todos cabem no círculo de 3 m em volta do soldado, então o controle é a régua.)
	var open_near := await _run_crowd(Vector3(-12, 0, 19), Vector3(-12, 0, 5))
	var car_near := await _run_crowd(Vector3(car_pos.x, 0, car_pos.z + 7), Vector3(car_pos.x, 0, car_pos.z - 5.5))
	var need := maxi(4, int(0.4 * open_near))
	check(car_near >= need, "horda atrás do carro: %d chegam a 3 m do soldado em 15 s (campo aberto: %d; mínimo %d)" % [car_near, open_near, need])

	_check_paths_from_spawns(map)
	_check_tunnel_paths(map)
	var free_run := await _run_around(Vector3.ZERO, Vector3.BACK)
	check(free_run["past"] >= MIN_OPEN_PAST, "campo aberto: %d passam (a régua das peças)" % free_run["past"])
	for id in ["barreira", "caixotes", "sacos", "barris"]: # as peças do posto
		await _check_not_stuck(id, free_run["past"])

	await _check_heli_paths(nav)
	await _check_heli_reload()

	# Foco 4: reiniciar a cena duas vezes
	var record_before := FileAccess.get_file_as_string("user://recorde_fase.txt")
	# a cena reiniciada grava recorde como no jogo: aponta para um arquivo de teste antes do _ready
	var redirect := func(node: Node) -> void:
		if node.get("best_path") != null:
			node.best_path = "user://recorde_teste.txt"
	node_added.connect(redirect)
	for n in 2:
		get_root().get_tree().reload_current_scene()
		for i in 6:
			await physics_frame
		var m2 := current_scene
		check(m2 != null and m2.get("arena") != null, "reinício %d: cena nova com arena" % (n + 1))
		if m2 != null and m2.get("arena") != null:
			var nv: ArenaNavigation = m2.arena.navigation
			check(nv.is_ready() and nv.navigation_mesh.get_polygon_count() > 0, "reinício %d: mapa de navegação pronto com polígonos" % (n + 1))

	node_added.disconnect(redirect)
	if FileAccess.file_exists("user://recorde_teste.txt"):
		DirAccess.remove_absolute("user://recorde_teste.txt")
	check(FileAccess.get_file_as_string("user://recorde_fase.txt") == record_before, "reiniciar no teste não grava o recorde de verdade")

	if current_scene:
		current_scene.queue_free()
	await process_frame
	finish()
