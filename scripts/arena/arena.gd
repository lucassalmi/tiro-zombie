class_name Arena
extends Node3D
## Monta o pátio: chão, muro com brechas, peças do mapa e luz.
## O que entra em cada mapa vem de ArenaLayout (que lê map_base.gd ou map_mercado.gd).

const WALL_TEX := "res://assets/textures/wall/"
const WALL_TEX_METERS := 4.0 # tamanho real de uma repetição da textura
const WALL_TINT := Color(1.0, 1.05, 1.2)
const STRIPE_COLOR := Color(0.85, 0.6, 0.12)
const STRIPE_HEIGHT := 0.12
const STRIPE_SINK := 0.015 # a faixa fica abaixo do topo do muro (evita piscar)
const COLLISION_LAYER := 1
const WALL_COLLISION_EXTRA_HEIGHT := 2.0 # a colisão é mais alta que o muro (segura granada e soldado)
## Luz vermelha de emergência em cada brecha: marca por onde a horda entra.
const GATE_LIGHT_COLOR := Color(1.0, 0.18, 0.12)
const GATE_LIGHT_ENERGY := 3.2
const GATE_LIGHT_RANGE := 7.0
const GATE_LIGHT_HEIGHT := 2.2

var ground: ArenaGround
var lighting: ArenaLighting
var navigation: ArenaNavigation
var decor: Node3D
var vegetation: ArenaVegetation
var gate_lights: Array[OmniLight3D] = []

func build() -> void:
	ground = ArenaGround.new()
	ground.name = "Ground"
	add_child(ground)
	ground.build()
	_build_walls()
	_build_scenery()
	_build_pieces()
	navigation = ArenaNavigation.new()
	navigation.name = "Navigation"
	add_child(navigation)
	navigation.bake_now()
	lighting = ArenaLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	lighting.build()
	if ArenaLayout.has_vegetation():
		_build_vegetation()

## Brechas em coordenadas do mundo (o jogo faz a horda nascer nelas; o minimapa as desenha).
func gates() -> Array:
	return ArenaLayout.gate_list()

# ---------------- muro ----------------

func _wall_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = WALL_TINT
	m.albedo_texture = load(WALL_TEX + "color.jpg")
	m.normal_enabled = true
	m.normal_texture = load(WALL_TEX + "normal.jpg")
	m.roughness_texture = load(WALL_TEX + "roughness.jpg")
	m.ao_enabled = true
	m.ao_texture = load(WALL_TEX + "ao.jpg")
	# triplanar de mundo: a pedra repete a cada 4 m em qualquer face, sem esticar na caixa
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / WALL_TEX_METERS
	return m

## Trechos de muro de um lado, pulando as brechas. Devolve pares [início, fim] ao longo do muro.
## De onde até onde vai o muro de um lado. Norte e sul vão até fora da esquina e
## fecham os quatro cantos; leste e oeste param antes, senão os blocos se cruzariam.
static func wall_span(side: String) -> Vector2:
	var half := ArenaLayout.HALF_SIZE
	if side == "norte" or side == "sul":
		return Vector2(-(half + ArenaLayout.WALL_THICKNESS), half + ArenaLayout.WALL_THICKNESS)
	return Vector2(-half, half)

static func wall_runs(side: String, gates_table: Array, from: float, to: float) -> Array:
	var holes: Array = []
	for g in gates_table:
		if g["lado"] == side:
			var c: float = g["onde"]
			var h: float = float(g["largura"]) * 0.5
			holes.append([c - h, c + h])
	holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var runs: Array = []
	var cursor := from
	for h in holes:
		if h[0] > cursor:
			runs.append([cursor, minf(h[0], to)])
		cursor = maxf(cursor, h[1])
	if cursor < to:
		runs.append([cursor, to])
	return runs

func _build_walls() -> void:
	var wall_mat := _wall_material()
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = STRIPE_COLOR
	var h := ArenaLayout.WALL_HEIGHT
	var t := ArenaLayout.WALL_THICKNESS
	var half := ArenaLayout.HALF_SIZE
	var gates_table := ArenaLayout.gates()
	for side in ["norte", "sul", "oeste", "leste"]:
		var span := wall_span(side)
		for run in wall_runs(side, gates_table, span.x, span.y):
			var a: float = run[0]
			var b: float = run[1]
			if b - a < 0.05:
				continue
			var mid := (a + b) * 0.5
			var length := b - a
			var pos := Vector3.ZERO
			var size := Vector3.ZERO
			match side:
				"norte":
					pos = Vector3(mid, h / 2, -half - t / 2)
					size = Vector3(length, h, t)
				"sul":
					pos = Vector3(mid, h / 2, half + t / 2)
					size = Vector3(length, h, t)
				"oeste":
					pos = Vector3(-half - t / 2, h / 2, mid)
					size = Vector3(t, h, length)
				_:
					pos = Vector3(half + t / 2, h / 2, mid)
					size = Vector3(t, h, length)
			_wall_block(pos, size, wall_mat, stripe_mat)
	_build_gate_marks()

func _wall_block(pos: Vector3, size: Vector3, wall_mat: Material, stripe_mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = COLLISION_LAYER
	body.set_meta("surface", "stone") # tiro no muro faz poeira e lascas; no resto (metal) só faíscas
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size + Vector3(0, WALL_COLLISION_EXTRA_HEIGHT, 0)
	cs.shape = bs
	cs.position.y = WALL_COLLISION_EXTRA_HEIGHT / 2.0
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = size
	mi.mesh = wm
	mi.material_override = wall_mat
	body.add_child(mi)
	var st := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(size.x + 0.02, STRIPE_HEIGHT, size.z + 0.02)
	st.mesh = sm
	st.material_override = stripe_mat
	st.position.y = size.y / 2 - STRIPE_HEIGHT / 2 - STRIPE_SINK
	body.add_child(st)

## Cada brecha ganha dois blocos de entulho na beirada e uma luz vermelha piscando.
func _build_gate_marks() -> void:
	var marks := Node3D.new()
	marks.name = "Brechas"
	add_child(marks)
	var rubble := StandardMaterial3D.new()
	rubble.albedo_color = Color(0.20, 0.19, 0.18)
	rubble.roughness = 1.0
	for g in ArenaLayout.gate_list():
		var p: Vector3 = g["pos"]
		var dir: Vector3 = g["dir"]
		var side_dir := dir.cross(Vector3.UP)
		for s in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.1, 0.5, 1.1)
			mi.mesh = bm
			mi.material_override = rubble
			mi.position = p + side_dir * (g["largura"] * 0.5 * s) - dir * 0.4 + Vector3(0, 0.25, 0)
			mi.rotation.y = randf() * 0.6
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marks.add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = GATE_LIGHT_COLOR
		l.light_energy = GATE_LIGHT_ENERGY
		l.omni_range = GATE_LIGHT_RANGE
		l.shadow_enabled = false
		l.position = p + Vector3(0, GATE_LIGHT_HEIGHT, 0)
		marks.add_child(l)
		gate_lights.append(l)

func _process(delta: float) -> void:
	# as luzes das brechas pulsam devagar, fora de fase
	var t := Time.get_ticks_msec() / 1000.0
	for i in gate_lights.size():
		var k := 0.55 + 0.45 * sin(t * 2.2 + i * 1.7)
		gate_lights[i].light_energy = GATE_LIGHT_ENERGY * k

# ---------------- cenário e peças ----------------

## Modelo grande de fundo (o estacionamento do mercado), sem colisão própria.
func _build_scenery() -> void:
	var holder := Node3D.new()
	holder.name = "Cenario"
	add_child(holder)
	for row in ArenaLayout.scenery():
		var inst := _add_model(holder, row["modelo"], row["pos"], row["rot_y"], row["escala"])
		if inst != null:
			_no_shadows(inst, "cenario")
	_build_scenery_collision(holder)

## Caixas invisíveis que dão colisão ao cenário (tabela gerada por tools/mapa_colisao.gd).
## As que ficariam na boca de uma brecha são puladas: é por ali que a horda entra.
func _build_scenery_collision(holder: Node3D) -> void:
	for r in ArenaLayout.scenery_collision():
		var c: Vector2 = r["pos"]
		var s: Vector2 = r["tamanho"]
		if ArenaLayout.blocks_gate(c, s):
			continue
		var alta: bool = r["alta"]
		var h := ArenaLayout.TALL_HEIGHT if alta else ArenaLayout.LOW_HEIGHT
		var body := StaticBody3D.new()
		body.name = r["id"]
		body.collision_layer = COLLISION_LAYER
		body.set_meta("surface", "stone")
		body.position = Vector3(c.x, 0, c.y)
		holder.add_child(body)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(s.x, h, s.y)
		cs.shape = box
		cs.position.y = h / 2.0
		body.add_child(cs)

func _build_pieces() -> void:
	decor = Node3D.new()
	decor.name = "Decor"
	add_child(decor)
	for row in ArenaLayout.posts():
		var m := _add_model(decor, row["modelo"], row["pos"], row["rot_y"], 1.0)
		if m != null:
			m.basis = Basis(Vector3.UP, deg_to_rad(row["rot_y"])) * Basis(Vector3.RIGHT, deg_to_rad(row["inclina"]))
	for row in ArenaLayout.pieces():
		if row.get("colisao", "") == "":
			var small := _add_model(decor, row["modelo"], row["pos"], row["rot_y"], row["escala"])
			if small != null:
				_no_shadows(small, "enfeite")
		else:
			_build_obstacle(row)

## Peça com colisão: um corpo fixo com a pegada da tabela e o modelo dentro.
func _build_obstacle(o: Dictionary) -> void:
	var h := ArenaLayout.collision_height(o)
	var s: Vector3 = o["tamanho"]
	var body := StaticBody3D.new()
	body.name = o["id"]
	body.collision_layer = COLLISION_LAYER
	body.set_meta("surface", "metal")
	body.position = o["pos"]
	body.rotation_degrees.y = o["rot_y"]
	add_child(body)
	var cs := CollisionShape3D.new()
	if o.get("forma", "box") == "cilindro":
		var cyl := CylinderShape3D.new()
		cyl.radius = s.x / 2.0
		cyl.height = h
		cs.shape = cyl
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(s.x, h, s.z)
		cs.shape = box
	cs.position.y = h / 2.0
	body.add_child(cs)
	_add_model(body, o["modelo"], Vector3.ZERO, 0.0, o["escala"])

## Instancia um modelo dentro de um nó pai. O modelo vai sempre num suporte próprio:
## alguns .glb trazem a raiz deslocada e não dá para mexer na posição dela direto.
func _add_model(parent: Node, ref: String, pos: Vector3, rot_y: float, scale: float) -> Node3D:
	var inst := ArenaProps.make(ref)
	if inst == null:
		return null
	var holder := Node3D.new()
	holder.name = ref.get_file().get_basename() if ref.begins_with("res://") else ref.replace(":", "_")
	holder.position = pos
	holder.rotation_degrees.y = rot_y
	holder.scale = Vector3.ONE * scale
	holder.add_child(inst)
	parent.add_child(holder)
	return holder

func _build_vegetation() -> void:
	vegetation = ArenaVegetation.new()
	add_child(vegetation)
	vegetation.build()

## Peças que não precisam de sombra: menos trabalho para a placa de vídeo.
func _no_shadows(node: Node3D, layer: String) -> void:
	node.set_meta("camada", layer)
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
