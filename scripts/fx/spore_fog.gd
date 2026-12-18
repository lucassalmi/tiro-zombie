class_name SporeFog
extends Node3D
## A névoa de esporos do Rei dos Esporos: um FogVolume em cilindro (ruído que anda, mais densa embaixo e sumindo
## até zero exatamente na borda: o que se vê é a área que queima) mais fiapos de fumaça e esporos que brilham.
## Serve para a aura dele e para as nuvens que as bolas e o chamado deixam no chão. Sem colisão.

const GROUP := "spore_fogs"
const GROW_TIME := 0.4 # a nuvem aparece rápido
const DISSOLVE_TIME := 3.0
const FLOW_SPEED := 0.35
const RAGE_DENSITY := 1.8 # a névoa da fúria fica mais grossa
const RAGE_DARKEN := 0.6 # e mais escura
const DENSITY := 0.8
const WISP_COLOR := Color(0.42, 0.72, 0.24, 0.5)
const SMOKE_COLOR := Color(0.28, 0.45, 0.20)
const GLOW_COLOR := Color(0.50, 0.85, 0.35)
const GLOW_STRENGTH := 0.16 # só um brilho: com mais, a névoa vira uma mancha de neon e esconde o Rei
const WISP_AMOUNT_PER_AREA := 24.0 / 9.0 # a névoa de 3 m tem uns 24 fiapos
const WISP_AMOUNT_MIN := 6
const SPORE_AMOUNT_PER_AREA := 60.0 / 9.0 # e uns 60 esporos
const SPORE_AMOUNT_MIN := 12
const WISP_SCALE_MIN := 0.55 # o tamanho de um fiapo, em metros por metro de raio da névoa
const WISP_SCALE_MAX := 0.85
const SPORE_ALPHA := 0.9

const SHADER := """
shader_type fog;

uniform float density = 0.8;
uniform float fade = 1.0;
uniform float flow_time = 0.0;
uniform float rage = 0.0;
uniform float rage_darken = 0.6;
uniform float radius = 3.0;
uniform float height = 2.0;
uniform float glow_strength = 0.16;
uniform vec3 smoke_color : source_color = vec3(0.28, 0.45, 0.20);
uniform vec3 glow_color : source_color = vec3(0.50, 0.85, 0.35);

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

void fog() {
	// a borda: densidade zero exatamente em `radius`
	float r = length(WORLD_POSITION.xz - OBJECT_POSITION.xz);
	float edge = 1.0 - smoothstep(radius * 0.45, radius, r);
	// mais densa embaixo, sumindo para cima
	float up = clamp(WORLD_POSITION.y / height, 0.0, 1.0);
	float vert = 1.0 - smoothstep(0.15, 1.0, up);
	// o ruído está no mundo e anda com flow_time (nunca o TIME: com o jogo pausado ela para)
	vec3 q = WORLD_POSITION * 0.8 + vec3(flow_time, flow_time * 0.35, -flow_time * 0.6);
	float n = vnoise(q) * 0.65 + vnoise(q * 2.1 + vec3(7.3)) * 0.35;
	DENSITY = density * fade * edge * vert * (0.1 + 1.6 * n * n);
	ALBEDO = smoke_color * mix(1.0, rage_darken, rage);
	EMISSION = glow_color * glow_strength * (1.0 - 0.5 * rage);
}
"""

static var _shader: Shader # guardado: o Godot joga o shader fora quando ninguém mais o usa
static var _wisp_material: StandardMaterial3D
static var _spore_material: StandardMaterial3D

var fog: FogVolume
var flow_time := 0.0

var _radius := 1.0
var _height := 1.0
var _life := -1.0
var _age := 0.0
var _strength := 0.0
var _dissolving := false
var _dissolve_time := DISSOLVE_TIME
var _dissolve_from := 1.0
var _dissolve_t := 0.0
var _rage := false
var _follow: Node3D
var _wisps: CPUParticles3D
var _spores: CPUParticles3D

func _ready() -> void:
	add_to_group(GROUP)

## `life` < 0 dura até o `dissolve`; `life` > 0 dissolve sozinha depois de `life` s.
func setup(radius: float, height: float, life := -1.0) -> void:
	_radius = radius
	_height = height
	_life = life
	add_to_group(GROUP)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("density", DENSITY)
	mat.set_shader_parameter("fade", 0.0)
	mat.set_shader_parameter("flow_time", 0.0)
	mat.set_shader_parameter("rage", 0.0)
	mat.set_shader_parameter("rage_darken", RAGE_DARKEN)
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("height", height)
	mat.set_shader_parameter("smoke_color", SMOKE_COLOR) # Color, não Vector3: assim o Godot converte do sRGB
	mat.set_shader_parameter("glow_color", GLOW_COLOR)
	mat.set_shader_parameter("glow_strength", GLOW_STRENGTH)
	fog = FogVolume.new()
	fog.name = "Volume"
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
	fog.size = Vector3(radius * 2.0, height, radius * 2.0)
	fog.position.y = height * 0.5 # o pé no chão
	fog.material = mat
	add_child(fog)
	_wisps = _wisp_particles()
	_spores = _spore_particles()

## Segue o nó na horizontal, sempre com y = 0.
func follow(node: Node3D) -> void:
	_follow = node
	_update_follow()

func set_rage(on: bool) -> void:
	_rage = on
	var mat := fog.material as ShaderMaterial
	mat.set_shader_parameter("rage", 1.0 if on else 0.0)
	mat.set_shader_parameter("density", DENSITY * (RAGE_DENSITY if on else 1.0))

## Some aos poucos e sai da cena.
func dissolve(time := DISSOLVE_TIME) -> void:
	if _dissolving:
		return
	_dissolving = true
	_dissolve_time = maxf(time, 0.001)
	_dissolve_from = _strength
	_dissolve_t = 0.0
	_wisps.emitting = false
	_spores.emitting = false

## De 0 a 1: quanto ela está aparecendo agora.
func strength() -> float:
	return _strength

func _process(delta: float) -> void:
	if fog == null:
		return
	flow_time += delta * FLOW_SPEED
	_age += delta
	_update_follow()
	if not _dissolving and _life > 0.0 and _age >= _life:
		dissolve()
	if _dissolving:
		_dissolve_t += delta
		_strength = _dissolve_from * clampf(1.0 - _dissolve_t / _dissolve_time, 0.0, 1.0)
		if _dissolve_t >= _dissolve_time - 0.0001:
			_strength = 0.0
			_apply()
			remove_from_group(GROUP)
			queue_free()
			return
	else:
		_strength = minf(1.0, _strength + delta / GROW_TIME)
	_apply()

func _update_follow() -> void:
	if _follow != null and is_instance_valid(_follow) and is_inside_tree():
		global_position = Vector3(_follow.global_position.x, 0.0, _follow.global_position.z)

func _apply() -> void:
	var mat := fog.material as ShaderMaterial
	mat.set_shader_parameter("fade", _strength)
	mat.set_shader_parameter("flow_time", flow_time)

# ---------------- partículas ----------------

func _count(per_area: float, minimum: int) -> int:
	return maxi(minimum, roundi(per_area * _radius * _radius))

## Fiapos de fumaça verde soltos no mundo (a névoa do Rei e a do túnel usam este mesmo). Quem chama escolhe de onde saem
## (a forma), a direção, a velocidade, a vida e o tamanho (`scale_amount_*`, hoje o de uma névoa de raio 1).
## `alpha_scale` multiplica o alfa da cor.
static func wisp_emitter(amount: int, alpha_scale := 1.0) -> CPUParticles3D:
	var p := _emitter(amount)
	if _wisp_material == null:
		_wisp_material = StandardMaterial3D.new() # iluminado e transparente: a lanterna e as luzes da arena a pintam
		_wisp_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wisp_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_wisp_material.billboard_keep_scale = true
		_wisp_material.vertex_color_use_as_albedo = true
		_wisp_material.albedo_texture = Fx.shared_soft_texture()
		_wisp_material.emission_enabled = true
		_wisp_material.emission = Color(0.20, 0.30, 0.12)
		_wisp_material.emission_energy_multiplier = 0.5
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _wisp_material
	p.mesh = quad
	p.color = Color(WISP_COLOR.r, WISP_COLOR.g, WISP_COLOR.b, WISP_COLOR.a * alpha_scale)
	p.gravity = Vector3(0.0, 0.18, 0.0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.direction = Vector3.UP
	p.spread = 80.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	p.scale_amount_min = WISP_SCALE_MIN
	p.scale_amount_max = WISP_SCALE_MAX
	p.color_ramp = _fade_ramp(0.3)
	return p

## Esporos que brilham, soltos no mundo (a névoa do Rei e a do túnel). Mesmas regras do `wisp_emitter`.
static func spore_emitter(amount: int, alpha_scale := 1.0) -> CPUParticles3D:
	var p := _emitter(amount)
	if _spore_material == null:
		_spore_material = StandardMaterial3D.new()
		_spore_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spore_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spore_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_spore_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_spore_material.vertex_color_use_as_albedo = true
		_spore_material.albedo_texture = Fx.shared_soft_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	quad.material = _spore_material
	p.mesh = quad
	p.color = Color(HudStyle.SPORE.r, HudStyle.SPORE.g, HudStyle.SPORE.b, SPORE_ALPHA * alpha_scale)
	p.gravity = Vector3(0.0, 0.05, 0.0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.direction = Vector3.UP
	p.spread = 180.0
	p.color_ramp = _fade_ramp(0.15)
	return p

## A base das duas: no mundo (a fumaça fica onde nasceu) e sem sombra.
static func _emitter(amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = ZombieLook.RENDER_LAYER
	return p

func _wisp_particles() -> CPUParticles3D:
	var p := wisp_emitter(_count(WISP_AMOUNT_PER_AREA, WISP_AMOUNT_MIN))
	p.scale_amount_min = _radius * WISP_SCALE_MIN
	p.scale_amount_max = _radius * WISP_SCALE_MAX
	_shape_as_disc(p, "Fiapos", 3.0)
	return p

func _spore_particles() -> CPUParticles3D:
	var p := spore_emitter(_count(SPORE_AMOUNT_PER_AREA, SPORE_AMOUNT_MIN))
	_shape_as_disc(p, "Esporos", 4.0)
	return p

## O disco da base: do chão até a altura da névoa, dentro do raio.
func _shape_as_disc(p: CPUParticles3D, label: String, lifetime: float) -> void:
	p.name = label
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = _radius * 0.9
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = _height * 0.6
	p.position.y = _height * 0.35
	add_child(p)

## Aparece depressa e some no fim da vida da partícula.
static func _fade_ramp(fade_in: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, fade_in, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return g
