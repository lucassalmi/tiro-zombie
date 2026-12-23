class_name WallMaterial
extends RefCounted
## O material dos quatro muros: concreto velho (wall.gdshader) com o desgaste feito de um ruído gerado aqui.

const SHADER := "res://scripts/arena/wall.gdshader"
const TEX := "res://assets/textures/wall/"
const TILE_METERS := 4.5 # uma repetição do concreto
const NOISE_SIZE := 256
const NOISE_CELLS := 5.0 # quantos "caroços" cabem numa repetição do ruído
# A cor média do muro sem a hora do dia: a textura com a exposure e a saturation do shader, vezes WEAR, o quanto o
# desgaste escurece em média (test_wall_impact confere)
const MEAN := Color(0.424, 0.423, 0.421)
const WEAR := 0.9

static var _wear: ImageTexture # feito uma vez só: sobrevive a recarregar a cena
static var tint := Color.WHITE # a hora do dia que está no muro (o Fx pinta com ela o que sai dele)

static func build() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("color_tex", load(TEX + "color.jpg"))
	m.set_shader_parameter("normal_tex", load(TEX + "normal.jpg")) # formato OpenGL (o do Godot)
	m.set_shader_parameter("wear_tex", _wear_texture())
	m.set_shader_parameter("tile_meters", TILE_METERS)
	m.set_shader_parameter("wall_height", ArenaLayout.WALL_HEIGHT)
	set_tint(m, Color.WHITE)
	return m

static func set_tint(m: ShaderMaterial, color: Color) -> void:
	tint = color
	m.set_shader_parameter("tint", color)

## 4 ruídos sem emenda, um por canal. Cada canal é espalhado por igual de 0 a 1: assim "acima de 0,7" no shader
## quer dizer "uns 30% do muro".
static func _wear_texture() -> ImageTexture:
	if _wear != null:
		return _wear
	var data := PackedByteArray()
	data.resize(NOISE_SIZE * NOISE_SIZE * 4)
	for channel in 4:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 1912 + channel * 31
		noise.frequency = NOISE_CELLS / NOISE_SIZE
		noise.fractal_octaves = 4
		var raw := noise.get_seamless_image(NOISE_SIZE, NOISE_SIZE).get_data() # 1 byte por ponto
		var count := PackedInt32Array()
		count.resize(256)
		for v in raw:
			count[v] += 1
		var rank := PackedByteArray()
		rank.resize(256)
		var seen := 0
		for v in 256:
			rank[v] = int(255.0 * (seen + count[v] * 0.5) / raw.size())
			seen += count[v]
		for i in raw.size():
			data[i * 4 + channel] = rank[raw[i]]
	var image := Image.create_from_data(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	_wear = ImageTexture.create_from_image(image)
	return _wear
