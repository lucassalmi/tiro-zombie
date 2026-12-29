class_name ArenaVegetation
extends Node3D
## Mato dentro da arena (MultiMesh, sem colisão, baixo) e árvores extras do lado de fora.
## Tudo sorteado com semente fixa: a arena é sempre igual.

const SHADER := preload("res://scripts/arena/vegetation.gdshader")
const BURN_TIME := 4.0 # quanto uma planta leva para virar cinza
const BURN_SPREAD := 0.35 # o fogo leva isso do meio até a beira da poça
const GRASS_SEED := 20261215
const TREE_SEED := 20261216
const CENTER_CLEARANCE := 2.0 # nada de mato colado no soldado ao nascer
const OBSTACLE_MARGIN := 0.3
# como o mato se espalha: uma parte solta pelo chão, uma parte em manchas e uma parte junto dos muros
const SHARE_PATCHES := 0.70 # a maior parte do mato fica dentro das manchas de grama do chão (ArenaLayout.GRASS_PATCHES)
const SHARE_WALLS := 0.10
const PATCH_COUNT := 160
const PATCH_SPREAD := 1.5 # espalhamento de cada mancha, em metros
const WALL_BAND := 4.0 # largura da faixa junto dos muros onde o mato é mais denso
const GRASS_SCALE_MIN := 0.18 # o modelo mais alto (cerca de 1,3 m) vezes o máximo abaixo fica abaixo de GRASS_MAX_HEIGHT
const GRASS_SCALE_MAX := 0.30
const OVERGROWTH_SEED := 20261217
const RING_NEAR := 0.1 # plantas em volta da base: de 0,1 a 0,6 m da pegada do obstáculo
const RING_FAR := 0.6
const TOP_INSET := 0.3 # plantas do teto ficam essa distância para dentro da borda
const WALL_PLANT_NEAR := 0.1 # plantas da barricada: de 0,1 a 0,9 m do muro, por dentro
const WALL_PLANT_FAR := 0.9
const TUNNEL_PLANT_MARGIN := 0.3 # as plantas do muro não nascem em cima de uma boca de túnel
const WALL_SCALE_MIN := 0.30 # plantas da barricada são maiores (até ~0,58 m, abaixo de GRASS_MAX_HEIGHT)
const WALL_SCALE_MAX := 0.44
const TREE_INNER_LIMIT := 32.0 # árvores extras começam além daqui
const TREE_OUTER_LIMIT := 56.0
const TREE_SCALE_MIN := 0.85
const TREE_SCALE_MAX := 1.3

# o mato do chão, para poder esconder num círculo e devolver (sem janela o MultiMesh não guarda, então guardamos aqui)
var _tufts: Array[Dictionary] = [] # {mm, i, xf, at, hidden}

## Posições do mato dentro da arena (sempre as mesmas): parte solta, parte em manchas, parte junto dos muros.
static func grass_positions() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.WALL_CLEARANCE_GRASS
	var centers: Array[Vector2] = []
	for i in PATCH_COUNT:
		var g: Vector3 = ArenaLayout.GRASS_PATCHES[rng.randi() % ArenaLayout.GRASS_PATCHES.size()]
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

## Plantas em volta da base de um obstáculo (sempre as mesmas): de RING_NEAR a RING_FAR da pegada, nunca dentro dela.
static func ring_positions(o: Dictionary) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = OVERGROWTH_SEED + String(o["id"]).hash()
	var c: Vector3 = o["pos"]
	var reach := ArenaLayout.footprint_radius(o) + RING_FAR + 0.2
	var want: int = o["overgrowth"]["ring"]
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

## Altura do teto do modelo do obstáculo (medida no próprio modelo, com a escala da tabela).
static func roof_height(o: Dictionary) -> float:
	var root := (load(o["model"]) as PackedScene).instantiate() as Node3D
	var top := 0.0
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			top = maxf(top, (xf * (n as MeshInstance3D).get_aabb()).end.y)
		for ch in n.get_children():
			stack.append([ch, xf])
	root.free()
	return top * float(o["scale"])

## Plantas no teto de um obstáculo alto (vazio nos baixos), já na altura do teto.
static func top_positions(o: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var want: int = o["overgrowth"]["top"]
	if o["height"] != "tall" or want <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = OVERGROWTH_SEED + 7 + String(o["id"]).hash()
	var c: Vector3 = o["pos"]
	var s: Vector3 = o["size"]
	var roof := roof_height(o)
	var rad := deg_to_rad(o["rot_y"])
	for i in want:
		var local := Vector2(rng.randf_range(-1.0, 1.0) * (s.x / 2.0 - TOP_INSET), rng.randf_range(-1.0, 1.0) * (s.z / 2.0 - TOP_INSET))
		var w := local.rotated(-rad)
		out.append(Vector3(c.x + w.x, roof, c.z + w.y))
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
				if ArenaLayout.in_any_tunnel(q, TUNNEL_PLANT_MARGIN):
					continue
				out.append(q)
			t += seg + gap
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

var _material: ShaderMaterial # um só para todo o mato
var _clock := 1.0 # relógio da queima; 0 nas plantas quer dizer "nunca pegou"
var _burn_until := 0.0
var _ground := PackedVector2Array() # onde está cada item de _tufts, para achar depressa quem pega fogo

func build() -> void:
	name = "Vegetation"
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("u_burn_time", BURN_TIME)
	set_process(false)
	_build_grass()
	_build_trees()

func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRASS_SEED + 1
	_add_plants(grass_positions(), GRASS_SCALE_MIN, GRASS_SCALE_MAX, rng)
	var orng := RandomNumberGenerator.new()
	orng.seed = OVERGROWTH_SEED + 1
	for o in ArenaLayout.OBSTACLES:
		_add_plants(ring_positions(o), GRASS_SCALE_MIN, GRASS_SCALE_MAX, orng)
		var top := top_positions(o)
		if not top.is_empty():
			_add_plants(top, GRASS_SCALE_MIN, GRASS_SCALE_MAX, orng, top[0].y)
	_add_plants(wall_positions(), WALL_SCALE_MIN, WALL_SCALE_MAX, orng)

## Um MultiMesh por modelo de mato. "roof" > 0: plantas em cima de um obstáculo (marcadas com meta "teto").
func _add_plants(positions: Array[Vector3], smin: float, smax: float, rng: RandomNumberGenerator, roof := -1.0) -> void:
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
		var tex: Texture2D = (found["mesh"] as Mesh).surface_get_material(0).albedo_texture
		var leaf := 0.0 if tex.resource_path.ends_with("Grass.png") else 1.0
		_material.set_shader_parameter("u_grass" if leaf == 0.0 else "u_leaves", tex)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = found["mesh"]
		mm.instance_count = mine.size()
		for i in mine.size():
			var s := rng.randf_range(smin, smax)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s)
			var xf := Transform3D(basis, mine[i]) * (found["xf"] as Transform3D)
			mm.set_instance_transform(i, xf)
			mm.set_instance_custom_data(i, Color(0.0, leaf, 0.0, 0.0))
			if roof < 0.0:
				_tufts.append({"mm": mm, "i": i, "xf": xf, "at": mine[i], "hidden": false, "leaf": leaf, "burn": 0.0})
				_ground.append(Vector2(mine[i].x, mine[i].z))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if roof >= 0.0:
			node.set_meta("teto", roof)
		add_child(node)

## Some com o mato do chão num círculo (a terra se abrindo); devolve quantos sumiram.
func hide_grass_near(center: Vector3, radius: float) -> int:
	var n := 0
	for t in _tufts:
		var at: Vector3 = t["at"]
		if t["hidden"] or Vector2(at.x - center.x, at.z - center.z).length() >= radius:
			continue
		(t["mm"] as MultiMesh).set_instance_transform(t["i"], Transform3D(Basis.from_scale(Vector3.ZERO), at))
		t["hidden"] = true
		n += 1
	return n

func hidden_grass() -> int:
	return _tufts.reduce(func(sum: int, t: Dictionary) -> int: return sum + int(t["hidden"]), 0)

func restore_grass() -> void:
	for t in _tufts:
		if t["hidden"]:
			(t["mm"] as MultiMesh).set_instance_transform(t["i"], t["xf"])
			t["hidden"] = false

## Põe fogo no mato do chão num círculo; o fogo vai do meio para a beira. Devolve quantas pegaram.
func burn_circle(center: Vector3, radius: float) -> int:
	var n := 0
	var middle := Vector2(center.x, center.z)
	var reach := radius * radius
	for k in _ground.size():
		if _ground[k].distance_squared_to(middle) >= reach:
			continue
		var t := _tufts[k]
		var d := _ground[k].distance_to(middle)
		if t["burn"] > 0.0:
			continue
		_set_burn(t, _clock + BURN_SPREAD * d / radius)
		_burn_until = maxf(_burn_until, t["burn"] + BURN_TIME)
		n += 1
	if n > 0:
		set_process(true)
	return n

func burnt_grass() -> int:
	return _tufts.reduce(func(sum: int, t: Dictionary) -> int: return sum + int(t["burn"] > 0.0), 0)

func fire_clock() -> float:
	return _clock

## Termina de queimar na hora (loja, troca de fase): ficam as cinzas.
func settle_fire() -> void:
	_clock = maxf(_clock, _burn_until + 0.01)
	_material.set_shader_parameter("u_now", _clock)
	set_process(false)

func restore_burnt() -> void:
	for t in _tufts:
		if t["burn"] > 0.0:
			_set_burn(t, 0.0)

func _set_burn(t: Dictionary, when: float) -> void:
	t["burn"] = when
	(t["mm"] as MultiMesh).set_instance_custom_data(t["i"], Color(when, t["leaf"], 0.0, 0.0))

func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("u_now", _clock)
	if _clock >= _burn_until:
		set_process(false)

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
