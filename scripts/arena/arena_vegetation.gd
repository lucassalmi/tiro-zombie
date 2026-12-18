class_name ArenaVegetation
extends Node3D
## Mato dentro da arena (MultiMesh, sem colisão, baixo). Fora do muro é escuridão: não entra nada.
## Tudo sorteado com semente fixa: a arena é sempre igual.

const GRASS_SEED := 20261215
const CENTER_CLEARANCE := 2.0 # nada de mato colado no soldado ao nascer
const OBSTACLE_MARGIN := 0.3
# como o mato se espalha: uma parte solta pelo chão, uma parte em manchas e uma parte junto dos muros
const SHARE_PATCHES := 0.70 # a maior parte do mato fica dentro das manchas de grama do chão (ArenaLayout.grass_patches())
const SHARE_WALLS := 0.10
const PATCH_COUNT := 160
const PATCH_SPREAD := 1.5 # espalhamento de cada mancha, em metros
const WALL_BAND := 4.0 # largura da faixa junto dos muros onde o mato é mais denso
const GRASS_SCALE_MIN := 0.18 # o modelo mais alto (cerca de 1,3 m) vezes o máximo abaixo fica abaixo de GRASS_MAX_HEIGHT
const GRASS_SCALE_MAX := 0.30
const OVERGROWTH_SEED := 20261217
const RING_NEAR := 0.1 # plantas em volta da base: de 0,1 a 0,6 m da pegada do obstáculo
const RING_FAR := 0.6
const RING_PER_M := 0.7 # plantas por metro de volta da pegada da peça
const RING_MIN := 4
const RING_MAX := 40
const WALL_PLANT_NEAR := 0.1 # plantas da barricada: de 0,1 a 0,9 m do muro, por dentro
const WALL_PLANT_FAR := 0.9
const WALL_SCALE_MIN := 0.30 # plantas da barricada são maiores (até ~0,58 m, abaixo de GRASS_MAX_HEIGHT)
const WALL_SCALE_MAX := 0.44

## Posições do mato dentro da arena (sempre as mesmas): parte solta, parte em manchas, parte junto dos muros.
static func grass_positions() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS
	var centers: Array[Vector2] = []
	for i in PATCH_COUNT:
		var manchas := ArenaLayout.grass_patches()
		var g: Vector3 = manchas[rng.randi() % manchas.size()]
		var a := rng.randf() * TAU
		var r := g.z * sqrt(rng.randf())
		centers.append(Vector2(g.x + cos(a) * r, g.y + sin(a) * r))
	var out: Array[Vector3] = []
	var guard := 0
	while out.size() < ArenaLayout.GRASS_INSTANCES and guard < ArenaLayout.GRASS_INSTANCES * 50:
		guard += 1
		var roll := rng.randf()
		var p: Vector3
		if roll < SHARE_PATCHES:
			var c := centers[rng.randi() % centers.size()]
			p = Vector3(c.x + rng.randfn(0.0, PATCH_SPREAD), 0.0, c.y + rng.randfn(0.0, PATCH_SPREAD))
			if not ArenaLayout.grass_cover(p):
				continue
		elif roll < SHARE_PATCHES + SHARE_WALLS:
			var along := rng.randf_range(-limit, limit)
			var depth := limit - rng.randf_range(0.0, WALL_BAND)
			var sign := -1.0 if rng.randf() < 0.5 else 1.0
			p = Vector3(sign * depth, 0.0, along) if rng.randf() < 0.5 else Vector3(along, 0.0, sign * depth)
		else:
			p = Vector3(rng.randf_range(-limit, limit), 0.0, rng.randf_range(-limit, limit))
		if maxf(absf(p.x), absf(p.z)) > limit:
			continue
		if Vector2(p.x, p.z).length() < CENTER_CLEARANCE:
			continue
		if ArenaLayout.is_blocked(p, OBSTACLE_MARGIN):
			continue
		out.append(p)
	return out

## Quantas plantas nascem em volta de uma peça: pelo tamanho da pegada dela.
static func ring_count(o: Dictionary) -> int:
	var s: Vector3 = o.get("tamanho", Vector3.ZERO)
	var volta := TAU * ArenaLayout.footprint_radius(o) if o.get("forma", "box") == "cilindro" else 2.0 * (s.x + s.z)
	return clampi(roundi(volta * RING_PER_M), RING_MIN, RING_MAX)

## Plantas em volta da base de um obstáculo (sempre as mesmas): de RING_NEAR a RING_FAR da pegada, nunca dentro dela.
static func ring_positions(o: Dictionary) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = OVERGROWTH_SEED + String(o["id"]).hash()
	var c: Vector3 = o["pos"]
	var reach := ArenaLayout.footprint_radius(o) + RING_FAR + 0.2
	var want := ring_count(o)
	var out: Array[Vector3] = []
	var guard := 0
	while out.size() < want and guard < want * 200:
		guard += 1
		var a := rng.randf() * TAU
		var r := reach * sqrt(rng.randf())
		var p := Vector3(c.x + cos(a) * r, 0.0, c.z + sin(a) * r)
		if ArenaLayout.in_footprint(o, p, RING_NEAR) or not ArenaLayout.in_footprint(o, p, RING_FAR):
			continue
		out.append(p)
	return out

## Plantas grandes encostadas por dentro dos muros, em trechos (cerca de WALL_OVERGROWTH_SHARE do comprimento).
static func wall_positions() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = OVERGROWTH_SEED + 99
	var out: Array[Vector3] = []
	var reach := ArenaLayout.HALF_SIZE - 1.0
	for wall in 4:
		var t := -reach + rng.randf_range(0.0, 3.0)
		while t < reach:
			var seg := rng.randf_range(3.0, 6.0)
			var gap := seg * (1.0 - ArenaLayout.WALL_OVERGROWTH_SHARE) / ArenaLayout.WALL_OVERGROWTH_SHARE * rng.randf_range(0.7, 1.3)
			var n := int(seg * ArenaLayout.WALL_OVERGROWTH_PER_M)
			for i in n:
				var along := t + rng.randf_range(0.0, seg)
				if along > reach:
					continue
				var depth := ArenaLayout.HALF_SIZE - rng.randf_range(WALL_PLANT_NEAR, WALL_PLANT_FAR)
				var q := Vector3(depth, 0.0, along)
				match wall:
					1: q = Vector3(-depth, 0.0, along)
					2: q = Vector3(along, 0.0, depth)
					3: q = Vector3(along, 0.0, -depth)
				out.append(q)
			t += seg + gap
	return out

func build() -> void:
	name = "Vegetation"
	_build_grass()

func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED + 1
	_add_plants(grass_positions(), GRASS_SCALE_MIN, GRASS_SCALE_MAX, rng)
	var orng := RandomNumberGenerator.new()
	orng.seed = OVERGROWTH_SEED + 1
	for o in ArenaLayout.obstacles():
		_add_plants(ring_positions(o), GRASS_SCALE_MIN, GRASS_SCALE_MAX, orng)
	_add_plants(wall_positions(), WALL_SCALE_MIN, WALL_SCALE_MAX, orng)

## Um MultiMesh por modelo de mato.
func _add_plants(positions: Array[Vector3], smin: float, smax: float, rng: RandomNumberGenerator) -> void:
	var models := ArenaLayout.GRASS_MODELS
	for m in models.size():
		var found := _first_mesh(models[m])
		if found.is_empty():
			continue
		var mine: Array[Vector3] = []
		for i in positions.size():
			if i % models.size() == m:
				mine.append(positions[i])
		if mine.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = found["mesh"]
		mm.instance_count = mine.size()
		for i in mine.size():
			var s := rng.randf_range(smin, smax)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s)
			mm.set_instance_transform(i, Transform3D(basis, mine[i]) * (found["xf"] as Transform3D))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

## Primeiro MeshInstance3D do modelo e a transformação dele dentro do modelo.
func _first_mesh(path: String) -> Dictionary:
	var root := (load(path) as PackedScene).instantiate()
	var result := {}
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			result = {"mesh": (n as MeshInstance3D).mesh, "xf": xf}
			break
		for c in n.get_children():
			stack.append([c, xf])
	root.free()
	return result
