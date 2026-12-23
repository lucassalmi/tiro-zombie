extends SceneTree
# Gera a imagem das manchas de sangue (BloodPools.ATLAS). Montar na abertura do jogo custava mais de 1 s; por isso ela
# fica guardada. Mudou o desenho aqui, rode de novo e depois importe:
#   godot --headless --path . -s res://tools/build_blood_atlas.gd
#   godot --headless --path . --import

func _initialize() -> void:
	var error := build().save_png(BloodPools.ATLAS)
	print("salvo ", BloodPools.ATLAS, " (", error_string(error), ")")
	quit(0 if error == OK else 1)

## Os desenhos numa imagem só: respingos na fileira de cima, poças na de baixo.
static func build() -> Image:
	var cell := BloodPools.CELL
	var tiles := BloodPools.TILES
	var atlas := Image.create_empty(cell * tiles, cell * 2, false, Image.FORMAT_RGB8)
	for i in tiles * 2:
		atlas.blit_rect(_draw(i), Rect2i(0, 0, cell, cell), Vector2i(i % tiles, i / tiles) * cell)
	return atlas

## Um desenho: r = altura (o meio enche primeiro, as pontas por último), g e b = para que lado ela sobe.
static func _draw(index: int) -> Image:
	const CELL := BloodPools.CELL
	const TILES := BloodPools.TILES
	const EDGE := BloodPools.EDGE
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301 + index * 131
	var noise := FastNoiseLite.new()
	noise.seed = 40 + index
	noise.frequency = 1.0
	noise.fractal_octaves = 2
	var height := PackedFloat32Array()
	height.resize(CELL * CELL)
	# as contas são no quadrado de -1 a 1
	if index < TILES: # respingo: um miolo e gotas jogadas para +X, esticadas para longe
		_blob(height, noise, Vector2(-0.12, 0.0), Vector2(0.34, 0.29), 0.0, 1.0, 0.45)
		for i in 5:
			var at := Vector2(-0.12, 0.0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.18, 0.32)
			_blob(height, noise, at, Vector2.ONE * rng.randf_range(0.09, 0.17), 0.0, rng.randf_range(0.7, 0.9), 0.5)
		for i in 34:
			var angle := rng.randfn(0.0, 0.75) if i < 24 else rng.randf() * TAU
			var far := rng.randf_range(0.32, 0.9)
			var radius := 0.018 + 0.06 * pow(rng.randf(), 2.0) * (1.0 - far * 0.6)
			var at := Vector2(-0.12, 0.0) + Vector2.from_angle(angle) * far
			_blob(height, noise, at, Vector2(radius * rng.randf_range(1.2, 2.6), radius), angle, rng.randf_range(0.6, 0.95), 0.2)
	else: # poça: um miolo, línguas que avançam desiguais e poucos pingos em volta
		_blob(height, noise, Vector2.ZERO, Vector2(0.58, 0.5), rng.randf() * TAU, 1.0, 0.35)
		var turn := rng.randf() * TAU
		for i in 7:
			var angle := turn + i * TAU / 7.0 + rng.randf_range(-0.35, 0.35)
			var at := Vector2.from_angle(angle) * rng.randf_range(0.3, 0.52)
			_blob(height, noise, at, Vector2(rng.randf_range(0.22, 0.36), rng.randf_range(0.14, 0.24)), angle, rng.randf_range(0.55, 0.85), 0.35)
		for i in 9:
			var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.72, 0.9)
			_blob(height, noise, at, Vector2.ONE * rng.randf_range(0.02, 0.05), 0.0, rng.randf_range(0.45, 0.7), 0.2)
	for y in CELL:
		for x in CELL:
			var p := Vector2(x + 0.5, y + 0.5) / CELL * 2.0 - Vector2.ONE
			height[y * CELL + x] *= 1.0 - smoothstep(0.9, 0.98, maxf(absf(p.x), absf(p.y))) # nada encosta na borda
	var bytes := PackedByteArray()
	bytes.resize(CELL * CELL * 3)
	for y in CELL:
		for x in CELL:
			var i := y * CELL + x
			var slope := Vector2(
				height[y * CELL + mini(x + 3, CELL - 1)] - height[y * CELL + maxi(x - 3, 0)],
				height[mini(y + 3, CELL - 1) * CELL + x] - height[maxi(y - 3, 0) * CELL + x]).limit_length(0.08) / 0.08
			bytes[i * 3] = int(height[i] * 255.0)
			bytes[i * 3 + 1] = int((slope.x * 0.5 + 0.5) * 255.0)
			bytes[i * 3 + 2] = int((slope.y * 0.5 + 0.5) * 255.0)
	return Image.create_from_data(CELL, CELL, false, Image.FORMAT_RGB8, bytes)

## Uma mancha oval de beirada irregular: `peak` de altura no meio, EDGE na beirada e caindo a zero logo depois.
static func _blob(height: PackedFloat32Array, noise: FastNoiseLite, at: Vector2, radius: Vector2, angle: float, peak: float, rough: float) -> void:
	const CELL := BloodPools.CELL
	const EDGE := BloodPools.EDGE
	var reach := maxf(radius.x, radius.y) * (1.6 + rough)
	var lo := Vector2i(((at - Vector2.ONE * reach + Vector2.ONE) * CELL / 2.0).floor()).clampi(0, CELL - 1)
	var hi := Vector2i(((at + Vector2.ONE * reach + Vector2.ONE) * CELL / 2.0).ceil()).clampi(0, CELL - 1)
	var back := Vector2.from_angle(-angle)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x + 0.5, y + 0.5) / CELL * 2.0 - Vector2.ONE - at
			var d := Vector2(p.x * back.x - p.y * back.y, p.x * back.y + p.y * back.x) / radius
			var far := d.length() + (noise.get_noise_2d(x * 0.045, y * 0.045) * 0.7 + noise.get_noise_2d(x * 0.15, y * 0.15) * 0.25) * rough
			var value := minf(EDGE + (peak - EDGE) * (1.0 - far), peak)
			var i := y * CELL + x
			if value > height[i]:
				height[i] = value
