class_name GroundBreakShapes
extends RefCounted
## O formato da terra que se abre: as placas (Voronoi no círculo), as rachaduras e a textura delas.

const CRACK_W_START := 0.012 # meia largura no começo, em alcances
const CRACK_W_END := 0.003
const BRANCH_CHANCE := 0.6
const BUMP_SCALE := 6.0
const LIP := 3.0 # a borda de terra em volta da rachadura, em larguras dela
const RING_AT: Array[float] = [1.0, 1.45] # anéis partidos, em relação a `inner` (a borda do buraco e a das placas)

static var _distance_base := {} # tamanho -> bytes RGB com o verde = distância até o centro (igual para todo buraco)

# ---------------- placas ----------------

## Os pedaços do anel em volta do buraco (o meio vira entulho): cortes tortos, que se encaixam, e a borda de
## dentro quebrada.
static func slab_polygons(radius: float, count: int, rng: RandomNumberGenerator, hole: float) -> Array[PackedVector2Array]:
	var cuts := PackedFloat32Array() # ângulo de cada corte
	var knees := PackedVector2Array() # o meio de cada corte, fora da linha: as duas vizinhas dividem
	var inner := PackedVector2Array() # a ponta de dentro de cada corte
	var start := rng.randf() * TAU
	for i in count:
		var a := start + TAU * (i + rng.randf_range(-0.25, 0.25)) / count
		cuts.append(a)
		knees.append(Vector2.from_angle(a + rng.randf_range(-0.08, 0.08)) * (hole + radius) * 0.5)
		inner.append(Vector2.from_angle(a) * hole * rng.randf_range(0.9, 1.1))
	var out: Array[PackedVector2Array] = []
	for i in count:
		var next := (i + 1) % count
		var a0 := cuts[i]
		var a1 := cuts[next] + (TAU if next == 0 else 0.0)
		var poly := PackedVector2Array()
		for k in 5: # a borda de fora, quebrada também (um ponto fica no raio)
			poly.append(Vector2.from_angle(lerpf(a0, a1, k / 4.0)) * radius * (1.0 if k == 2 else rng.randf_range(0.9, 0.99)))
		poly.append(knees[next])
		poly.append(inner[next])
		for k in [2, 1]: # a borda de dentro, quebrada
			poly.append(Vector2.from_angle(lerpf(a0, a1, k / 3.0)) * hole * rng.randf_range(0.85, 1.2))
		poly.append(inner[i])
		poly.append(knees[i])
		out.append(poly)
	return out

static func middle(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / maxf(1.0, poly.size())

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

## As `count` principais saem do meio e vão até quase `reach`; depois vêm os galhos e os anéis partidos.
static func crack_paths(reach: float, inner: float, count: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	var mains: Array[PackedVector2Array] = []
	var branches: Array[PackedVector2Array] = []
	for i in count:
		var angle := TAU * i / count + rng.randf_range(-0.25, 0.25)
		var start := Vector2.from_angle(angle) * rng.randf_range(0.02, inner * 0.15)
		var path := _walk(start, angle, rng.randf_range(reach * 0.65, reach * 0.97), reach, 40, rng)
		mains.append(path)
		if path.size() > 3 and (i == 0 or rng.randf() < BRANCH_CHANCE):
			var k := rng.randi_range(1, path.size() - 2)
			var turn := rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
			var heading := (path[k + 1] - path[k]).angle() + turn
			branches.append(_walk(path[k], heading, reach, reach, rng.randi_range(2, 4), rng))
	mains.append_array(branches)
	for ring in RING_AT:
		var from := rng.randf() * TAU
		for k in 2:
			mains.append(_arc(inner * ring, from + PI * k, rng.randf_range(1.6, 2.7), reach, rng))
	return mains

## Linha torta que segue o rumo, até chegar a `length` do centro ou dar `steps` passos.
static func _walk(from: Vector2, angle: float, length: float, reach: float, steps: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var path := PackedVector2Array([from])
	var pos := from
	var heading := angle
	for i in steps:
		heading = lerp_angle(heading, angle, 0.4) + rng.randf_range(-0.55, 0.55)
		var step := rng.randf_range(reach * 0.06, reach * 0.11)
		var next := (pos + Vector2.from_angle(heading) * step).limit_length(reach)
		var side := Vector2.from_angle(heading + PI / 2.0) * step * rng.randf_range(-0.3, 0.3)
		path.append(((pos + next) / 2.0 + side).limit_length(reach)) # o dente do zigue-zague
		pos = next
		path.append(pos)
		if pos.length() >= length:
			break
	return path

static func _arc(radius: float, from: float, span: float, reach: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var path := PackedVector2Array()
	var steps := ceili(span / 0.22)
	for i in steps + 1:
		var a := from + span * i / steps
		path.append((Vector2.from_angle(a) * radius * rng.randf_range(0.9, 1.1)).limit_length(reach))
	return path

## [máscara, relevo]. Na máscara: R = rachadura (grossa no começo, fina na ponta), G = distância até o centro,
## B = a borda de terra revirada em volta dela.
static func crack_textures(paths: Array[PackedVector2Array], reach: float, size: int) -> Array[ImageTexture]:
	return textures_of(crack_images(paths, reach, size))

## Passa as imagens para a placa de vídeo (no jogo, na thread principal).
static func textures_of(images: Array[Image]) -> Array[ImageTexture]:
	var out: Array[ImageTexture] = [ImageTexture.create_from_image(images[0]), ImageTexture.create_from_image(images[1])]
	return out

## A parte pesada: desenha a máscara e o relevo pixel por pixel. Pode rodar numa thread.
static func crack_images(paths: Array[PackedVector2Array], reach: float, size: int) -> Array[Image]:
	var data := _base(size).duplicate()
	var scale := size / (2.0 * reach)
	for path in paths:
		var thick := minf(1.0, path.size() / 8.0) # galhos curtos são mais finos
		for k in path.size() - 1:
			var t := float(k) / maxf(1.0, path.size() - 1)
			var width := lerpf(CRACK_W_START, CRACK_W_END, t) * reach * scale * thick * (0.75 + 0.5 * fmod(k * 0.618, 1.0))
			_line(data, size, (path[k] + Vector2(reach, reach)) * scale, (path[k + 1] + Vector2(reach, reach)) * scale, maxf(width, 0.8))
	var mask := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, data)
	var relief := mask.duplicate() as Image
	relief.bump_map_to_normal_map(-BUMP_SCALE) # negativo: a rachadura é um sulco
	relief.generate_mipmaps()
	mask.generate_mipmaps()
	var out: Array[Image] = [mask, relief]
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
	var lip := width * LIP + 1.0
	var from := Vector2i((a.min(b) - Vector2.ONE * lip).floor()).maxi(0)
	var to := Vector2i((a.max(b) + Vector2.ONE * lip).ceil()).mini(size - 1)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d >= lip:
				continue
			var i := (y * size + x) * 3
			var core := int(clampf(width + 0.5 - d, 0.0, 1.0) * 255.0)
			if core > data[i]:
				data[i] = core
			var halo := int((1.0 - d / lip) * 255.0)
			if halo > data[i + 2]:
				data[i + 2] = halo
