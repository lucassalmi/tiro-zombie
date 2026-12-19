class_name SporeSpit
extends Node3D
## A bola de esporos que o Rei dos Esporos cospe: voa em arco por 1 s, com um círculo no chão que vai fechando
## (o aviso: a bola cai na hora em que ele fecha), e ao cair deixa uma poça ácida e uma nuvem que queima por 3 s.
## Fica no `main.world`, fora do boss: as bolas que já estavam no ar caem mesmo que ele morra.
## O tempo anda no `_physics_process`, então pausa junto com o jogo.

signal landed(hit: bool)

const GROUP := "spore_spits"
const FLIGHT_TIME := 1.0
const ARC_HEIGHT := 3.5
const BALL_SIZE := 0.35 # o diâmetro
const RADIUS := 1.2
const HIT_DAMAGE := 20.0
const CLOUD_BURN := 10.0 # por segundo, dentro da nuvem
const CLOUD_TIME := 3.0
const CLOUD_HEIGHT := 1.6
const RING_LIFT := 0.008 # o anel a 8 mm do chão, acima das rachaduras e do buraco do GroundBreak
const RING_EDGE := 0.06 # a largura da borda, em fração do raio
const PUDDLE_SIZE := 2.6 # o lado do quadrado da poça; a mancha ocupa uns 80% dele
const PUDDLE_LIFT := 0.005 # a poça fica embaixo do anel
const PUDDLE_GROW := 0.25
const PUDDLE_FADE := 0.6
const PUDDLE_GLOW := 1.5
const SPLASH_DROPS := 28
const WOBBLE := 0.12 # a bola treme até 12% do raio
const TRAIL_DROPS := 24
const TRAIL_WISPS := 8
const EPS := 0.0001

const BALL_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float flow_time = 0.0;
uniform float wobble = 0.12;
uniform vec3 acid : source_color = vec3(0.30, 0.85, 0.10);
uniform vec3 inner : source_color = vec3(0.70, 1.0, 0.20);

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

void vertex() {
	// a superfície treme: até `wobble` do raio, com um ruído que anda com flow_time
	float n = vnoise(VERTEX * 14.0 + vec3(flow_time * 2.2, flow_time * 1.7, -flow_time * 1.3)) - 0.5;
	VERTEX += NORMAL * n * 2.0 * wobble * length(VERTEX);
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = acid;
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	// o miolo parece aceso: forte no meio, fraco na borda
	EMISSION = inner * (1.0 - fresnel) * (1.0 - fresnel) * 1.6;
	ALPHA = mix(0.8, 1.0, fresnel);
}
"""

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 ring_color : source_color = vec3(0.725, 0.78, 0.416);
uniform float ring_radius = 1.2;
uniform float edge_width = 0.072;
uniform float plane_size = 2.64;
uniform float fill = 0.0;
uniform float fill_alpha = 1.0;
uniform float fade = 1.0;

void fragment() {
	float r = length((UV - 0.5) * plane_size);
	float inside = 1.0 - smoothstep(ring_radius - 0.012, ring_radius, r);
	// a borda: opaca e com brilho
	float edge = smoothstep(ring_radius - edge_width, ring_radius - edge_width + 0.02, r) * inside;
	// o preenchimento fecha da borda para o centro e é mais fraco (35%)
	float inner_r = ring_radius * (1.0 - fill);
	float filled = step(inner_r, r) * inside * 0.35 * fill_alpha;
	ALBEDO = ring_color * mix(0.85, 1.25, edge);
	ALPHA = max(edge, filled) * fade;
}
"""

const PUDDLE_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D glow_tex : source_color, filter_linear_mipmap;
uniform float fade = 1.0;
uniform float glow_strength = 1.5;
uniform float flow_time = 0.0;

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a * fade;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	float pulse = 0.85 + 0.15 * sin(flow_time * 2.0);
	EMISSION = texture(glow_tex, UV).rgb * glow_strength * pulse * fade;
}
"""

static var _ball_shader: Shader # guardados: o Godot joga o shader fora quando ninguém mais o usa
static var _ring_shader: Shader
static var _puddle_shader: Shader
static var _drop_material: StandardMaterial3D
static var _drop_mesh: CapsuleMesh
static var _wisp_material: StandardMaterial3D
static var _puddle_tex: Texture2D
static var _puddle_glow: Texture2D

var stage := "flying" # "flying" | "cloud" | "done"
var flow_time := 0.0
var ball: MeshInstance3D
var ring: MeshInstance3D
var puddle: MeshInstance3D
var trail_drops: CPUParticles3D
var trail_wisps: CPUParticles3D
var splash: CPUParticles3D

var _main: Node
var harmless := false # a luta fechou: só desenho, sem dano (ver `defuse`)
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _cloud_t := 0.0
var _ball_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _puddle_mat: ShaderMaterial

## Onde a bola está a `t` (0 a 1) do voo: a reta entre os dois pontos mais uma parábola.
static func ball_position(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.UP * (4.0 * ARC_HEIGHT * t * (1.0 - t))

## Solta a bola de `from` para `to` (no chão): entra sozinha no `main.world` e o círculo já aparece.
func launch(p_main: Node, from: Vector3, to: Vector3) -> void:
	_main = p_main
	_from = from
	_to = Vector3(to.x, 0.0, to.z)
	add_to_group(GROUP)
	_main.world.add_child(self)
	_build_ball()
	_build_ring()
	_build_trails()
	_build_puddle()
	_build_splash()
	global_position = Vector3.ZERO
	_place_ball(0.0)

## De 0 a 1 durante o voo: o quanto o círculo já fechou.
func ring_fill() -> float:
	if stage == "flying":
		return clampf(_t / FLIGHT_TIME, 0.0, 1.0)
	return 1.0

func ring_visible() -> bool:
	return stage != "done" and ring != null and ring.visible

## De 0 a 1: quanto a poça está aparecendo (cresce em PUDDLE_GROW, fica, some nos últimos PUDDLE_FADE s da nuvem).
func puddle_fade() -> float:
	if stage != "cloud":
		return 0.0
	var grow := smoothstep(0.0, 1.0, clampf(_cloud_t / PUDDLE_GROW, 0.0, 1.0))
	return minf(grow, _end_fade())

## O anel e a poça somem juntos, nos últimos PUDDLE_FADE s da nuvem.
func _end_fade() -> float:
	return clampf((CLOUD_TIME - _cloud_t) / PUDDLE_FADE, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	flow_time += delta
	_t += delta
	match stage:
		"flying":
			if _t >= FLIGHT_TIME - EPS:
				_land()
			else:
				_place_ball(_t / FLIGHT_TIME)
				_ring_mat.set_shader_parameter("fill", _t / FLIGHT_TIME)
		"cloud":
			_tick_cloud(delta)
	if stage != "done":
		_ball_mat.set_shader_parameter("flow_time", flow_time)
		_puddle_mat.set_shader_parameter("flow_time", flow_time)

func _place_ball(t: float) -> void:
	ball.global_position = ball_position(_from, _to, t)
	trail_drops.global_position = ball.global_position
	trail_wisps.global_position = ball.global_position

## A luta fechou (o Rei e os extras caíram): a bola que ainda está no ar cai e a nuvem acende só para enfeitar,
## sem machucar nem queimar mais ninguém. Senão ele morria durante a espera da loja e perdia a fase já ganha.
func defuse() -> void:
	harmless = true

func _land() -> void:
	stage = "cloud"
	_cloud_t = 0.0
	_place_ball(1.0)
	var player: Player = _main.player
	var flat := player.global_position - _to
	flat.y = 0.0
	var hit: bool = not harmless and not player.dead and flat.length() <= RADIUS
	if hit:
		player.take_damage(HIT_DAMAGE)
	_main.sfx.play_at("rei_splat", _to, -4.0)
	ball.visible = false
	trail_drops.emitting = false
	trail_wisps.emitting = false
	splash.global_position = _to
	splash.visible = true
	splash.restart()
	splash.emitting = true
	puddle.visible = true
	puddle.scale = Vector3.ZERO
	_ring_mat.set_shader_parameter("fill", 1.0)
	_ring_mat.set_shader_parameter("fill_alpha", 0.0) # o preenchimento some; a borda continua acesa
	var cloud := SporeFog.new()
	_main.world.add_child(cloud)
	cloud.global_position = _to
	cloud.setup(RADIUS, CLOUD_HEIGHT, CLOUD_TIME)
	landed.emit(hit)

func _tick_cloud(delta: float) -> void:
	_cloud_t += delta
	var player: Player = _main.player
	if not player.dead and not harmless:
		var flat := player.global_position - _to
		flat.y = 0.0
		if flat.length() <= RADIUS:
			player.burn(CLOUD_BURN * delta)
	var grow := smoothstep(0.0, 1.0, clampf(_cloud_t / PUDDLE_GROW, 0.0, 1.0))
	puddle.scale = Vector3.ONE * maxf(grow, 0.001)
	var fade := _end_fade()
	_puddle_mat.set_shader_parameter("fade", puddle_fade())
	_ring_mat.set_shader_parameter("fade", fade)
	if _cloud_t >= CLOUD_TIME - EPS:
		stage = "done"
		remove_from_group(GROUP)
		queue_free()

# ---------------- desenho ----------------

func _build_ball() -> void:
	if _ball_shader == null:
		_ball_shader = Shader.new()
		_ball_shader.code = BALL_SHADER
	_ball_mat = ShaderMaterial.new()
	_ball_mat.shader = _ball_shader
	_ball_mat.set_shader_parameter("flow_time", 0.0)
	_ball_mat.set_shader_parameter("wobble", WOBBLE)
	var sphere := SphereMesh.new()
	sphere.radius = BALL_SIZE * 0.5
	sphere.height = BALL_SIZE
	sphere.radial_segments = 24
	sphere.rings = 12
	ball = MeshInstance3D.new()
	ball.name = "Bola"
	ball.mesh = sphere
	ball.set_surface_override_material(0, _ball_mat)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)

func _build_ring() -> void:
	if _ring_shader == null:
		_ring_shader = Shader.new()
		_ring_shader.code = RING_SHADER
	var size := RADIUS * 2.0 * 1.1
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = _ring_shader
	_ring_mat.set_shader_parameter("ring_color", HudStyle.SPORE) # Color: o Godot converte do sRGB
	_ring_mat.set_shader_parameter("ring_radius", RADIUS)
	_ring_mat.set_shader_parameter("edge_width", RADIUS * RING_EDGE)
	_ring_mat.set_shader_parameter("plane_size", size)
	_ring_mat.set_shader_parameter("fill", 0.0)
	_ring_mat.set_shader_parameter("fill_alpha", 1.0)
	_ring_mat.set_shader_parameter("fade", 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	ring = MeshInstance3D.new()
	ring.name = "Circulo"
	ring.mesh = plane
	ring.set_surface_override_material(0, _ring_mat)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = Vector3(_to.x, RING_LIFT, _to.z)

func _build_puddle() -> void:
	if _puddle_shader == null:
		_puddle_shader = Shader.new()
		_puddle_shader.code = PUDDLE_SHADER
		_puddle_tex = load("res://assets/textures/fx/poca_acida.png")
		_puddle_glow = load("res://assets/textures/fx/poca_acida_brilho.png")
	_puddle_mat = ShaderMaterial.new()
	_puddle_mat.shader = _puddle_shader
	_puddle_mat.set_shader_parameter("tex", _puddle_tex)
	_puddle_mat.set_shader_parameter("glow_tex", _puddle_glow)
	_puddle_mat.set_shader_parameter("glow_strength", PUDDLE_GLOW)
	_puddle_mat.set_shader_parameter("fade", 0.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(PUDDLE_SIZE, PUDDLE_SIZE)
	puddle = MeshInstance3D.new()
	puddle.name = "Poca"
	puddle.mesh = plane
	puddle.set_surface_override_material(0, _puddle_mat)
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.visible = false
	add_child(puddle)
	puddle.global_position = Vector3(_to.x, PUDDLE_LIFT, _to.z)
	puddle.rotation.y = randf() * TAU # as poças não ficam todas iguais

## O verde molhado, dividido por todas as gotas (rastro e respingo).
func _drops_material() -> StandardMaterial3D:
	if _drop_material == null:
		_drop_material = StandardMaterial3D.new()
		_drop_material.albedo_color = Color(0.30, 0.85, 0.10)
		_drop_material.roughness = 0.06
		_drop_material.metallic_specular = 0.8
		_drop_material.emission_enabled = true
		_drop_material.emission = Color(0.35, 0.6, 0.1)
		_drop_material.emission_energy_multiplier = 0.8
		_drop_mesh = CapsuleMesh.new() # comprida em y: com particle_flag_align_y fica esticada no sentido do movimento
		_drop_mesh.radius = 0.5
		_drop_mesh.height = 1.8
		_drop_mesh.radial_segments = 8
		_drop_mesh.rings = 3
		_drop_mesh.material = _drop_material
	return _drop_material

func _drops(label: String, amount: int, lifetime: float) -> CPUParticles3D:
	_drops_material()
	var p := CPUParticles3D.new()
	p.name = label
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.mesh = _drop_mesh
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.07 # de 3 a 7 cm
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _build_trails() -> void:
	trail_drops = _drops("RastroGotas", TRAIL_DROPS, 0.45)
	trail_drops.direction = Vector3.UP
	trail_drops.spread = 180.0
	trail_drops.initial_velocity_min = 0.2
	trail_drops.initial_velocity_max = 0.9
	trail_drops.emitting = true
	if _wisp_material == null:
		_wisp_material = StandardMaterial3D.new()
		_wisp_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wisp_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_wisp_material.billboard_keep_scale = true
		_wisp_material.vertex_color_use_as_albedo = true
		_wisp_material.albedo_texture = Fx.shared_soft_texture()
		_wisp_material.emission_enabled = true
		_wisp_material.emission = Color(0.2, 0.34, 0.1)
	trail_wisps = CPUParticles3D.new()
	trail_wisps.name = "RastroFumaca"
	trail_wisps.amount = TRAIL_WISPS
	trail_wisps.lifetime = 0.6
	trail_wisps.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _wisp_material
	trail_wisps.mesh = quad
	trail_wisps.direction = Vector3.UP
	trail_wisps.spread = 180.0
	trail_wisps.initial_velocity_min = 0.1
	trail_wisps.initial_velocity_max = 0.4
	trail_wisps.gravity = Vector3(0.0, 0.2, 0.0)
	trail_wisps.scale_amount_min = 0.25
	trail_wisps.scale_amount_max = 0.4
	trail_wisps.color = Color(0.45, 0.65, 0.3, 0.45)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	trail_wisps.color_ramp = ramp
	trail_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail_wisps.emitting = true
	add_child(trail_wisps)

func _build_splash() -> void:
	splash = _drops("Respingo", SPLASH_DROPS, 0.8)
	splash.one_shot = true
	splash.explosiveness = 1.0
	splash.direction = Vector3.UP
	splash.spread = 70.0
	splash.initial_velocity_min = 2.5
	splash.initial_velocity_max = 5.5
	splash.emitting = false
	splash.visible = false # parado, desenha lixo no Vulkan: aparece quando a bola cai
