class_name GroundBreakMaterials
extends RefCounted
## Os desenhos da terra que se abre: as rachaduras deitadas no chão e o buraco "de mentira" (o chão de baixo
## continua inteiro; o shader só desenha a parede de terra descendo).

const CRACKS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley;
uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float grow = 0.0;
uniform float fade = 1.0;
void fragment() {
	vec4 m = texture(mask, UV);
	float shown = 1.0 - smoothstep(grow - 0.04, grow, m.g);
	float core = clamp(m.r * 1.4, 0.0, 1.0);
	float lip = smoothstep(0.05, 0.75, m.b);
	vec3 soil = mix(vec3(0.030, 0.026, 0.020), vec3(0.135, 0.115, 0.085), smoothstep(0.35, 0.65, m.b) * (1.0 - smoothstep(0.75, 1.0, m.b)));
	ALBEDO = mix(soil, mix(vec3(0.025, 0.020, 0.015), vec3(0.002), smoothstep(0.5, 1.0, m.r)), core);
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = max(core, lip * 0.7) * shown * fade;
}
"""

const PIT := """
shader_type spatial;
render_mode diffuse_burley;
uniform float radius = 1.3;
uniform float depth = 3.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
varying vec3 wpos;
varying vec3 center;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	center = MODEL_MATRIX[3].xyz;
}
void fragment() {
	vec3 o = wpos - center;
	float r = length(o.xz);
	vec2 dirn = o.xz / max(r, 1e-4); // o ruído pela direção não tem emenda
	float edge = radius * (0.74 + 0.26 * vnoise(dirn * 2.8 + seed)) * fade;
	if (r > edge) { discard; }
	vec3 rd = normalize(wpos - CAMERA_POSITION_WORLD);
	// raio da câmera até a parede (um cilindro que desce) ou até o fundo
	float a = max(dot(rd.xz, rd.xz), 1e-5);
	float b = dot(o.xz, rd.xz);
	float t_wall = (-b + sqrt(max(b * b - a * (r * r - edge * edge), 0.0))) / a;
	float t_floor = depth / max(-rd.y, 1e-4);
	vec3 h = o + rd * min(t_wall, t_floor);
	vec3 col;
	if (t_floor < t_wall) { // entulho no fundo
		float n = vnoise(h.xz * 7.0 + seed) * 0.6 + vnoise(h.xz * 19.0) * 0.4;
		col = mix(vec3(0.020, 0.018, 0.016), vec3(0.085, 0.074, 0.060), smoothstep(0.35, 0.75, n));
	} else { // terra em camadas na parede
		float n = vnoise(vec2((h.x + h.z) * 6.0, h.y * 11.0) + seed);
		col = mix(vec3(0.030, 0.023, 0.016), vec3(0.080, 0.062, 0.043), n);
		col = mix(col, vec3(0.045, 0.048, 0.055), step(-0.12, h.y)); // a capa de asfalto
	}
	col *= mix(1.0, 0.05, clamp(-h.y / 1.6, 0.0, 1.0));
	col *= mix(0.45, 1.0, smoothstep(0.1, 0.9, r / max(edge, 0.001))); // concha: o meio é mais fundo
	col = mix(col, vec3(0.050, 0.042, 0.030), smoothstep(0.85, 1.0, r / max(edge, 0.001)) * 0.7);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
"""

static var _cracks_shader: Shader
static var _pit_shader: Shader
static var _dust_material: StandardMaterial3D # guardado: o Godot joga o shader fora quando ninguém mais o usa

## Ao abrir o jogo, desenha uma amostra de cada um escondida debaixo do chão, por meio segundo. O Godot só
## compila no primeiro uso, e feito na hora travava a tela quando o chão rachava.
static func prewarm(parent: Node3D, dust_texture: Texture2D, dust_color: Color) -> void:
	var holder := Node3D.new()
	holder.name = "GroundWarmUp"
	holder.position.y = -30.0
	parent.add_child(holder)
	var textures: Array[ImageTexture] = []
	var sample := Image.create(4, 4, true, Image.FORMAT_RGB8)
	textures.append(ImageTexture.create_from_image(sample))
	textures.append(textures[0])
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 0.1
	for material in [cracks_material(textures), pit_material(0.05, 0)]:
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	var puff := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.1
	quad.material = dust_material(dust_texture, dust_color)
	puff.mesh = quad
	puff.amount = 1
	holder.add_child(puff)
	parent.get_tree().create_timer(0.5).timeout.connect(holder.queue_free)

static func _shaders() -> void:
	if _cracks_shader == null:
		_cracks_shader = Shader.new()
		_cracks_shader.code = CRACKS
	if _pit_shader == null:
		_pit_shader = Shader.new()
		_pit_shader.code = PIT

## A poeira da terra que se abre, iluminada pela cena.
static func dust_material(texture: Texture2D, color: Color) -> StandardMaterial3D:
	if _dust_material == null:
		_dust_material = StandardMaterial3D.new()
		_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_dust_material.billboard_keep_scale = true
		_dust_material.albedo_color = color
		_dust_material.albedo_texture = texture
		_dust_material.vertex_color_use_as_albedo = true
		_dust_material.roughness = 1.0
	return _dust_material

static func cracks_material(textures: Array[ImageTexture]) -> ShaderMaterial:
	_shaders()
	var m := ShaderMaterial.new()
	m.shader = _cracks_shader
	m.render_priority = -1
	m.set_shader_parameter("mask", textures[0])
	m.set_shader_parameter("relief", textures[1])
	m.set_shader_parameter("grow", 0.0)
	m.set_shader_parameter("fade", 1.0)
	return m

static func pit_material(radius: float, seed_v: int) -> ShaderMaterial:
	_shaders()
	var m := ShaderMaterial.new()
	m.shader = _pit_shader
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("depth", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("seed", float(seed_v % 97))
	return m
