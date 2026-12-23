extends SceneTree
# Gera a imagem das marcas de tiro (BulletMarks.ATLAS). Montar na abertura do jogo custava uns 3 s; por isso ela fica
# guardada. Mudou o desenho aqui, rode de novo e depois importe:
#   godot --headless --path . -s res://tools/build_bullet_mark_atlas.gd
#   godot --headless --path . --import

const TILE_PIXELS := 128

func _initialize() -> void:
	var error := build().save_png(BulletMarks.ATLAS)
	print("salvo ", BulletMarks.ATLAS, " (", error_string(error), ")")
	quit(0 if error == OK else 1)

## As 16 marcas numa imagem só: concreto na linha de cima, metal na de baixo. A luz vem do alto: no concreto o fundo
## escuro fica em cima e a concha clara embaixo; no amassado de metal a sombra fica em cima, dentro, e o brilho embaixo.
static func build() -> Image:
	var tiles := BulletMarks.TILES
	var data := PackedByteArray()
	data.resize(tiles * TILE_PIXELS * 2 * TILE_PIXELS * 4)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
	noise.frequency = 1.0
	for kind in 2:
		for tile in tiles:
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
					var i := ((kind * TILE_PIXELS + y) * tiles * TILE_PIXELS + tile * TILE_PIXELS + x) * 4
					data[i] = clampi(int(c.r * 255.0), 0, 255)
					data[i + 1] = clampi(int(c.g * 255.0), 0, 255)
					data[i + 2] = clampi(int(c.b * 255.0), 0, 255)
					data[i + 3] = clampi(int(c.a * 255.0), 0, 255)
	return Image.create_from_data(tiles * TILE_PIXELS, 2 * TILE_PIXELS, false, Image.FORMAT_RGBA8, data)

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
