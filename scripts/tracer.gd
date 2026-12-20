class_name Tracer
extends Node3D
## Traço de fogo de um tiro: cabeça brilhante que viaja, rastro que some e uma luz que acompanha.
## É só visual: o acerto do tiro continua instantâneo (ver Player._shoot).

## Estilo copiado do vídeo de cinema: risco reto, fino e comprido, creme com ponta pêssego (sem ondulação, escolha do usuário).
const STYLES := {
	# fino de propósito (pedido do Lucas, 20/12); a pistola fica abaixo da escopeta por escolha dele, não pelo calibre
	"rifle": {"speed": 220.0, "bolt_len": 5.2, "bolt_width": 0.049, "trail_width": 0.014, "glow": 1.0}, # 5,56
	"rifle_762": {"speed": 220.0, "bolt_len": 5.8, "bolt_width": 0.059, "trail_width": 0.02, "glow": 1.1}, # 7,62 (AK)
	"rifle_big": {"speed": 220.0, "bolt_len": 7.0, "bolt_width": 0.075, "trail_width": 0.027, "glow": 1.4}, # Bullpup Grande: a mais forte, o maior traço
	"pistol": {"speed": 200.0, "bolt_len": 3.8, "bolt_width": 0.044, "trail_width": 0.014, "glow": 1.2}, # 9 mm
	"pellet": {"speed": 180.0, "bolt_len": 1.8, "bolt_width": 0.047, "trail_width": 0.015, "glow": 0.8}, # chumbo da 12
	# cena final: a câmera fica longe e de lado; o traço é mais grosso e vira de frente para ela
	"cine": {"speed": 170.0, "bolt_len": 6.4, "bolt_width": 0.22, "trail_width": 0.065, "glow": 1.5},
}
const TRAIL_FADE := 0.15
const CLOSE_STREAK := 0.3 # alvo mais perto que o cano: o traço vira um risco curto até o alvo, nunca para trás
const HEAD_CORE := Color(6.2, 5.9, 5.0) # branco-quente
const HEAD_EDGE := Color(3.4, 2.1, 0.8) # pêssego (escolha do Lucas)
const HALO_COLOR := Color(1.5, 0.55, 0.12) # o brilho laranja macio em volta
const TRAIL_COLOR := Color(1.3, 0.72, 0.34) # laranja apagado
const LIGHT_COLOR := Color(1.0, 0.78, 0.55)
const RIBBON_SEGMENTS := 40 # divisões ao longo da fita (o afinamento das pontas precisa de vértices)
const TIP_WIDTH := 0.2 # largura relativa do bico, bem na frente (fecha em ponta)

## A fita é mais larga que o traço (`widen`) para caber o halo; as larguras de STYLES são as do traço em si.
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 core_color = vec3(6.2, 5.9, 5.0);
uniform vec3 edge_color = vec3(3.4, 2.1, 0.8);
uniform vec3 halo_color = vec3(1.5, 0.55, 0.12);
uniform float alpha = 1.0;
uniform float taper = 1.0; // 1 = cabeça (afina nas duas pontas), 0 = rastro
uniform float tip_width = 0.2;
uniform float widen = 3.0;
void vertex() {
	VERTEX.x *= widen;
	if (taper > 0.5) {
		float along_v = 1.0 - UV.y;
		float bullet = (along_v - 0.94) / 0.045; // o projétil: um bojo perto da frente, que fecha em bico
		VERTEX.x *= smoothstep(0.0, 0.7, along_v) * (1.0 + 0.6 * exp(-bullet * bullet)) * mix(1.0, tip_width, smoothstep(0.95, 1.0, along_v));
	}
}
void fragment() {
	float across = abs(UV.x - 0.5) * 2.0 * widen; // 1 = a beirada do traço
	float along = clamp(1.0 - UV.y, 0.0, 1.0); // 0 na cauda, 1 na cabeça
	float edge = exp(-across * across * 5.0);
	float core = exp(-across * across * 45.0); // miolo mais cheio
	float halo = exp(-across * across * 0.7) * max(1.0 - across / widen, 0.0);
	float shape;
	float fade;
	if (taper > 0.5) {
		shape = pow(smoothstep(0.0, 1.0, along), 1.5);
		fade = alpha;
	} else {
		shape = mix(0.12, 1.0, along * along); // some em curva na direção do cano
		fade = alpha * alpha; // e apaga em curva no tempo
	}
	float ahead = (along - 0.94) / 0.045;
	float tip = taper * exp(-ahead * ahead) * exp(-across * across * 1.6);
	ALBEDO = (edge_color * edge + core_color * core + halo_color * halo * 0.45) * shape * fade + core_color * tip * 0.9 * fade;
}
"""

var style := "rifle"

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
	_head_mat.set_shader_parameter("tip_width", TIP_WIDTH)
	_trail_mat.set_shader_parameter("halo_color", Vector3(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b) * 0.35)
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
	_head_mat.set_shader_parameter("halo_color", Vector3(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b) * glow)
	_trail_mat.set_shader_parameter("alpha", 0.8)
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
	if style == "cine":
		# a fita é chata: de lado (câmera baixa) ela sumia. Aqui ela fica de frente para a câmera
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var to_cam := cam.global_position - (_from + _dir * (_head * 0.5))
			var n := to_cam - _dir * to_cam.dot(_dir)
			if n.length() > 0.01:
				up = n.normalized()
	var basis := Basis.looking_at(_dir, up)
	var tail := tail_distance()
	_place(_head_mi, basis, tail, _head, st["bolt_width"])
	_place(_trail_mi, basis, 0.0, _head, st["trail_width"])
	_light.global_position = _from + _dir * _head

func _place(mi: MeshInstance3D, basis: Basis, d0: float, d1: float, width: float) -> void:
	var length := maxf(d1 - d0, 0.001)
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
