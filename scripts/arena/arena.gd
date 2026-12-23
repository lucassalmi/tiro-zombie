class_name Arena
extends Node3D
## Monta a arena: chão, muros e luz. O layout vem de ArenaLayout.

const WALL_COLLISION_LAYER := 1
const WALL_COLLISION_EXTRA_HEIGHT := 2.0 # a colisão é mais alta que o muro (segura granada e soldado)

var ground: ArenaGround
var lighting: ArenaLighting
var navigation: ArenaNavigation
var decor: Node3D
var vegetation: ArenaVegetation
var tunnels: Array[TunnelMouth] = []
var _wall_material: ShaderMaterial # a luz muda a cor dele conforme a hora do dia
var _posts: Array[Node3D] = []
var _inside_decor: Array[Dictionary] = [] # {"node": Node3D, "pos": Vector3}: os enfeites que o helicóptero pousado esconde

func build() -> void:
	ArenaLayout.clear_temp_blocks() # as pegadas são static: sobrevivem a recarregar a cena, e o mato usa o is_blocked
	ground = ArenaGround.new()
	ground.name = "Ground"
	add_child(ground)
	ground.build()
	_build_walls()
	add_child(WallBlood.build()) # o sangue seco no topo (uma chamada de desenho, sem sombra nem colisão)
	add_child(WallBlood.build_drips()) # os fios ainda molhados na face de dentro (mais uma)
	_build_obstacles()
	_build_decor()
	_build_vegetation()
	_build_tunnels()
	PostoKit.size("municao") # já carrega a caixa de munição: a primeira que cair não engasga o jogo
	navigation = ArenaNavigation.new()
	navigation.name = "Navigation"
	add_child(navigation)
	navigation.bake_now()
	lighting = ArenaLighting.new()
	lighting.name = "Lighting"
	lighting.wall_material = _wall_material
	lighting.ground = ground
	add_child(lighting)
	lighting.build()

func _build_walls() -> void:
	var wall_mat := WallMaterial.build() # concreto velho; um material só para os quatro
	_wall_material = wall_mat
	var h := ArenaLayout.WALL_HEIGHT
	var t := ArenaLayout.WALL_THICKNESS
	var half := ArenaLayout.HALF_SIZE
	var L := half * 2 + t * 2
	var walls := [
		[Vector3(0, h / 2, -half - t / 2), Vector3(L, h, t)],
		[Vector3(0, h / 2, half + t / 2), Vector3(L, h, t)],
		[Vector3(-half - t / 2, h / 2, 0), Vector3(t, h, L)],
		[Vector3(half + t / 2, h / 2, 0), Vector3(t, h, L)],
	]
	for w in walls:
		var body := StaticBody3D.new()
		body.collision_layer = WALL_COLLISION_LAYER
		body.set_meta("surface", "stone") # tiro no muro faz poeira e lascas; no resto (metal) só faíscas
		body.position = w[0]
		_takes_marks(body, "concrete")
		body.set_meta("mark_wall", true) # a marca leva o tom da hora, como o muro
		add_child(body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[1] + Vector3(0, WALL_COLLISION_EXTRA_HEIGHT, 0)
		cs.shape = bs
		cs.position.y = 1.0
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = w[1]
		mi.mesh = wm
		mi.material_override = wall_mat
		body.add_child(mi)

## Quem leva marca de tiro ("concrete" ou "metal"; ver BulletMarks).
func _takes_marks(body: Node3D, mark: String) -> void:
	body.set_meta("mark", mark)
	body.add_to_group(BulletMarks.GROUP)

const OBSTACLE_COLLISION_LAYER := 1

func _build_obstacles() -> void:
	for o in ArenaLayout.OBSTACLES:
		var body := StaticBody3D.new()
		body.name = o["id"]
		body.collision_layer = OBSTACLE_COLLISION_LAYER
		body.position = o["pos"]
		body.rotation_degrees.y = o["rot_y"]
		if o.has("mark"):
			_takes_marks(body, o["mark"])
			body.set_meta("mark_only", o.get("mark_only", []))
		if o.has("surface"):
			body.set_meta("surface", o["surface"])
		add_child(body)
		if o.has("boxes"):
			for part in o["boxes"]:
				var box := _add_collision(body, "box", part["size"], ArenaLayout.collision_height(o))
				box.position += part["pos"]
				box.rotation_degrees.y = part["rot_y"]
		else:
			_add_collision(body, o["shape"], o["size"], ArenaLayout.collision_height(o))
		for part in o.get("tall_parts", []):
			var top := _add_collision(body, "box", part["size"], ArenaLayout.TALL_HEIGHT)
			top.position += part["pos"]
			top.rotation_degrees.y = part["rot_y"]
		if o.has("looks"):
			for look in o["looks"]:
				_add_look(body, look)
		else:
			for at in [o.get("at", Vector3.ZERO)] + o["extras"]:
				_add_model(body, o, at, o.get("piece_rot", 0.0), o["scale"])

## As cópias de um item de "looks"; com "merge", todas numa malha só, um pedaço por material (um desenho cada).
func _add_look(body: Node3D, look: Dictionary) -> void:
	var scale: float = look.get("scale", 1.0)
	if not look.has("merge"):
		for copy in look["copies"]:
			_add_model(body, look, copy[0], copy[1], scale)
		return
	var source := _instance(look)
	var tools := {} # material -> SurfaceTool
	for node in source.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var inside := PostoKit._transform_in(mi, source)
		for copy in look["copies"]:
			var at := Transform3D(Basis(Vector3.UP, deg_to_rad(copy[1])).scaled(Vector3.ONE * scale), copy[0])
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				if not tools.has(mat):
					tools[mat] = SurfaceTool.new()
				(tools[mat] as SurfaceTool).append_from(mi.mesh, i, at * inside)
	source.free()
	var mesh := ArrayMesh.new()
	for mat in tools:
		(tools[mat] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var merged := MeshInstance3D.new()
	merged.name = look["merge"]
	merged.mesh = mesh
	body.add_child(merged)

func _add_collision(body: StaticBody3D, shape: String, size: Vector3, height: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = _obstacle_shape(shape, size, height)
	cs.position.y = height / 2.0
	body.add_child(cs)
	return cs

func _obstacle_shape(shape: String, size: Vector3, height: float) -> Shape3D:
	if shape == "cylinder":
		var cylinder := CylinderShape3D.new()
		cylinder.radius = size.x / 2.0
		cylinder.height = height
		return cylinder
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, height, size.z)
	return box

## Decoração sem colisão: barricada, postes, lado de fora e props soltos.
func _build_decor() -> void:
	decor = Node3D.new()
	decor.name = "Decor"
	add_child(decor)
	decor.add_child(ArenaFence.build())
	for row in ArenaLayout.POSTS:
		var m := _add_model(decor, row, row["pos"], row["rot_y"], 1.0)
		m.basis = Basis(Vector3.UP, deg_to_rad(row["rot_y"])) * Basis(Vector3.RIGHT, deg_to_rad(row["tilt_deg"]))
		_posts.append(m)
	for row in ArenaLayout.OUTSIDE:
		var far := _add_model(decor, row, row["pos"], row["rot_y"], row["scale"])
		_no_shadows(far, "fora")
	for row in ArenaLayout.INSIDE_DECOR:
		var small := _add_model(decor, row, row["pos"], row["rot_y"], row["scale"])
		_no_shadows(small, "dentro")
		_inside_decor.append({"node": small, "pos": row["pos"]})

## Esconde ou mostra os 6 postes (a cena final esconde do corte da tomada 5 até o bombardeio).
func set_posts_visible(on: bool) -> void:
	for p in _posts:
		p.visible = on

## Esconde os enfeites de INSIDE_DECOR que ficam embaixo do helicóptero pousado (`rect` no espaço de `xf`).
func hide_decor_under(xf: Transform3D, rect: Rect2) -> void:
	for d in _inside_decor:
		var local: Vector3 = xf.affine_inverse() * (d["pos"] as Vector3)
		if rect.has_point(Vector2(local.x, local.z)):
			(d["node"] as Node3D).visible = false

func restore_decor() -> void:
	for d in _inside_decor:
		(d["node"] as Node3D).visible = true

## O que a linha mostra: uma peça do posto ("piece") ou um modelo solto ("model").
func _instance(row: Dictionary) -> Node3D:
	if row.has("piece"):
		return PostoKit.make(row["piece"])
	return (load(row["model"]) as PackedScene).instantiate() as Node3D

func _add_model(parent: Node, row: Dictionary, pos: Vector3, rot_y: float, scale: float) -> Node3D:
	var inst := _instance(row)
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * scale
	parent.add_child(inst)
	return inst

func _build_vegetation() -> void:
	vegetation = ArenaVegetation.new()
	add_child(vegetation)
	vegetation.build()

## Uma boca de túnel por linha de ArenaLayout.TUNNELS (antes do mapa de navegação: ele desvia das bocas).
func _build_tunnels() -> void:
	for row in ArenaLayout.TUNNELS:
		var mouth := TunnelMouth.new()
		mouth.name = row["id"]
		mouth.setup(row)
		add_child(mouth)
		tunnels.append(mouth)

## Peças que não precisam de sombra (props pequenos, lado de fora): menos trabalho para a placa de vídeo.
func _no_shadows(node: Node3D, layer: String) -> void:
	node.set_meta("camada", layer)
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
