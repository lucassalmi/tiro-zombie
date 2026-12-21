class_name HighwayArena
extends Arena
## Cenário do ZIP. Os setores do GLB agrupam as peças por material e região.
## O mesmo relevo atende à colisão, à navegação e à câmera.

const START := Vector3(-5.7, 0.06, 111.0)
const MODEL := "res://assets/models/rodovia/highway.glb"
const NO_COLLISION := ["cross", "Background_Tree_Atlas", "Tree_Branches_01",
	"Tree_Branches_01.001", "Grass.003", "Grass_02.002", "GrassDead.002", "Plants_01.002", "Scattered.002"]
var _surface := StaticBody3D.new()

func build() -> void:
	var route := (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(route)
	_surface.name = "Pista"
	_surface.collision_layer = 1
	_surface.collision_mask = 0
	_surface.set_meta("surface", "stone")
	add_child(_surface)
	var faces := PackedVector3Array()
	for part in route.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		if material.resource_name in NO_COLLISION:
			continue
		faces.append_array(mesh.mesh.get_faces())
	var weather := HighwayWeather.new()
	add_child(weather)
	var asphalt := weather.build(route)
	var ends := HighwayEnds.new()
	add_child(ends)
	ends.build(faces, asphalt)
	var triangles := ConcavePolygonShape3D.new()
	triangles.backface_collision = true
	triangles.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = triangles
	_surface.add_child(shape)
	navigation = ArenaNavigation.new()
	add_child(navigation)
	_bake_route(faces)

func _bake_route(faces: PackedVector3Array) -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.75
	nm.agent_height = 2.25
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 37
	nm.region_min_size = 5
	nm.edge_max_length = 9.0
	var data := NavigationMeshSourceGeometryData3D.new()
	# O GLB contém faixas espelhadas. A navegação precisa da face para cima
	# nos dois sentidos da via, mesmo onde o material tem duas faces.
	var walkable := faces.duplicate()
	for i in range(0, walkable.size(), 3):
		var a := walkable[i]
		var b := walkable[i + 1]
		var c := walkable[i + 2]
		if (b - a).cross(c - a).y > 0.0:
			walkable[i + 1] = c
			walkable[i + 2] = b
	data.add_faces(walkable, Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(nm, data)
	_keep_connected(nm)
	navigation.navigation_mesh = nm

## Teto, interior fechado e topo da mureta central também parecem chão para o
## gerador de rotas. Conserva só os polígonos ligados ao início da partida.
static func _keep_connected(mesh: NavigationMesh) -> void:
	var vertices := mesh.vertices
	var neighbors := {}
	var first := 0
	for i in mesh.get_polygon_count():
		for v in mesh.get_polygon(i):
			if not neighbors.has(v):
				neighbors[v] = []
			neighbors[v].append(i)
			if vertices[v].distance_squared_to(START) < vertices[first].distance_squared_to(START):
				first = v
	var pending: Array = [first]
	var connected := {}
	while not pending.is_empty():
		var v: int = pending.pop_back()
		for i in neighbors[v]:
			if not connected.has(i):
				var polygon := mesh.get_polygon(i)
				connected[i] = polygon
				for vertex in polygon:
					pending.append(vertex)
	mesh.clear_polygons()
	for polygon in connected.values():
		mesh.add_polygon(polygon)

## Seleciona um trecho conectado à mesma pista em que o jogador está.
## Um ponto logo abaixo da ponte pode estar a centenas de metros a pé.
func nearby(player: Player, minimum: float, maximum: float, in_front := false) -> Vector3:
	var map := navigation.get_navigation_map()
	var origin := player.global_position
	var is_enemy := minimum > 5.0
	var best := Vector3.INF if is_enemy else origin
	if not navigation.is_ready():
		return best
	var score := -1.0
	var phase := player.shoulder.yaw + randf_range(-0.44, 0.44) if in_front else randf() * TAU
	for i in 16:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, phase + i * 2.4)
		var sample := origin + direction * randf_range(minimum, maximum)
		var point := NavigationServer3D.map_get_closest_point(map, sample)
		var hit := ground_below(self, point)
		if hit.is_empty() or hit.normal.y < 0.7:
			continue
		var pos: Vector3 = hit.position
		if not HighwayEnds.in_bounds(pos):
			continue
		var dist := pos.distance_to(origin)
		if dist < minimum * 0.8 or dist > maximum + 1.0:
			continue
		var path := NavigationServer3D.map_get_path(map, origin, pos, true)
		if path.is_empty() or path[-1].distance_to(point) > 1.0:
			continue
		var length := 0.0
		for j in range(1, path.size()):
			length += path[j].distance_to(path[j - 1])
		if length > maximum * 1.65:
			continue
		if not is_enemy:
			if clear_path(self, origin, pos):
				return pos
			continue
		var value := dist
		for enemy in get_tree().get_nodes_in_group("zombies"):
			if enemy.global_position.distance_to(pos) < 2.0:
				value *= 0.3
				break
		if value > score:
			best = pos
			score = value
		if score >= minimum:
			break
	return best

static func ground_below(node: Node3D, pos: Vector3, above := 0.35, below := 1.0) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * above, pos + Vector3.DOWN * below, 1)
	return node.get_world_3d().direct_space_state.intersect_ray(ray)

static func clear_path(node: Node3D, start: Vector3, end: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(start + Vector3.UP, end + Vector3.UP, 1)
	return node.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Segue a inclinação das vias e impede que o personagem passe pela borda aberta do modelo.
static func move_on_road(body: CharacterBody3D) -> void:
	var old := body.global_position
	var intended := body.velocity * body.get_physics_process_delta_time()
	intended.y = 0.0
	body.floor_snap_length = 0.45
	body.floor_constant_speed = true
	body.velocity.y = -0.65
	body.move_and_slide()
	if body.is_on_wall() and not intended.is_zero_approx() and HighwayEnds.in_bounds(old + intended):
		if _try_curb(body, old, intended):
			body.velocity = intended / body.get_physics_process_delta_time()
			return
	if not HighwayEnds.in_bounds(body.global_position):
		body.global_position = old
	elif not body.is_on_floor():
		var floor_hit := ground_below(body, body.global_position)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
			body.global_position = old
		else:
			body.global_position.y = floor_hit.position.y

## Movimento no ar (pulo): sem grudar no chão, mas sem sair da pista.
## Quem chama cuida da gravidade em `velocity.y` e de ver `is_on_floor()` depois.
static func move_in_air(body: CharacterBody3D) -> void:
	var old := body.global_position
	body.floor_snap_length = 0.0
	body.move_and_slide()
	if not HighwayEnds.in_bounds(body.global_position):
		body.global_position = old
		body.velocity.x = 0.0
		body.velocity.z = 0.0

## Confere o espaço acima, à frente e embaixo antes de subir uma guia baixa.
## Não exige pulo nem permite atravessar a mureta ou subir em outro personagem.
static func _try_curb(body: CharacterBody3D, old: Vector3, motion: Vector3) -> bool:
	var lift := Vector3.UP * 0.36
	var from := Transform3D(body.global_basis, old)
	if body.test_move(from, lift) or body.test_move(from.translated(lift), motion):
		return false
	var landing := KinematicCollision3D.new()
	if not body.test_move(from.translated(lift + motion), -lift, landing):
		return false
	if not landing.get_collider() is StaticBody3D or landing.get_normal().y < 0.1:
		return false
	var rise := lift.y + landing.get_travel().y
	if rise > 0.001:
		body.global_position = old + motion + Vector3.UP * rise
		return true
	return false
