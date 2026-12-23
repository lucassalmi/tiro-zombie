class_name BulletMarks
extends Node3D
## Marcas de tiro no concreto (cratera rasa com uma concha de concreto lascado embaixo) e no metal (amassado com aro
## escuro e halo de tinta queimada). Um MultiMesh só, com número fixo de lugares: nada é criado durante o tiro, o mais
## velho é reaproveitado, e o sumiço é do shader, pela idade. Sem marca, escondido e parado.
##
## Quem recebe marca tem o meta "mark" ("concrete" ou "metal") no corpo de colisão. A marca vai na superfície que se VÊ,
## não na caixa da colisão: um raio segue o caminho da bala contra os triângulos do desenho, guardados uma vez. Meta
## "mark_root": onde estão as malhas, se não for o próprio corpo; "mark_only": só estes materiais levam marca.

const GROUP := "marcavel"
const SLOTS := 64
const HOLD_TIME := 3.0 # s inteira
const LIFE_TIME := 5.0 # s até sumir de vez
const CONCRETE_SIZE := Vector2(0.16, 0.28) # m, do lado da marca: quase todas perto do menor
const METAL_SIZE := Vector2(0.14, 0.22)
const SIZE_BIAS := 2.0 # quanto maior, mais raras as grandes
const LIFT := 0.006 # m à frente da superfície, para não brigar com ela
const FLATNESS := 0.012 # quanto a superfície pode fugir do plano da marca (senão ela ficaria no ar)
const EDGE := 0.36 # fração do quadrado onde se confere o apoio (o desenho vai quase até aí)
const BEHIND := 0.6 # o raio começa isto antes da colisão (o desenho pode passar um pouco dela)
const DEPTH := 1.2 # e vai até isto depois (a lata pode estar bem para dentro da caixa)
const DROP := Vector2(0.03, 0.4) # a marca fica um pouco abaixo da faísca, espalhada: a bala sai sempre a 1,35 m
const LOWER_TRIES: Array[float] = [0.08, 0.18, 0.3, 0.4, 0.5] # onde não há parede nessa altura, procura mais embaixo
const SIDE_JITTER := 0.07
const BODY_REACH := 0.06 # folga para dizer em que corpo a bala bateu
const SKIP_MATERIALS: Array[String] = ["Marca"] # pintura por cima da lata: a marca passa direto
const BLOCKERS: Array[String] = ["Cloth", "Wheel", "Fungo", "Lanterna", "Farol"] # pano, pneu, fungo e vidro: sem marca
const TILES := 8 # desenhos de cada tipo
const TILE_PIXELS := 128
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const FREE := -10000.0
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))

static var _atlas: ImageTexture # feito uma vez só: sobrevive a recarregar a cena

var node: MultiMeshInstance3D
var _mm: MultiMesh
var _mat: ShaderMaterial
var _slots: Array[Dictionary] = [] # {"birth", "type", "transform"}
var _next := 0
var _clock := 0.0
var _until := 0.0
var _last_tile := [-1, -1]

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/fx/bullet_marks.gdshader")
	_mat.set_shader_parameter("atlas", _build_atlas())
	_mat.set_shader_parameter("grid", Vector2(TILES, 2))
	_mat.set_shader_parameter("hold", HOLD_TIME)
	_mat.set_shader_parameter("life", LIFE_TIME)
	_mat.render_priority = -1 # a poeira e a fumaça passam por cima
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mm.instance_count = SLOTS
	node = MultiMeshInstance3D.new()
	node.name = "BulletMarks"
	node.multimesh = _mm
	node.material_override = _mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = BOUNDS
	add_child(node)
	_slots.resize(SLOTS)
	clear()
	# ensaio debaixo do chão, para o primeiro tiro não engasgar
	_mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, WARM_AT))
	_mm.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	_until = WARM_TIME
	_show(true)
	_prepare.call_deferred()

## Quanto a marca ainda se vê nesta idade (a mesma conta do shader).
static func alpha_at(age: float) -> float:
	return 1.0 - clampf((age - HOLD_TIME) / (LIFE_TIME - HOLD_TIME), 0.0, 1.0)

## As marcas que existem agora: {"type", "transform"} (o tamanho está na escala; +Z é a face).
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in _slots:
		if _clock - float(s["birth"]) < LIFE_TIME:
			out.append(s)
	return out

func clear() -> void:
	_next = 0
	_until = 0.0
	for i in SLOTS:
		_slots[i] = {"birth": FREE}
		_mm.set_instance_custom_data(i, Color(FREE, 0.0, 0.0, 0.0))
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), WARM_AT))
	_show(false)

func _show(on: bool) -> void:
	node.visible = on
	set_process(on)
	if on:
		_mat.set_shader_parameter("now", _clock)
		_mat.set_shader_parameter("wall_tint", WallMaterial.tint)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_clock += delta
	if _clock >= _until:
		clear()
		return
	_mat.set_shader_parameter("now", _clock)
	_mat.set_shader_parameter("wall_tint", WallMaterial.tint)

## A bala chegou em `pos` (na colisão, face `normal`), voando na direção `dir`. Devolve se ficou marca.
func hit(pos: Vector3, normal: Vector3, dir := Vector3.ZERO) -> bool:
	if absf(normal.y) > 0.7:
		return false # chão e tampos
	var bodies := _bodies_at(pos)
	if bodies.is_empty():
		return false
	var fly := Vector3(dir.x, 0.0, dir.z).normalized()
	if fly == Vector3.ZERO or fly.dot(normal) > -0.05:
		fly = -Vector3(normal.x, 0.0, normal.z).normalized()
	var side := Vector3.UP.cross(normal).normalized()
	var heights: Array[float] = [randf_range(DROP.x, DROP.y)]
	heights.append_array(LOWER_TRIES)
	var grow := pow(randf(), SIZE_BIAS)
	for drop in heights:
		var at := pos + Vector3.DOWN * drop + side * randf_range(-SIDE_JITTER, SIDE_JITTER)
		for body: Node3D in bodies:
			if _place(body, at, fly, grow):
				return true
	return false

## O raio da bala contra o desenho; com apoio em volta, a marca entra no próximo lugar.
func _place(body: Node3D, at: Vector3, fly: Vector3, grow: float) -> bool:
	var meshes := _meshes_of(body)
	var from := at - fly * BEHIND
	var found := _cast(meshes, from, at + fly * DEPTH)
	if found.is_empty() or not found["markable"]:
		return false
	var p: Vector3 = found["position"]
	var n: Vector3 = found["normal"]
	if absf(n.y) > 0.55: # mais deitada que isto, a sombra já não fica em cima
		return false
	var type: String = body.get_meta("mark")
	var span := CONCRETE_SIZE if type == "concrete" else METAL_SIZE
	# giro só leve (a sombra continua em cima); o apoio é conferido já girado
	var up := (Vector3.UP - n * n.y).normalized().rotated(n, randf_range(-0.18, 0.18))
	var right := up.cross(n)
	var size := lerpf(span.x, span.y, grow)
	if not _supported(meshes, p, n, right, up, size):
		size = span.x * 0.85 # numa beirada ou numa canaleta, uma menor ainda cabe
		if not _supported(meshes, p, n, right, up, size):
			return false
	_add(type, p, n, right, up, size, body.has_meta("mark_wall"))
	return true

## Há desenho atrás dos 4 lados da marca? Sem isso ela ficaria no ar numa beirada.
func _supported(meshes: Array, p: Vector3, n: Vector3, right: Vector3, up: Vector3, size: float) -> bool:
	for off: Vector3 in [right, -right, up, -up]:
		var q := p + off * size * EDGE
		if _cast(meshes, q + n * FLATNESS, q - n * FLATNESS).is_empty():
			return false
	return true

func _add(type: String, p: Vector3, n: Vector3, right: Vector3, up: Vector3, size: float, wall: bool) -> void:
	var kind := 0 if type == "concrete" else 1
	var tile := randi() % TILES
	if tile == _last_tile[kind]:
		tile = (tile + 1 + randi() % (TILES - 1)) % TILES # nenhuma igual à anterior
	_last_tile[kind] = tile
	var t := Transform3D(Basis(right * size, up * size, n * size), p + n * LIFT) # espelhar (abaixo) muda o contorno sem virar a luz
	_slots[_next] = {"birth": _clock, "type": type, "transform": t}
	_mm.set_instance_transform(_next, t)
	_mm.set_instance_custom_data(_next, Color(_clock, tile + kind * TILES, 1.0 if wall else 0.0, float(randi() % 2)))
	_next = (_next + 1) % SLOTS
	_until = _clock + LIFE_TIME
	_show(true)

## Os corpos com marca cuja colisão contém o ponto.
func _bodies_at(pos: Vector3) -> Array:
	var out := []
	for body: Node3D in get_tree().get_nodes_in_group(GROUP):
		for cs in body.get_children():
			if cs is CollisionShape3D and _inside(cs as CollisionShape3D, pos):
				out.append(body)
				break
	return out

static func _inside(cs: CollisionShape3D, pos: Vector3) -> bool:
	var p := cs.global_transform.affine_inverse() * pos
	if cs.shape is BoxShape3D:
		var half := (cs.shape as BoxShape3D).size / 2.0 + Vector3.ONE * BODY_REACH
		return absf(p.x) <= half.x and absf(p.y) <= half.y and absf(p.z) <= half.z
	var c := cs.shape as CylinderShape3D
	return c != null and Vector2(p.x, p.z).length() <= c.radius + BODY_REACH and absf(p.y) <= c.height / 2.0 + BODY_REACH

## O mais perto no trecho: {"position", "normal" (virada para quem vem), "markable"} ou vazio.
static func _cast(meshes: Array, from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for i in meshes.size():
		if meshes[i] == null:
			continue
		var h: Dictionary = (meshes[i] as TriangleMesh).intersect_segment(from, to)
		if h.is_empty():
			continue
		var d := from.distance_squared_to(h["position"])
		if d < near:
			near = d
			var n: Vector3 = (h["normal"] as Vector3).normalized()
			if n.dot(to - from) > 0.0:
				n = -n
			best = {"position": h["position"], "normal": n, "markable": i == 0}
	return best

## Os triângulos do que se vê num corpo, no mundo: [os que levam marca, os que só tapam]. Montado uma vez.
func _meshes_of(body: Node3D) -> Array:
	if body.has_meta("mark_meshes"):
		return body.get_meta("mark_meshes")
	var root: Node3D = body.get_meta("mark_root", body)
	var only: Array = body.get_meta("mark_only", [])
	var faces: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var list := root.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in list:
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			var label := String(mi.name) + " " + (mat.resource_name if mat != null else "")
			if mat != null and mat.resource_name in SKIP_MATERIALS:
				continue
			var blocked := BLOCKERS.any(func(b: String) -> bool: return label.contains(b))
			if not only.is_empty():
				blocked = blocked or mat == null or not (mat.resource_name in only)
			var a := mi.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = mi.global_transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var index: Variant = a[Mesh.ARRAY_INDEX]
			var out := faces[1 if blocked else 0]
			if index == null or (index as PackedInt32Array).is_empty():
				out.append_array(points)
			else:
				for i in (index as PackedInt32Array):
					out.append(points[i])
			faces[1 if blocked else 0] = out
	var meshes := []
	for set_faces in faces:
		var tm: TriangleMesh = null
		if not set_faces.is_empty():
			tm = TriangleMesh.new()
			tm.create_from_faces(set_faces)
		meshes.append(tm)
	body.set_meta("mark_meshes", meshes)
	return meshes

## Monta já no carregamento os triângulos de quem estiver na cena.
func _prepare() -> void:
	if not is_inside_tree():
		return
	for body: Node3D in get_tree().get_nodes_in_group(GROUP):
		_meshes_of(body)

# ---------- o desenho ----------

## As 16 marcas numa imagem só, com mipmaps (de longe não pisca): concreto na linha de cima, metal na de baixo.
## A luz vem do alto: no concreto o fundo escuro fica em cima e a concha clara embaixo; no amassado de metal a sombra
## fica em cima, dentro, e o brilho embaixo.
static func _build_atlas() -> ImageTexture:
	if _atlas != null:
		return _atlas
	var data := PackedByteArray()
	data.resize(TILES * TILE_PIXELS * 2 * TILE_PIXELS * 4)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
	noise.frequency = 1.0
	for kind in 2:
		for tile in TILES:
			noise.seed = 2312 + kind * 100 + tile
			var rng := RandomNumberGenerator.new()
			rng.seed = noise.seed
			var shape := {"noise": noise, "squash": rng.randf_range(0.82, 1.1), "hole": rng.randf_range(0.38, 0.54),
					"shell": rng.randf_range(0.52, 0.76), "slot": rng.randf_range(1.12, 1.7),
				"lean": rng.randf_range(-0.14, 0.14), "rust": kind == 1 and tile % 3 == 1,
				"chips": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.78, 0.86)}
			for y in TILE_PIXELS:
				for x in TILE_PIXELS:
					var p := Vector2((x + 0.5) / TILE_PIXELS, (y + 0.5) / TILE_PIXELS) * 2.0 - Vector2.ONE # y para baixo
					var c := _concrete_pixel(p, shape) if kind == 0 else _metal_pixel(p, shape)
					var i := ((kind * TILE_PIXELS + y) * TILES * TILE_PIXELS + tile * TILE_PIXELS + x) * 4
					data[i] = clampi(int(c.r * 255.0), 0, 255)
					data[i + 1] = clampi(int(c.g * 255.0), 0, 255)
					data[i + 2] = clampi(int(c.b * 255.0), 0, 255)
					data[i + 3] = clampi(int(c.a * 255.0), 0, 255)
	var image := Image.create_from_data(TILES * TILE_PIXELS, 2 * TILE_PIXELS, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(image)
	return _atlas

## 1 dentro, 0 fora, com 2 pontos de transição na borda.
static func _in(distance: float, radius: float) -> float:
	return clampf((radius - distance) * TILE_PIXELS / 4.0 + 0.5, 0.0, 1.0)

## Um raio irregular: o círculo amassado pelo ruído, com quinas.
static func _ragged(q: Vector2, radius: float, rough: float, noise: FastNoiseLite, layer: float, fine := 0.6) -> float:
	var d := q.normalized() if q != Vector2.ZERO else Vector2.RIGHT
	return radius * (1.0 + rough * (noise.get_noise_3d(d.x * 1.7, d.y * 1.7, layer) * 1.6 + noise.get_noise_3d(d.x * 5.0, d.y * 5.0, layer + 7.0) * fine))

## Cratera rasa no concreto: concha clara lascada, buraco escuro na parte de cima, borda irregular.
static func _concrete_pixel(p: Vector2, s: Dictionary) -> Color:
	var noise: FastNoiseLite = s["noise"]
	var grain := noise.get_noise_2d(p.x * 9.0, p.y * 9.0)
	var q := Vector2(p.x, p.y / float(s["squash"]))
	var shell_at := q - Vector2(0.0, 0.06)
	var shell_r := _ragged(shell_at, float(s["shell"]), 0.17, noise, 1.0, 0.12)
	var hole_at := q - Vector2(float(s["lean"]), -0.2)
	hole_at.y *= float(s["slot"]) # uns buracos são redondos, outros um rasgo
	var hole_r := _ragged(hole_at, float(s["hole"]), 0.2, noise, 3.0)
	var shell := _in(shell_at.length(), shell_r)
	var hole := _in(hole_at.length(), minf(hole_r, shell_r * 1.02))
	# a concha: clara embaixo, onde a luz bate, e sombreada em cima, debaixo da beirada
	var lit := smoothstep(-0.45, 0.45, shell_at.y)
	var v := lerpf(0.27, 0.5, lit) + grain * 0.05
	v -= smoothstep(shell_r - 0.13, shell_r, shell_at.length()) * (0.2 - 0.26 * lit) # a beirada: sombra em cima, quina clara embaixo
	var color := Color(v, v * 0.97, v * 0.91)
	# o fundo: quase preto, um pouco menos no pé, onde o pó claro assenta
	var deep := 0.085 + grain * 0.04 + smoothstep(0.0, hole_r, hole_at.y) * 0.07
	color = color.lerp(Color(deep * 1.2, deep, deep * 0.82), hole)
	var alpha := maxf(shell * lerpf(0.55, 0.9, lit), hole) # a concha deixa o muro aparecer um pouco
	# a beirada de baixo faz um fio de sombra no muro
	var under := _in((shell_at - Vector2(0.0, 0.055)).length(), shell_r) * (1.0 - shell) * smoothstep(0.1, 0.5, shell_at.y)
	if under > 0.0:
		color = Color(0.2, 0.19, 0.18)
		alpha = under * 0.45
	# pó e um caquinho em volta
	var chip_at: Vector2 = q - (s["chips"] as Vector2)
	var chip := _in(chip_at.length(), 0.085 + grain * 0.04)
	if chip > alpha:
		color = Color(0.13, 0.12, 0.11)
		alpha = chip * 0.9
	if alpha <= 0.0:
		color = Color(0.5, 0.49, 0.47) # a cor de fora também conta nos mipmaps
		alpha = (1.0 - smoothstep(0.6, 0.95, p.length())) * clampf(noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 1.6, 0.0, 0.45)
	return Color(color.r, color.g, color.b, alpha)

## Amassado no metal: prato cinza de metal nu, aro escuro com a quina levantada e um halo irregular de tinta queimada.
static func _metal_pixel(p: Vector2, s: Dictionary) -> Color:
	var noise: FastNoiseLite = s["noise"]
	var grain := noise.get_noise_2d(p.x * 8.0, p.y * 8.0)
	var blot := noise.get_noise_2d(p.x * 3.0 + 11.0, p.y * 3.0)
	var rust: bool = s["rust"]
	var r := p.length()
	# o halo: manchas que somem para fora (junto de outros tiros, somam) e uns respingos soltos
	var halo_r := _ragged(p, 0.78, 0.4, noise, 5.0)
	var halo := (1.0 - smoothstep(halo_r - 0.34, halo_r, r)) * clampf(0.6 + blot * 1.6, 0.0, 0.9)
	var speck := smoothstep(0.28, 0.42, noise.get_noise_2d(p.x * 6.5 + 31.0, p.y * 6.5)) * (1.0 - smoothstep(0.8, 0.97, r))
	halo = maxf(halo, speck * 0.8)
	var color := Color(0.15, 0.14, 0.14).lerp(Color(0.34, 0.34, 0.36), clampf(grain * 2.2, 0.0, 1.0)) # fuligem com pontos de metal
	if rust:
		color = color.lerp(Color(0.46, 0.22, 0.07), clampf(0.55 + blot * 2.0, 0.0, 1.0))
	var alpha := halo
	# o aro
	var rim_r := _ragged(p, 0.57, 0.11, noise, 8.0)
	var rim := _in(r, rim_r)
	var rim_color := Color(0.085, 0.08, 0.08)
	if rust:
		rim_color = rim_color.lerp(Color(0.3, 0.13, 0.045), clampf(0.4 + grain * 2.0, 0.0, 1.0))
	color = color.lerp(rim_color, rim)
	alpha = lerpf(alpha, 0.97, rim)
	# o prato: fundo em sombra em cima, metal que pega a luz embaixo
	var dish_r := _ragged(p, 0.41, 0.1, noise, 9.0)
	var dish := _in(r, dish_r)
	var v := lerpf(0.17, 0.55, smoothstep(-0.2, 0.3, p.y)) + grain * 0.12
	var pit := (p - Vector2(float(s["lean"]) * 0.6, -0.08)) * Vector2(1.0, 1.35)
	v *= 1.0 - 0.6 * (1.0 - smoothstep(0.06, 0.25, pit.length())) # o fundo do amassado, sem borda dura
	color = color.lerp(Color(v * 0.92, v * 0.98, v * 1.08), dish)
	# a quina levantada brilha em cima do aro, do lado da luz, e o prato brilha junto da borda de baixo
	var lip := clampf(1.0 - absf(r - rim_r * 0.88) / 0.07, 0.0, 1.0) * smoothstep(0.1, 0.75, -p.y / maxf(r, 0.01))
	color = color.lerp(Color(0.5, 0.52, 0.56), lip * 0.8)
	var edge := clampf(1.0 - absf(r - dish_r * 0.9) / 0.08, 0.0, 1.0) * smoothstep(0.3, 0.85, p.y / maxf(r, 0.01))
	color = color.lerp(Color(0.76, 0.79, 0.84), edge * 0.85)
	return Color(color.r, color.g, color.b, alpha)
