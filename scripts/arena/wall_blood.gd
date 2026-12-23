class_name WallBlood
extends RefCounted
## Sangue seco no topo do muro, como se alguém tivesse tentado pular a cerca: poucas manchas, que dobram a quina e
## escorrem um pouco pela face de dentro. Os desenhos são feitos aqui (um atlas), e todas as manchas são uma malha só:
## uma chamada de desenho, sem sombra e sem colisão.
## Na face de dentro, alguns fios escorridos ainda molhados (`build_drips`): a segunda e última chamada de desenho.

const NODE_NAME := "WallBlood"
const DRIPS_NAME := "WallDrips"
const DRIPS_SHADER := "res://scripts/arena/wall_drips.gdshader"
const DRIP_FROM := 0.44 # só os fios do desenho com pelo menos isto de comprimento continuam molhados...
const DRIP_STRETCH := 1.5 # ...e descem mais que ele
const DRIP_REACH := Vector2(0.6, 1.25) # m, do mais curto ao mais comprido (o muro tem 1,4)
const DRIP_LIFT := 0.006 # à frente do sangue seco
const DRIP_CELL := Vector2i(48, 256)
const DRIP_SHAPES := 4
const SHADER := "res://scripts/arena/wall_blood.gdshader"
const CELL_WIDTH := 2.0 # metros que um desenho do atlas cobre ao longo do muro
const CELL_HEIGHT := 1.75 # e através: 0,8 do topo (de fora para dentro) mais a face de dentro, para baixo
const CORNER := ArenaLayout.WALL_THICKNESS # a quina, contada a partir da beirada de fora do topo
const PPM := 128 # pontos do atlas por metro
const COLUMNS := 4
const ROWS := 2
const LIFT := 0.004 # o quanto a malha fica acima do concreto

## Onde ficam: [metros ao longo do muro (0 = o meio), desenho, tamanho, espelhado]. "Ao longo" cresce para a direita
## de quem olha o muro de dentro da arena. Os muros são, na ordem: norte, sul, oeste e leste.
const SPOTS: Array = [
	[ # norte (o da montagem)
		[-23.6, 4, 1.16, false], [-17.0, 0, 1.22, false], [-12.9, 2, 1.22, false], [-10.6, 1, 1.16, false],
		[-7.0, 3, 1.22, false], [-3.2, 5, 1.28, false], [4.6, 6, 1.10, true], [11.9, 0, 0.98, true],
		[16.0, 7, 1.22, false], [23.4, 1, 1.04, true],
	],
	[ # sul
		[-24.1, 3, 1.10, true], [-18.0, 6, 1.22, false], [-13.4, 1, 1.28, true], [-6.2, 5, 1.04, true],
		[5.3, 2, 1.10, true], [9.2, 4, 1.22, true], [16.7, 0, 1.10, false], [22.0, 7, 1.04, true],
	],
	[ # oeste
		[-22.5, 5, 1.16, false], [-16.8, 2, 1.04, true], [-9.9, 0, 1.28, true], [-6.3, 6, 0.98, false],
		[8.4, 1, 1.22, false], [13.1, 3, 1.10, false], [21.7, 4, 1.28, false],
	],
	[ # leste
		[-21.0, 7, 1.22, true], [-13.6, 4, 1.04, true], [-9.0, 3, 1.28, true], [-1.3, 2, 1.22, false],
		[10.2, 5, 1.10, false], [17.5, 1, 1.10, true], [24.0, 6, 1.22, true],
	],
]

## Para onde a face de dentro de cada muro olha (na mesma ordem de SPOTS).
const INWARD: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]

static var _atlas: ImageTexture # feito uma vez só: sobrevive a recarregar a cena
static var _drips_atlas: ImageTexture

static func build() -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for side in SPOTS.size():
		var inward := INWARD[side]
		var right := Vector3.UP.cross(inward)
		for spot: Array in SPOTS[side]:
			var cell := Vector2(int(spot[1]) % COLUMNS, int(spot[1]) / COLUMNS)
			var size: float = spot[2]
			# três fileiras de pontos: beirada de fora, quina e pé dos fios (a quina é a mesma para o topo e a face)
			var drop := (CELL_HEIGHT - CORNER) * size
			var rows := [ # [recuo para dentro, altura, v no desenho em metros]
				[-CORNER, ArenaLayout.WALL_HEIGHT + LIFT, 0.0],
				[LIFT, ArenaLayout.WALL_HEIGHT + LIFT, CORNER],
				[LIFT, ArenaLayout.WALL_HEIGHT - drop, CELL_HEIGHT],
			]
			var first := vertices.size()
			for row: Array in rows:
				for end in 2:
					var along: float = spot[0] + (end - 0.5) * CELL_WIDTH * size
					vertices.append(-inward * ArenaLayout.HALF_SIZE + right * along + inward * float(row[0]) + Vector3.UP * float(row[1]))
					var u: float = 1.0 - end if spot[3] else float(end)
					uvs.append((cell + Vector2(u, float(row[2]) / CELL_HEIGHT)) / Vector2(COLUMNS, ROWS))
			for i in [0, 2]:
				indices.append_array([first + i, first + i + 1, first + i + 3, first + i, first + i + 3, first + i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load(SHADER)
	material.set_shader_parameter("atlas", _atlas_texture())
	material.render_priority = -3 # antes dos fios molhados e das marcas de tiro: o furo é mais novo que o sangue
	var blood := MeshInstance3D.new()
	blood.name = NODE_NAME
	blood.mesh = mesh
	blood.material_override = material
	blood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return blood

# ---------------- os fios molhados ----------------

static func build_drips() -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var shape := 0
	for side in SPOTS.size():
		var inward := INWARD[side]
		var right := Vector3.UP.cross(inward)
		for spot: Array in SPOTS[side]:
			var size: float = spot[2]
			for d: Array in DRAWINGS[int(spot[1])]["drips"]:
				if d[2] < DRIP_FROM:
					continue
				var along: float = spot[0] + float(d[0]) * size * (-1.0 if spot[3] else 1.0)
				var long := clampf(float(d[2]) * DRIP_STRETCH * size, DRIP_REACH.x, DRIP_REACH.y)
				var wide: float = maxf(float(d[3]) * size * 3.8, 0.08)
				var first := vertices.size()
				for row in 2:
					for end in 2:
						vertices.append(-inward * (ArenaLayout.HALF_SIZE - DRIP_LIFT) + right * (along + (end - 0.5) * wide)
								+ Vector3.UP * (ArenaLayout.WALL_HEIGHT - long * row))
						normals.append(inward)
						uvs.append(Vector2((shape % DRIP_SHAPES + end) / float(DRIP_SHAPES), row))
				indices.append_array([first, first + 1, first + 3, first, first + 3, first + 2])
				shape += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load(DRIPS_SHADER)
	material.set_shader_parameter("atlas", _drips_texture())
	material.set_shader_parameter("shine_tight", 14.0)
	material.set_shader_parameter("shine_power", 0.45)
	material.render_priority = -2
	var drips := MeshInstance3D.new()
	drips.name = DRIPS_NAME
	drips.mesh = mesh
	drips.material_override = material
	drips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drips

## r = onde há sangue, g e b = a curva do fio (para os lados e para baixo). O fio treme um pouco, afina e junta uma
## gota na ponta.
static func _drips_texture() -> ImageTexture:
	if _drips_atlas != null:
		return _drips_atlas
	var atlas := Image.create_empty(DRIP_CELL.x * DRIP_SHAPES, DRIP_CELL.y, false, Image.FORMAT_RGB8)
	atlas.fill(Color(0.0, 0.5, 0.5))
	var noise := FastNoiseLite.new()
	noise.seed = 812
	noise.frequency = 1.0
	for shape in DRIP_SHAPES:
		for y in DRIP_CELL.y:
			var v := (y + 0.5) / DRIP_CELL.y
			var centre := 0.5 + noise.get_noise_2d(v * 6.0, shape * 17.0) * 0.16
			var half := 0.17 * (1.0 - 0.4 * v) * (1.0 + noise.get_noise_2d(v * 19.0, shape * 31.0) * 0.45)
			# a gota na ponta: um oval que passa da largura do fio
			var bead := Vector2(0.0, (v - 0.945) / 0.045)
			for x in DRIP_CELL.x:
				var u := (x + 0.5) / DRIP_CELL.x
				var off := Vector2((u - centre) / half, 0.0) if v < 0.945 else Vector2(1e3, 0.0)
				bead.x = (u - centre) / 0.27
				if bead.length() < off.length():
					off = bead
				var cover := clampf((1.0 - off.length()) * 2.5 + 0.5, 0.0, 1.0)
				if cover <= 0.0:
					continue
				var curve := off.limit_length(1.0)
				atlas.set_pixel(shape * DRIP_CELL.x + x, y, Color(cover, curve.x * 0.5 + 0.5, curve.y * 0.5 + 0.5))
	atlas.generate_mipmaps()
	_drips_atlas = ImageTexture.create_from_image(atlas)
	return _drips_atlas

# ---------------- os desenhos ----------------

## Cada desenho, em metros (x de -1 a 1 ao longo do muro; y de 0, a beirada de fora, até 1,75; a quina em 0,8):
## "pools" são poças [x, y, raio x, raio y, grossura], "drips" são fios [x, y de onde sai, comprimento, largura] e
## "sprays" são respingos [x, y, raio x, raio y, quantos].
const DRAWINGS: Array = [
	{ # 0: poça grande em cima, transbordando pela quina
		"pools": [[-0.12, 0.50, 0.42, 0.27, 1.0], [0.22, 0.62, 0.30, 0.22, 0.85], [-0.38, 0.66, 0.20, 0.17, 0.6], [0.05, 0.82, 0.24, 0.10, 0.9]],
		"drips": [[-0.10, 0.80, 0.46, 0.030], [0.06, 0.82, 0.66, 0.022], [0.20, 0.78, 0.30, 0.034], [-0.34, 0.76, 0.20, 0.022], [-0.02, 0.84, 0.30, 0.014]],
		"sprays": [[0.0, 0.52, 0.85, 0.42, 70], [0.05, 0.98, 0.42, 0.20, 18]],
	},
	{ # 1: agarrou na beirada e escorreu
		"pools": [[0.0, 0.78, 0.36, 0.15, 1.0], [-0.16, 0.66, 0.22, 0.17, 0.8], [0.26, 0.82, 0.20, 0.09, 0.8], [0.02, 0.92, 0.18, 0.10, 0.7]],
		"drips": [[-0.18, 0.84, 0.54, 0.026], [-0.06, 0.90, 0.76, 0.032], [0.07, 0.92, 0.48, 0.020], [0.17, 0.86, 0.70, 0.018], [0.30, 0.84, 0.26, 0.026], [-0.28, 0.82, 0.28, 0.014]],
		"sprays": [[0.0, 0.62, 0.66, 0.40, 45], [0.0, 1.06, 0.46, 0.26, 24]],
	},
	{ # 2: arrastado comprido ao longo do topo
		"pools": [[-0.52, 0.66, 0.22, 0.12, 0.55], [-0.24, 0.68, 0.28, 0.14, 0.8], [0.08, 0.72, 0.30, 0.12, 0.9], [0.38, 0.75, 0.24, 0.10, 0.6], [0.62, 0.76, 0.16, 0.06, 0.45]],
		"drips": [[0.10, 0.80, 0.24, 0.022], [0.33, 0.80, 0.16, 0.018], [-0.30, 0.80, 0.13, 0.016]],
		"sprays": [[0.0, 0.62, 0.92, 0.32, 55]],
	},
	{ # 3: mancha média com dois fios
		"pools": [[0.05, 0.62, 0.27, 0.21, 0.95], [-0.14, 0.76, 0.17, 0.11, 0.8], [0.22, 0.46, 0.14, 0.12, 0.6]],
		"drips": [[-0.12, 0.82, 0.54, 0.026], [0.07, 0.79, 0.34, 0.020]],
		"sprays": [[0.0, 0.56, 0.62, 0.40, 40], [-0.05, 0.96, 0.26, 0.16, 9]],
	},
	{ # 4: quase só respingos e uma marca de mão escorregando
		"pools": [[-0.20, 0.52, 0.13, 0.12, 0.8], [-0.26, 0.70, 0.045, 0.15, 0.7], [-0.17, 0.72, 0.045, 0.17, 0.75], [-0.08, 0.70, 0.04, 0.14, 0.65], [0.01, 0.65, 0.035, 0.10, 0.55], [0.34, 0.66, 0.12, 0.09, 0.7]],
		"drips": [[-0.17, 0.86, 0.15, 0.018]],
		"sprays": [[0.10, 0.55, 0.75, 0.40, 75]],
	},
	{ # 5: duas poças, uma atrás da outra
		"pools": [[-0.40, 0.56, 0.26, 0.19, 0.9], [-0.30, 0.74, 0.18, 0.12, 0.75], [0.34, 0.70, 0.30, 0.16, 1.0], [0.46, 0.80, 0.17, 0.09, 0.8]],
		"drips": [[0.30, 0.82, 0.36, 0.030], [0.47, 0.83, 0.18, 0.022], [-0.34, 0.82, 0.12, 0.020]],
		"sprays": [[-0.1, 0.58, 0.85, 0.36, 55], [0.34, 0.98, 0.26, 0.16, 10]],
	},
	{ # 6: esguicho na diagonal
		"pools": [[-0.28, 0.40, 0.24, 0.17, 0.85], [-0.04, 0.54, 0.20, 0.13, 0.7], [0.18, 0.68, 0.17, 0.11, 0.75], [0.34, 0.80, 0.13, 0.09, 0.8]],
		"drips": [[0.34, 0.83, 0.30, 0.022], [0.41, 0.80, 0.16, 0.018]],
		"sprays": [[0.05, 0.58, 0.70, 0.42, 65], [0.45, 0.95, 0.30, 0.20, 12]],
	},
	{ # 7: poça curta e um fio comprido
		"pools": [[0.0, 0.66, 0.30, 0.19, 1.0], [-0.20, 0.54, 0.15, 0.13, 0.7], [0.14, 0.80, 0.14, 0.09, 0.85]],
		"drips": [[0.10, 0.82, 0.80, 0.028], [-0.06, 0.82, 0.26, 0.024], [0.0, 0.82, 0.44, 0.014]],
		"sprays": [[0.0, 0.62, 0.55, 0.36, 30]],
	},
]

static func _atlas_texture() -> ImageTexture:
	if _atlas != null:
		return _atlas
	var cell := Vector2i(roundi(CELL_WIDTH * PPM), roundi(CELL_HEIGHT * PPM))
	var atlas := Image.create_empty(cell.x * COLUMNS, cell.y * ROWS, false, Image.FORMAT_RG8)
	for i in DRAWINGS.size():
		atlas.blit_rect(_draw(i, cell), Rect2i(Vector2i.ZERO, cell), Vector2i(i % COLUMNS, i / COLUMNS) * cell)
	atlas.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(atlas)
	return _atlas

static func _draw(index: int, cell: Vector2i) -> Image:
	var data := PackedByteArray()
	data.resize(cell.x * cell.y * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2312 + index * 97
	var noise := FastNoiseLite.new()
	noise.seed = 77 + index
	noise.frequency = 1.0
	noise.fractal_octaves = 3
	var drawing: Dictionary = DRAWINGS[index]
	for p: Array in drawing["pools"]:
		_blob(data, cell, noise, Vector2(p[0], p[1]), Vector2(p[2], p[3]), 0.0, p[4], 0.85)
	for s: Array in drawing["sprays"]:
		for i in int(s[4]):
			var angle := rng.randf() * TAU
			var far := pow(rng.randf(), 0.8)
			var at := Vector2(s[0] + cos(angle) * far * s[2], s[1] + sin(angle) * far * s[3])
			var radius := 0.011 + 0.045 * pow(rng.randf(), 2.5) * (1.2 - far)
			# a gota alonga para longe de onde saiu
			var away := (at - Vector2(s[0], s[1])).angle()
			_blob(data, cell, noise, at, Vector2(radius * rng.randf_range(1.0, 2.2), radius), away, rng.randf_range(0.55, 0.95), 0.3)
	for d: Array in drawing["drips"]:
		var x: float = d[0]
		var y: float = d[1] - 0.06
		var end: float = d[1] + d[2]
		var width: float = d[3] * 0.85
		while y < end:
			var done := clampf((y - d[1]) / d[2], 0.0, 1.0)
			x += noise.get_noise_2d(y * 9.0, d[0] * 31.0) * 0.006
			_blob(data, cell, noise, Vector2(x, y), Vector2(width * (1.0 - 0.45 * done), 0.022), 0.0, 0.9 - 0.3 * done, 0.15)
			y += 0.012
		_blob(data, cell, noise, Vector2(x, end), Vector2(width * 0.85, width * 1.3), 0.0, 0.85, 0.1) # a gota na ponta
	return Image.create_from_data(cell.x, cell.y, false, Image.FORMAT_RG8, data)

## Uma mancha oval de beirada irregular. "thick" é o quanto é grossa no meio; "rough", o quanto a beirada foge do oval.
static func _blob(data: PackedByteArray, cell: Vector2i, noise: FastNoiseLite, at: Vector2, radius: Vector2, angle: float, thick: float, rough: float) -> void:
	var reach := maxf(radius.x, radius.y) * (1.0 + rough * 0.7) + 2.0 / PPM
	var centre := Vector2((at.x + CELL_WIDTH / 2.0) * PPM, at.y * PPM)
	var half := reach * PPM
	var soft := 1.0 / (minf(radius.x, radius.y) * PPM) # um ponto do atlas de beirada macia
	var turn := Vector2(cos(angle), sin(angle))
	for py in range(maxi(int(centre.y - half), 2), mini(int(centre.y + half) + 1, cell.y - 2)):
		for px in range(maxi(int(centre.x - half), 2), mini(int(centre.x + half) + 1, cell.x - 2)):
			var m := Vector2((px - centre.x) / PPM, (py - centre.y) / PPM)
			var d := Vector2(m.dot(turn) / radius.x, m.dot(turn.orthogonal()) / radius.y).length()
			d += noise.get_noise_2d(px * 0.085, py * 0.085) * rough * 0.9 + noise.get_noise_2d(px * 0.27, py * 0.27) * rough * 0.45
			var cover := clampf((1.0 - d) / soft * 0.5 + 0.5, 0.0, 1.0)
			if cover <= 0.0:
				continue
			# seco: o miolo grosso escuro, a beirada da poça mais marcada que o ralo de dentro, falhas pelo grão
			var grain := noise.get_noise_2d(px * 0.06 + 40.0, py * 0.06) + noise.get_noise_2d(px * 0.21, py * 0.21 + 70.0) * 0.6
			var rim := smoothstep(0.55, 0.85, d) * 0.25
			var strength := cover * clampf(thick * 0.92 + rim + grain * 0.32, 0.2, 1.0)
			var deep := clampf((1.0 - d) * 1.1 * thick + grain * 0.5 + rim, 0.0, 1.0)
			var i := (py * cell.x + px) * 2
			data[i] = maxi(data[i], int(strength * 255.0))
			data[i + 1] = maxi(data[i + 1], int(deep * 255.0))
