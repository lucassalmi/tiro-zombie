extends "res://tools/tests/test_base.gd"
## Marcas de tiro: só no concreto e no metal, coladas no que se vê, somem em 5 s, número fixo de lugares, nada criado
## durante o tiro e limpas ao trocar de fase, morrer e recomeçar. Rodar com: --fixed-fps 60

const MAX_GAP := 0.02 # a marca fica no máximo isto longe do que se vê

var main: Node
var marks: BulletMarks
var _faces := PackedVector3Array() # tudo que se vê nos muros e obstáculos, para conferir por fora
var _boxes: Array[AABB] = [] # a caixa de cada triângulo, para a conta não demorar

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _gather(node: Node) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat != null and mat.resource_name == "Marca":
				continue
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			if idx == null or idx.is_empty():
				idx = range(v.size())
			for i: int in idx:
				_faces.append(mi.global_transform * v[i])
	while _boxes.size() * 3 < _faces.size():
		var i := _boxes.size() * 3
		_boxes.append(AABB(_faces[i], Vector3.ZERO).expand(_faces[i + 1]).expand(_faces[i + 2]).grow(MAX_GAP))

## Há algo à vista a no máximo MAX_GAP deste ponto, na direção da face?
func _backed(p: Vector3, n: Vector3) -> bool:
	for t in _boxes.size():
		if not _boxes[t].has_point(p):
			continue
		var i := t * 3
		if Geometry3D.segment_intersects_triangle(p + n * MAX_GAP, p - n * MAX_GAP, _faces[i], _faces[i + 1], _faces[i + 2]) != null:
			return true
	return false

## Um tiro que chega em `at` vindo na direção `dir`, na face `normal` da colisão.
func _hit(at: Vector3, normal: Vector3, surface := "metal") -> void:
	main.fx.impact_sparks(at, normal, surface, -normal)

## Atira numa fileira de pontos da face e confere o tipo e se cada marca está apoiada. Devolve quantas saíram.
func _row(label: String, type: String, center: Vector3, normal: Vector3, half: float, n: int, y := 1.35) -> int:
	marks.clear()
	var side := Vector3.UP.cross(normal)
	for i in n:
		var at := center + side * lerpf(-half, half, (i + 0.5) / n)
		at.y = y
		_hit(at, normal)
	var list := marks.marks()
	var loose := 0
	for m: Dictionary in list:
		check(m["type"] == type, "%s: marca de %s (saiu %s)" % [label, type, m["type"]])
		var t: Transform3D = m["transform"]
		var normal_seen := t.basis.z.normalized()
		for off: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
			loose += int(not _backed(t * Vector3(off.x, off.y, 0), normal_seen))
		check(t.basis.y.normalized().y > 0.8, "%s: a sombra fica em cima" % label)
	check(loose == 0, "%s: coladas no que se vê (%d pontos soltos em %d marcas)" % [label, loose, list.size()])
	print("  %s: %d marcas em %d tiros" % [label, list.size(), n])
	return list.size()

func _body_face(body: Node3D, local_normal: Vector3, half_extent: float) -> Array:
	var normal := body.global_basis * local_normal
	return [body.global_position + normal * half_extent, normal]

func _initialize() -> void:
	await process_frame
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	marks = main.fx.marks
	var arena: Arena = main.arena
	await _frames(60)
	check(marks.marks().is_empty() and not marks.node.visible and not marks.is_processing(), "sem marca, nada desenhado e custo zero")
	for body in arena.get_children():
		if body is StaticBody3D or body is TunnelMouth:
			_gather(body)

	# muro: concreto, inteiro abaixo do topo
	check(_row("muro norte", "concrete", Vector3(-10, 0, -28), Vector3.BACK, 4.0, 16) >= 14, "o muro fica marcado")
	for m: Dictionary in marks.marks():
		var t: Transform3D = m["transform"]
		check((t * Vector3(0, 0.3, 0)).y <= ArenaLayout.WALL_HEIGHT, "a marca não passa do topo do muro")
		check(absf(t.origin.z + 28.0) <= MAX_GAP, "rente à face do muro (%.3f)" % t.origin.z)
	check(_row("muro oeste", "concrete", Vector3(-28, 0, -12), Vector3.RIGHT, 4.0, 10) >= 8, "o muro oeste também")
	check(_row("painel do túnel", "concrete", Vector3(0, 0, -28 + ArenaLayout.TUNNEL_PANEL_DEPTH), Vector3.BACK, 1.45, 16) >= 3, "o painel do túnel é concreto")

	# container, pelos dois lados compridos e pelas pontas
	var container: Node3D = arena.get_node("container")
	for f in [[Vector3.BACK, 1.28, 2.6], [Vector3.FORWARD, 1.28, 2.6], [Vector3.RIGHT, 2.85, 1.1], [Vector3.LEFT, 2.85, 1.1]]:
		var face := _body_face(container, f[0], f[1])
		check(_row("container %s" % f[0], "metal", face[0], face[1], f[2], 16) >= 9, "o container fica marcado (%s)" % f[0])

	# caminhonete: a colisão é uma caixa que não acompanha o desenho
	var car: Node3D = arena.get_node("carro")
	var car_marks := 0
	for f in [[Vector3.BACK, 2.6, 1.0], [Vector3.FORWARD, 2.6, 1.0], [Vector3.RIGHT, 1.15, 2.4], [Vector3.LEFT, 1.15, 2.4]]:
		var face := _body_face(car, f[0], f[1])
		car_marks += _row("caminhonete %s" % f[0], "metal", face[0], face[1], f[2], 16)
	check(car_marks >= 24, "a caminhonete fica marcada (%d)" % car_marks)

	# barris (baixos: o tiro do soldado passa por cima, mas quem bater neles marca)
	var barrels: Node3D = arena.get_node("barris")
	var barrel_marks := 0
	for f in [[Vector3.BACK, 1.1], [Vector3.FORWARD, 1.1], [Vector3.RIGHT, 1.15], [Vector3.LEFT, 1.15]]:
		var face := _body_face(barrels, f[0], f[1])
		barrel_marks += _row("barris %s" % f[0], "metal", face[0], face[1], 1.0, 16, 0.9)
	check(barrel_marks >= 4, "os barris ficam marcados (%d)" % barrel_marks)

	# barreira: concreto, com poeira de concreto
	var barrier: Node3D = arena.get_node("barreira")
	check(barrier.get_meta("surface", "") == "stone", "a barreira solta poeira, não faísca")
	for f in [[Vector3.RIGHT, 0.25], [Vector3.LEFT, 0.25]]:
		var face := _body_face(barrier, f[0], f[1])
		check(_row("barreira %s" % f[0], "concrete", face[0], face[1], 2.2, 12) >= 8, "a barreira fica marcada")

	# onde não há marca
	marks.clear()
	_hit(Vector3(0, 0, 0), Vector3.UP, "stone")
	_hit(Vector3(-10, 0, -20), Vector3.UP, "stone")
	_hit(Vector3(3, 1.35, 3), Vector3.BACK) # no ar
	for id in ["sacos", "caixotes"]:
		var body: Node3D = arena.get_node(id)
		for f: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			for h in [0.6, 1.35]:
				var at := body.global_position + body.global_basis * f * (0.4 if id == "sacos" else 1.15)
				_hit(Vector3(at.x, h, at.z), body.global_basis * f)
	check(marks.marks().is_empty(), "nada no chão, no ar, nos sacos nem nos caixotes (%d)" % marks.marks().size())

	# o tiro de verdade: a marca chega junto com a faísca; o do infectado não marca
	main.player.global_position = Vector3(-10, 0, -20)
	main.auto_aim = Vector3(-10, 1.35, -30)
	await _frames(90)
	marks.clear()
	main.player.ammo[main.player.weapon] = 30
	main.player._shoot()
	await _frames(20)
	check(marks.marks().size() >= 1 and marks.marks()[0]["type"] == "concrete", "o tiro do soldado no muro deixa marca (%d)" % marks.marks().size())
	marks.clear()
	var z: Zombie = main.spawn_extra(Vector3(-10, 0, -24))
	await _frames(100)
	z.global_position = Vector3(-10, 0, -24)
	main.player.ammo[main.player.weapon] = 30
	main.player._shoot()
	await _frames(3)
	check(marks.marks().is_empty(), "tiro no infectado não deixa marca")
	z.queue_free()
	await _frames(2)

	# o tempo: inteira 3 s, sumindo, e aos 5 s não existe mais
	marks.clear()
	_hit(Vector3(-10, 1.35, -28), Vector3.BACK)
	check(marks.marks().size() == 1, "um tiro, uma marca")
	check(BulletMarks.alpha_at(0.0) == 1.0 and BulletMarks.alpha_at(BulletMarks.HOLD_TIME) == 1.0, "inteira por %.0f s" % BulletMarks.HOLD_TIME)
	check(BulletMarks.alpha_at(4.0) > 0.0 and BulletMarks.alpha_at(4.0) < 1.0 and BulletMarks.alpha_at(BulletMarks.LIFE_TIME) == 0.0, "some aos poucos")
	check(BulletMarks.HOLD_TIME == 3.0 and BulletMarks.LIFE_TIME == 5.0, "3 s e 5 s")
	await _frames(int(4.8 * 60))
	check(marks.marks().size() == 1 and marks.node.visible, "aos 4,8 s ainda está lá")
	await _frames(20)
	check(marks.marks().is_empty() and not marks.node.visible and not marks.is_processing(), "aos 5 s não existe mais")

	# pausa: o tempo da marca espera
	_hit(Vector3(-10, 1.35, -28), Vector3.BACK)
	paused = true
	await _frames(360)
	check(marks.marks().size() == 1, "com o jogo parado a marca não some")
	paused = false

	# rajada: número fixo de lugares, nenhum nó novo
	var nodes: int = main.fx.find_children("*", "", true, false).size()
	var under := marks.get_child_count()
	for i in 300:
		_hit(Vector3(-20.0 + i * 0.05, 1.35, -28), Vector3.BACK)
	check(marks.marks().size() == BulletMarks.SLOTS and BulletMarks.SLOTS == 64, "nunca passa de %d (%d)" % [BulletMarks.SLOTS, marks.marks().size()])
	check(marks.get_child_count() == under and under == 1, "uma peça só, uma chamada de desenho")
	check(marks.node.multimesh.instance_count == BulletMarks.SLOTS, "lugares fixos")
	check(marks.node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra")
	var code := (marks.node.material_override as ShaderMaterial).shader.code
	for banned in ["alpha_to_coverage", "screen_texture", "depth_texture", "hint_screen", "hint_depth", "EMISSION", "unshaded"]:
		check(not code.contains(banned), "o shader não usa %s" % banned)
	await _frames(400)
	check(main.fx.find_children("*", "", true, false).size() <= nodes + 8, "as marcas não criam nós (%d, antes %d)" % [main.fx.find_children("*", "", true, false).size(), nodes])

	# limpa ao trocar de fase, ao morrer e ao recomeçar
	_hit(Vector3(-10, 1.35, -28), Vector3.BACK)
	main.start_phase(2)
	main.pending = 0
	check(marks.marks().is_empty() and not marks.node.visible, "trocar de fase limpa")
	_hit(Vector3(-10, 1.35, -28), Vector3.BACK)
	main.player.take_damage(10000.0)
	check(marks.marks().is_empty(), "morrer limpa")
	_hit(Vector3(-10, 1.35, -28), Vector3.BACK)
	reload_current_scene()
	await _frames(5)
	check((current_scene.fx.marks as BulletMarks).marks().is_empty(), "recomeçar começa sem marca")
	finish()
