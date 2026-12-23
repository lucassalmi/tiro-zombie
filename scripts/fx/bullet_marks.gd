class_name BulletMarks
extends Node3D
## Marcas de tiro no concreto (cratera rasa com uma concha de concreto lascado embaixo) e no metal (amassado com aro
## escuro e halo de tinta queimada). Um MultiMesh só, com número fixo de lugares: nada é criado durante o tiro, o mais
## velho é reaproveitado, e o sumiço é do shader, pela idade. Sem marca, escondido e parado.
##
## Os barris e os sacos são baixos (1 m) e o tiro do soldado sai reto a 1,35 m: passa por cima, e eles só levam marca
## de um tiro que venha mais baixo.
##
## Quem recebe marca tem o meta "mark" ("concrete" ou "metal") no corpo de colisão. A marca vai na superfície que se VÊ,
## não na caixa da colisão: um raio segue o caminho da bala contra os triângulos do desenho, guardados uma vez. Meta
## "mark_root": onde estão as malhas, se não for o próprio corpo; "mark_only": só estes materiais levam marca.

const GROUP := "marcavel"
const SLOTS := 64
const PER_FRAME := 1 # achar onde a marca cola custa perto de 1 ms: os 8 chumbos da escopeta num quadro só travariam o jogo
const MAX_WAITING := 24
const HOLD_TIME := 3.0 # s inteira
const LIFE_TIME := 5.0 # s até sumir de vez
const CONCRETE_SIZE := Vector2(0.16, 0.28) # m, do lado da marca: quase todas perto do menor
const METAL_SIZE := Vector2(0.14, 0.22)
const SIZE_BIAS := 2.0 # quanto maior, mais raras as grandes
const LIFT := 0.01 # m à frente da superfície: não briga com ela, e friso ou rachadura mais rasos que isto ficam por baixo
const FLATNESS := 0.009 # quanto a superfície pode afundar atrás do apoio (senão a marca ficaria no ar)
const EDGE := 0.36 # fração do quadrado até onde se confere o apoio (o desenho vai quase até aí)
const RINGS: Array[float] = [0.18, 0.3, EDGE] # onde se confere o apoio, além do meio, em 8 direções
const GRID := 0.055 # passo da grade que procura o que está na frente: pega até friso de 1 cm (há no painel do túnel)
const FRONT := 0.15 # nada à frente da marca até esta distância, senão uma saliência a cortaria
const BEHIND := 0.6 # o raio começa isto antes da colisão (o desenho pode passar um pouco dela)
const DEPTH := 1.2 # e vai até isto depois (a lata pode estar bem para dentro da caixa)
const DROP := Vector2(0.03, 0.4) # a marca fica um pouco abaixo da faísca, espalhada: a bala sai sempre a 1,35 m
const LOWER_TRIES: Array[float] = [0.08, 0.18, 0.3, 0.4, 0.5] # onde não há parede nessa altura, procura mais embaixo
const LOWER_JITTER := 0.35 # sorteio somado a cada uma: sem ele, numa parede baixa elas saem em fileira
const MAX_DRIFT := 0.3 # a marca fica no máximo isto longe da faísca, medido no chão
const SIDE_JITTER := 0.07
## O TriangleMesh do Godot ignora a batida quando o triângulo é miúdo e o raio é curto: os triângulos são guardados e
## conferidos nesta escala, onde isso não acontece.
const MESH_SCALE := 100.0
const BODY_REACH := 0.06 # folga para dizer em que corpo a bala bateu
const SKIP_MATERIALS: Array[String] = ["Marca"] # pintura por cima da lata: a marca passa direto
const BLOCKERS: Array[String] = ["Cloth", "Wheel", "Fungo", "Lanterna", "Farol"] # pano, pneu, fungo e vidro: sem marca
const TILES := 8 # desenhos de cada tipo
const ATLAS := "res://assets/textures/fx/marcas_de_tiro.png" # feita por tools/build_bullet_mark_atlas.gd
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const FREE := -10000.0
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))

var node: MultiMeshInstance3D
var _mm: MultiMesh
var _mat: ShaderMaterial
var _slots: Array[Dictionary] = [] # {"birth", "type", "transform"}
var _next := 0
var _waiting: Array[Array] = [] # tiros que ainda não viraram marca: [pos, normal, dir]
var _clock := 0.0
var _until := 0.0
var _last_tile := [-1, -1]

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/fx/bullet_marks.gdshader")
	_mat.set_shader_parameter("atlas", load(ATLAS))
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
	_waiting.clear()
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
	for i in mini(PER_FRAME, _waiting.size()):
		hit.callv(_waiting.pop_front())
	if _clock >= _until and _waiting.is_empty():
		clear()
		return
	_mat.set_shader_parameter("now", _clock)
	_mat.set_shader_parameter("wall_tint", WallMaterial.tint)

## Pede a marca de uma bala; ela sai num dos próximos quadros, ainda debaixo da poeira do tiro.
func ask(pos: Vector3, normal: Vector3, dir := Vector3.ZERO) -> void:
	if absf(normal.y) > 0.7:
		return
	if _waiting.size() >= MAX_WAITING:
		_waiting.pop_front()
	_waiting.append([pos, normal, dir])
	set_process(true)

## Põe já tudo o que está na fila (para testes).
func flush() -> void:
	while not _waiting.is_empty():
		hit.callv(_waiting.pop_front())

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
	var straight := -Vector3(normal.x, 0.0, normal.z).normalized()
	var heights: Array[float] = [randf_range(DROP.x, DROP.y)]
	for low in LOWER_TRIES:
		heights.append(low + randf() * LOWER_JITTER)
	var grow := pow(randf(), SIZE_BIAS)
	for drop in heights:
		var at := pos + Vector3.DOWN * drop + side * randf_range(-SIDE_JITTER, SIDE_JITTER)
		for body: Node3D in bodies:
			# pelo caminho da bala; se de viés isso levar para longe da faísca, direto para dentro da face
			if _place(body, pos, at, fly, grow) or _place(body, pos, at, straight, grow):
				return true
	return false

## Um raio de `at` na direção `fly` contra o desenho; perto da faísca, com apoio em volta e nada na frente, a marca entra
## no próximo lugar.
func _place(body: Node3D, spark: Vector3, at: Vector3, fly: Vector3, grow: float) -> bool:
	var meshes := _meshes_of(body)
	var from := at - fly * BEHIND
	var found := _cast(meshes, from, at + fly * DEPTH)
	if found.is_empty() or not found["markable"]:
		return false
	var p: Vector3 = found["position"]
	var n: Vector3 = found["normal"]
	if Vector2(p.x - spark.x, p.z - spark.z).length() > MAX_DRIFT:
		return false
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

## Há desenho atrás da marca toda e nada na frente? Sem apoio ela ficaria no ar numa beirada; com uma saliência na
## frente (grade, capô, para-choque, moldura, friso) sairia cortada em linha reta.
func _supported(meshes: Array, p: Vector3, n: Vector3, right: Vector3, up: Vector3, size: float) -> bool:
	if not _clear_at(meshes, p, n):
		return false
	for ring in RINGS:
		for k in 8:
			var off := Vector2.from_angle(k * TAU / 8.0) * ring * size
			if not _clear_at(meshes, p + right * off.x + up * off.y, n):
				return false
	# só quem tem apoio passa pela grade: são muitos raios
	var steps := int(EDGE / GRID)
	for y in range(-steps, steps + 1):
		for x in range(-steps, steps + 1):
			var off := Vector2(x, y) * GRID
			if off.length_squared() > EDGE * EDGE:
				continue
			var q := p + (right * off.x + up * off.y) * size
			if not _cast(meshes, q + n * FRONT, q + n * LIFT).is_empty():
				return false
	return true

## Neste ponto do plano da marca, a primeira coisa que se vê está logo atrás dela.
func _clear_at(meshes: Array, q: Vector3, n: Vector3) -> bool:
	var seen := _cast(meshes, q + n * FRONT, q - n * FLATNESS)
	return not seen.is_empty() and (seen["position"] - q as Vector3).dot(n) <= LIFT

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
		var h: Dictionary = (meshes[i] as TriangleMesh).intersect_segment(from * MESH_SCALE, to * MESH_SCALE)
		if h.is_empty():
			continue
		var at: Vector3 = h["position"] / MESH_SCALE
		var d := from.distance_squared_to(at)
		if d < near:
			near = d
			var n: Vector3 = (h["normal"] as Vector3).normalized()
			if n.dot(to - from) > 0.0:
				n = -n
			best = {"position": at, "normal": n, "markable": i == 0}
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
			var grown := Transform3D(Basis.from_scale(Vector3.ONE * MESH_SCALE)) * mi.global_transform
			var points: PackedVector3Array = grown * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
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
