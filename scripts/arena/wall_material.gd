class_name WallMaterial
extends RefCounted
## O material dos quatro muros: o concreto (wall.gdshader) e um ruído gerado aqui, que disfarça a repetição.

const SHADER := "res://scripts/arena/wall.gdshader"
const TEX := "res://assets/textures/wall/"
const TILE_METERS := 4.5 # uma repetição do concreto
const NOISE_SIZE := 256
const NOISE_CELLS := 5.0 # quantos "caroços" cabem numa repetição do ruído

static var _noise: ImageTexture # feito uma vez só: sobrevive a recarregar a cena

static func build() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("color_tex", load(TEX + "color.jpg"))
	m.set_shader_parameter("normal_tex", load(TEX + "normal.jpg")) # formato OpenGL (o do Godot)
	m.set_shader_parameter("rough_tex", load(TEX + "roughness.jpg"))
	m.set_shader_parameter("noise_tex", _noise_texture())
	m.set_shader_parameter("tile_meters", TILE_METERS)
	m.set_shader_parameter("tint", Color.WHITE)
	return m

static func _noise_texture() -> ImageTexture:
	if _noise != null:
		return _noise
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 1912
	noise.frequency = NOISE_CELLS / NOISE_SIZE
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(NOISE_SIZE, NOISE_SIZE)
	image.generate_mipmaps()
	_noise = ImageTexture.create_from_image(image)
	return _noise
