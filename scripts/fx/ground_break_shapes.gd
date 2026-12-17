class_name GroundBreakShapes
extends RefCounted
## O formato da terra que se abre: as placas (Voronoi no círculo), as rachaduras e a textura delas.

const CIRCLE_SIDES := 32
const SEED_GAP := 0.5 # distância mínima entre os sorteios, em raios (placas de tamanhos parecidos)
const MIN_SLAB_AREA := 0.05 # m²
const TRIES := 30
const CRACK_W_START := 0.016 # meia largura no começo, em alcances
const CRACK_W_END := 0.003
const BRANCH_CHANCE := 0.6
const BUMP_SCALE := 6.0

static var _distance_base := {} # tamanho -> bytes RGB com o verde = distância até o centro (igual para todo buraco)

# ---------------- placas ----------------

static func slab_polygons(radius: float, count: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	var circle := _circle(radius)
	var cells: Array[PackedVector2Array] = []
	for attempt in TRIES:
		cells = _voronoi(circle, _seeds(radius, count, rng), radius)
		if cells.size() == count:
			break
	return cells

static func area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(sum) / 2.0

static func middle(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / maxf(1.0, poly.size())

static func _circle(radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in CIRCLE_SIDES:
		out.append(Vector2.from_angle(TAU * i / CIRCLE_SIDES) * radius)
	return out

static func _seeds(radius: float, count: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var guard := 0
	while out.size() < count and guard < 2000:
		guard += 1
		var p := Vector2.from_angle(rng.randf() * TAU) * radius * 0.9 * sqrt(rng.randf())
		var clear := true
		for q in out:
			clear = clear and p.distance_to(q) >= radius * SEED_GAP
		if clear or guard > 1000:
			out.append(p)
	return out

## Cada placa é a parte do círculo mais perto do seu sorteio. Devolve menos placas se alguma sair pequena demais.
static func _voronoi(circle: PackedVector2Array, seeds: PackedVector2Array, radius: float) -> Array[PackedVector2Array]:
	var cells: Array[PackedVector2Array] = []
	for i in seeds.size():
		var cell := circle
		for j in seeds.size():
			if i == j or cell.is_empty():
				continue
			var parts := Geometry2D.intersect_polygons(cell, _half_plane(seeds[i], seeds[j], radius * 4.0))
			cell = parts[0] if not parts.is_empty() else PackedVector2Array()
		if cell.size() >= 3 and area(cell) >= MIN_SLAB_AREA:
			cells.append(cell)
	return cells

## O lado mais perto de `a` do que de `b`, como um retângulo bem grande.
static func _half_plane(a: Vector2, b: Vector2, big: float) -> PackedVector2Array:
	var mid := (a + b) / 2.0
	var n := (b - a).normalized()
	var t := n.orthogonal() * big
	return PackedVector2Array([mid + t, mid - t, mid - t - n * big, mid + t - n * big])

## Placa 3D centrada no meio dela. UV2 = de onde saiu no mundo, para levar o desenho do chão junto.
static func slab_mesh(poly: PackedVector2Array, center: Vector3, thickness: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := middle(poly)
	var origin := Vector2(center.x, center.z)
	var half := thickness / 2.0
	var at := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x - mid.x, y, p.y - mid.y)
	var tris := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tris.size(), 3):
		var a := poly[tris[k]]
		var b := poly[tris[k + 1]]
		var c := poly[tris[k + 2]]
		var uvs := [origin + a, origin + b, origin + c]
		_face(st, [at.call(a, half), at.call(b, half), at.call(c, half)], uvs, Vector3.UP)
		_face(st, [at.call(a, -half), at.call(b, -half), at.call(c, -half)], uvs, Vector3.DOWN) # tombada, o avesso aparece
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var out := (q - p).orthogonal().normalized()
		if out.dot((p + q) / 2.0 - mid) < 0.0:
			out = -out
		var normal := Vector3(out.x, 0.0, out.y)
		_face(st, [at.call(p, half), at.call(q, half), at.call(q, -half)], [origin + p, origin + q, origin + q], normal)
		_face(st, [at.call(p, half), at.call(q, -half), at.call(p, -half)], [origin + p, origin + q, origin + p], normal)
	return st.commit()

## Um triângulo virado para `normal` (no Godot a frente é a ordem horária).
static func _face(st: SurfaceTool, pts: Array, uvs: Array, normal: Vector3) -> void:
	var order := [0, 1, 2]
	if ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).dot(normal) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_normal(normal)
		st.set_uv2(uvs[i])
		st.add_vertex(pts[i])

# ---------------- rachaduras ----------------

## As `count` principais saem de dentro de `inner` e vão até quase `reach`; os galhos vêm depois na lista.
static func crack_paths(reach: float, inner: float, count: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	var mains: Array[PackedVector2Array] = []
	var branches: Array[PackedVector2Array] = []
	for i in count:
		var angle := TAU * i / count + rng.randf_range(-0.25, 0.25)
		var start := Vector2.from_angle(angle) * rng.randf_range(0.05, inner * 0.8)
		var path := _walk(start, angle, rng.randf_range(reach * 0.65, reach * 0.97), reach, 40, rng)
		mains.append(path)
		if path.size() > 3 and (i == 0 or rng.randf() < BRANCH_CHANCE):
			var k := rng.randi_range(1, path.size() - 2)
			var turn := rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
			var heading := (path[k + 1] - path[k]).angle() + turn
			branches.append(_walk(path[k], heading, reach, reach, rng.randi_range(2, 4), rng))
	mains.append_array(branches)
	return mains

## Linha torta que segue o rumo, até chegar a `length` do centro ou dar `steps` passos.
static func _walk(from: Vector2, angle: float, length: float, reach: float, steps: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var path := PackedVector2Array([from])
	var pos := from
	var heading := angle
	for i in steps:
		heading = lerp_angle(heading, angle, 0.4) + rng.randf_range(-0.55, 0.55)
		pos += Vector2.from_angle(heading) * rng.randf_range(reach * 0.06, reach * 0.12)
		pos = pos.limit_length(reach)
		path.append(pos)
		if pos.length() >= length:
			break
	return path

## [máscara, relevo]. Na máscara: R = rachadura (grossa no começo, fina na ponta), G = distância até o centro.
static func crack_textures(paths: Array[PackedVector2Array], reach: float, size: int) -> Array[ImageTexture]:
	var data := _base(size).duplicate()
	var scale := size / (2.0 * reach)
	for path in paths:
		var thick := minf(1.0, path.size() / 8.0) # galhos curtos são mais finos
		for k in path.size() - 1:
			var t := float(k) / maxf(1.0, path.size() - 1)
			var width := lerpf(CRACK_W_START, CRACK_W_END, t) * reach * scale * thick
			_line(data, size, (path[k] + Vector2(reach, reach)) * scale, (path[k + 1] + Vector2(reach, reach)) * scale, maxf(width, 0.8))
	var mask := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, data)
	var relief := mask.duplicate() as Image
	relief.bump_map_to_normal_map(-BUMP_SCALE) # negativo: a rachadura é um sulco
	relief.generate_mipmaps()
	mask.generate_mipmaps()
	var out: Array[ImageTexture] = [ImageTexture.create_from_image(mask), ImageTexture.create_from_image(relief)]
	return out

static func _base(size: int) -> PackedByteArray:
	if not _distance_base.has(size):
		var data := PackedByteArray()
		data.resize(size * size * 3)
		var half := size / 2.0
		for y in size:
			for x in size:
				var d := Vector2((x + 0.5 - half) / half, (y + 0.5 - half) / half).length()
				data[(y * size + x) * 3 + 1] = int(minf(1.0, d) * 255.0)
		_distance_base[size] = data
	return _distance_base[size]

static func _line(data: PackedByteArray, size: int, a: Vector2, b: Vector2, width: float) -> void:
	var from := Vector2i((a.min(b) - Vector2.ONE * (width + 1.0)).floor()).maxi(0)
	var to := Vector2i((a.max(b) + Vector2.ONE * (width + 1.0)).ceil()).mini(size - 1)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			var v := int(clampf(width + 0.5 - d, 0.0, 1.0) * 255.0)
			var i := (y * size + x) * 3
			if v > data[i]:
				data[i] = v
