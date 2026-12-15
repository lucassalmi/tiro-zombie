class_name Tracer
extends Node3D
## Traço de fogo de um tiro: cabeça brilhante que viaja, rastro que some e uma luz que acompanha.
## É só visual: o acerto do tiro continua instantâneo (ver Player._shoot).

## Estilo copiado do vídeo de cinema: risco fino e comprido, levemente ondulado, creme com ponta pêssego.
const STYLES := {
	"rifle": {"speed": 220.0, "bolt_len": 3.5, "bolt_width": 0.035, "trail_width": 0.015, "glow": 1.0},
	"pistol": {"speed": 200.0, "bolt_len": 3.0, "bolt_width": 0.05, "trail_width": 0.022, "glow": 1.2},
}
const TRAIL_FADE := 0.15
const CLOSE_STREAK := 0.3 # alvo mais perto que o cano: o traço vira um risco curto até o alvo, nunca para trás
const HEAD_CORE := Color(5.5, 5.3, 4.6) # creme
const HEAD_EDGE := Color(3.2, 2.2, 1.0) # pêssego
const TRAIL_COLOR := Color(1.3, 0.75, 0.38) # laranja apagado
const LIGHT_COLOR := Color(1.0, 0.78, 0.55)
const WAVE_AMPLITUDE := 0.06 # quanto o traço ondula de lado, no máximo (m)
const WAVE_FREQ := 2.7 # rad por metro: cerca de 1 a 2 curvas no comprimento do traço
const WAVE_RAMP := 1.0 # a ondulação cresce em tantos metros atrás da ponta da frente (a ponta fica presa na linha do tiro)
const RIBBON_SEGMENTS := 24 # divisões ao longo da fita (a curva precisa de vértices)
const TIP_WIDTH := 0.3 # largura relativa da ponta da frente (afina)

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 core_color = vec3(5.5, 5.3, 4.6);
uniform vec3 edge_color = vec3(3.2, 2.2, 1.0);
uniform float alpha = 1.0;
uniform float taper = 1.0; // 1 = cabeça (afina nas duas pontas), 0 = rastro
uniform float wave_seed = 0.0;
uniform float wave_amp = 0.06;
uniform float wave_freq = 2.7;
uniform float wave_ramp = 1.0;
uniform float tip_width = 0.3;
uniform float d0 = 0.0;       // distância do começo da fita até o cano
uniform float seg_len = 1.0;  // comprimento da fita
uniform float head_d = 1.0;   // distância da ponta da frente até o cano
uniform float width_m = 0.03; // largura da fita em metros
void vertex() {
	float along_v = 1.0 - UV.y;
	float d = d0 + along_v * seg_len;
	float weight = smoothstep(0.0, 1.0, clamp((head_d - d) / wave_ramp, 0.0, 1.0));
	float off = sin(d * wave_freq + wave_seed) * wave_amp * weight;
	float w = 1.0;
	if (taper > 0.5) {
		w = smoothstep(0.0, 0.5, along_v) * mix(1.0, tip_width, smoothstep(0.8, 1.0, along_v));
	}
	VERTEX.x = VERTEX.x * w + off / max(width_m, 0.0001);
}
void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float along = 1.0 - UV.y; // 0 na cauda, 1 na cabeça
	float edge = exp(-across * across * 5.0);
	float core = exp(-across * across * 45.0);
	float shape = mix(1.0, smoothstep(0.0, 1.0, along), taper);
	ALBEDO = (edge_color * edge + core_color * core) * shape * alpha;
}
"""

var style := "rifle"
var wave_seed := 0.0 # muda a cada tiro: cada traço tem a sua curva

var _from := Vector3.ZERO
var _dir := Vector3.FORWARD
var _dist := 0.0
var _head := 0.0
var _fade := 0.0
var _active := false
var _arrived := false
var _light_on := false
var _on_arrive := Callable()
var _head_mi: MeshInstance3D
var _trail_mi: MeshInstance3D
var _head_mat: ShaderMaterial
var _trail_mat: ShaderMaterial
var _light: OmniLight3D

func _ready() -> void:
	var shader := Shader.new()
	shader.code = SHADER
	_head_mat = ShaderMaterial.new()
	_head_mat.shader = shader
	_trail_mat = ShaderMaterial.new()
	_trail_mat.shader = shader
	_trail_mat.set_shader_parameter("core_color", Vector3(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b))
	_trail_mat.set_shader_parameter("edge_color", Vector3(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b) * 0.6)
	_trail_mat.set_shader_parameter("taper", 0.0)
	for m in [_head_mat, _trail_mat]:
		m.set_shader_parameter("wave_amp", WAVE_AMPLITUDE)
		m.set_shader_parameter("wave_freq", WAVE_FREQ)
		m.set_shader_parameter("wave_ramp", WAVE_RAMP)
		m.set_shader_parameter("tip_width", TIP_WIDTH)
	_head_mi = _make_ribbon(_head_mat)
	_trail_mi = _make_ribbon(_trail_mat)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 2.5
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)
	visible = false
	set_process(true)

func _make_ribbon(mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	pm.subdivide_depth = RIBBON_SEGMENTS
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi

func launch(from: Vector3, to: Vector3, p_style: String, use_light: bool, on_arrive := Callable()) -> void:
	assert(STYLES.has(p_style), "estilo de traço desconhecido: " + p_style)
	style = p_style
	_from = from
	_dist = from.distance_to(to)
	_dir = (to - from) / _dist if _dist > 0.0001 else Vector3.FORWARD
	_head = 0.0
	_fade = 0.0
	_arrived = false
	_active = true
	_light_on = use_light
	_on_arrive = on_arrive
	visible = true
	_head_mi.visible = true
	_light.visible = use_light
	var glow: float = STYLES[style]["glow"]
	_light.light_energy = 2.0 * glow
	_head_mat.set_shader_parameter("core_color", Vector3(HEAD_CORE.r, HEAD_CORE.g, HEAD_CORE.b) * glow)
	_head_mat.set_shader_parameter("edge_color", Vector3(HEAD_EDGE.r, HEAD_EDGE.g, HEAD_EDGE.b) * glow)
	_trail_mat.set_shader_parameter("alpha", 0.8)
	wave_seed = randf() * TAU
	_head_mat.set_shader_parameter("wave_seed", wave_seed)
	_trail_mat.set_shader_parameter("wave_seed", wave_seed)
	_update_visual()

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	if not _active:
		return
	if not _arrived:
		_head = minf(_dist, _head + float(STYLES[style]["speed"]) * delta)
		if _head >= _dist:
			_arrived = true
			_head_mi.visible = false
			_light.visible = false
			_light_on = false
			if _on_arrive.is_valid():
				_on_arrive.call()
	else:
		_fade += delta
		if _fade >= TRAIL_FADE:
			_active = false
			visible = false
			return
		_trail_mat.set_shader_parameter("alpha", 0.8 * (1.0 - _fade / TRAIL_FADE))
	_update_visual()

func _update_visual() -> void:
	var st: Dictionary = STYLES[style]
	var up := Vector3.UP if absf(_dir.y) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(_dir, up)
	var tail := tail_distance()
	_place(_head_mi, _head_mat, basis, tail, _head, st["bolt_width"])
	_place(_trail_mi, _trail_mat, basis, 0.0, _head, st["trail_width"])
	_light.global_position = _from + _dir * _head

func _place(mi: MeshInstance3D, mat: ShaderMaterial, basis: Basis, d0: float, d1: float, width: float) -> void:
	var length := maxf(d1 - d0, 0.001)
	mat.set_shader_parameter("d0", d0)
	mat.set_shader_parameter("seg_len", length)
	mat.set_shader_parameter("head_d", _head)
	mat.set_shader_parameter("width_m", width)
	mi.global_transform = Transform3D(basis.scaled_local(Vector3(width, 1.0, length)), _from + _dir * (d0 + length * 0.5))

func is_active() -> bool:
	return _active

func travel_time() -> float:
	if _dist <= 0.0001:
		return 0.0
	return _dist / float(STYLES[style]["speed"])

func head_distance() -> float:
	return _head

func tail_distance() -> float:
	return maxf(0.0, _head - float(STYLES[style]["bolt_len"]))

func has_light() -> bool:
	return _light_on

## De onde o traço deve sair. Normalmente do cano; se o ponto atingido está colado (zumbi encostado,
## parede junto do soldado), o cano já passou dele e o traço andaria para trás: aí vira um risco curto até o alvo.
static func safe_start(muzzle: Vector3, end: Vector3, dir: Vector3) -> Vector3:
	if (end - muzzle).dot(dir) >= CLOSE_STREAK:
		return muzzle
	return end - dir * CLOSE_STREAK
