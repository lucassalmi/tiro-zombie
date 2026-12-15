class_name ArenaVegetation
extends Node3D
## Mato dentro da arena (MultiMesh, sem colisão, baixo) e árvores extras do lado de fora.
## Tudo sorteado com semente fixa: a arena é sempre igual.

const GRASS_SEED := 20261215
const TREE_SEED := 20261216
const CENTER_CLEARANCE := 2.0 # nada de mato colado no soldado ao nascer
const OBSTACLE_MARGIN := 0.3
# como o mato se espalha: uma parte solta pelo chão, uma parte em manchas e uma parte junto dos muros
const SHARE_PATCHES := 0.40
const SHARE_WALLS := 0.20
const PATCH_COUNT := 140
const PATCH_SPREAD := 1.5 # espalhamento de cada mancha, em metros
const WALL_BAND := 4.0 # largura da faixa junto dos muros onde o mato é mais denso
const GRASS_SCALE_MIN := 0.18 # o modelo mais alto (cerca de 1,3 m) vezes o máximo abaixo fica abaixo de GRASS_MAX_HEIGHT
const GRASS_SCALE_MAX := 0.30
const TREE_INNER_LIMIT := 32.0 # árvores extras começam além daqui
const TREE_OUTER_LIMIT := 56.0
const TREE_SCALE_MIN := 0.85
const TREE_SCALE_MAX := 1.3

## Posições do mato dentro da arena (sempre as mesmas): parte solta, parte em manchas, parte junto dos muros.
static func grass_positions() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS
	var centers: Array[Vector2] = []
	for i in PATCH_COUNT:
		centers.append(Vector2(rng.randf_range(-limit, limit), rng.randf_range(-limit, limit)))
	var out: Array[Vector3] = []
	var guard := 0
	while out.size() < ArenaLayout.GRASS_INSTANCES and guard < ArenaLayout.GRASS_INSTANCES * 50:
		guard += 1
		var roll := rng.randf()
		var p: Vector3
		if roll < SHARE_PATCHES:
			var c := centers[rng.randi() % centers.size()]
			p = Vector3(c.x + rng.randfn(0.0, PATCH_SPREAD), 0.0, c.y + rng.randfn(0.0, PATCH_SPREAD))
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

## Posições das árvores extras, todas fora da arena (sempre as mesmas).
static func tree_positions() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array[Vector3] = []
	var guard := 0
	while out.size() < ArenaLayout.TREES_OUTSIDE and guard < ArenaLayout.TREES_OUTSIDE * 50:
		guard += 1
		var p := Vector3(rng.randf_range(-TREE_OUTER_LIMIT, TREE_OUTER_LIMIT), 0.0, rng.randf_range(-TREE_OUTER_LIMIT, TREE_OUTER_LIMIT))
		if maxf(absf(p.x), absf(p.z)) < TREE_INNER_LIMIT:
			continue
		out.append(p)
	return out

func build() -> void:
	name = "Vegetation"
	_build_grass()
	_build_trees()

func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED + 1
	var positions := grass_positions()
	var models := ArenaLayout.GRASS_MODELS
	for m in models.size():
		var found := _first_mesh(models[m])
		if found.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = found["mesh"]
		var mine: Array[Vector3] = []
		for i in positions.size():
			if i % models.size() == m:
				mine.append(positions[i])
		mm.instance_count = mine.size()
		for i in mine.size():
			var s := rng.randf_range(GRASS_SCALE_MIN, GRASS_SCALE_MAX)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s)
			mm.set_instance_transform(i, Transform3D(basis, mine[i]) * (found["xf"] as Transform3D))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED + 1
	for p in tree_positions():
		var path: String = ArenaLayout.TREE_MODELS[rng.randi() % ArenaLayout.TREE_MODELS.size()]
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		inst.position = p
		inst.rotation_degrees.y = rng.randf_range(0.0, 360.0)
		inst.scale = Vector3.ONE * rng.randf_range(TREE_SCALE_MIN, TREE_SCALE_MAX)
		add_child(inst)
		for g in inst.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
