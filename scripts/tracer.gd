class_name Tracer
extends Node3D
## Traço de fogo de um tiro: cabeça brilhante que viaja, rastro que some e uma luz que acompanha.
## É só visual: o acerto do tiro continua instantâneo (ver Player._shoot).

## Risco reto, fino e comprido (sem ondulação, escolha do usuário), no estilo "brasa": ponta branca que esfria para
## laranja, com rastro que se quebra em brasinhas. glow = brilho da cabeça; a luz segue o glow, salvo se houver "light".
const STYLES := {
	# fino de propósito (pedido do Lucas, 23/12); a pistola fica abaixo da escopeta por escolha dele, não pelo calibre
	"rifle": {"speed": 220.0, "bolt_len": 5.2, "bolt_width": 0.032, "trail_width": 0.0126, "glow": 1.0}, # 5,56
	"rifle_762": {"speed": 220.0, "bolt_len": 5.8, "bolt_width": 0.038, "trail_width": 0.018, "glow": 1.1}, # 7,62 (AK)
	"rifle_big": {"speed": 220.0, "bolt_len": 7.0, "bolt_width": 0.049, "trail_width": 0.024, "glow": 1.4}, # Bullpup Grande: a mais forte, o maior traço
	"pistol": {"speed": 200.0, "bolt_len": 3.8, "bolt_width": 0.029, "trail_width": 0.0126, "glow": 1.2}, # 9 mm
	"pellet": {"speed": 180.0, "bolt_len": 1.8, "bolt_width": 0.031, "trail_width": 0.0135, "glow": 0.8}, # chumbo da 12
	# cena final: a câmera fica longe e de lado; o traço é mais grosso e vira de frente para ela
	"cine": {"speed": 170.0, "bolt_len": 6.4, "bolt_width": 0.10, "trail_width": 0.029, "glow": 1.0, "light": 1.5},
}
const TRAIL_FADE := 0.28
const CLOSE_STREAK := 0.3 # alvo mais perto que o cano: o traço vira um risco curto até o alvo, nunca para trás
const FOLLOW_TIME := 0.04 # s em que o começo do traço ainda anda com a boca (a arma recua e o soldado anda)
const LIGHT_COLOR := Color(1.0, 0.78, 0.55)
const RIBBON_SEGMENTS := 40 # divisões ao longo da fita (o afinamento das pontas precisa de vértices)

## A fita é mais larga que o traço (`widen`) para caber o brilho; as larguras de STYLES são as do traço em si.
const SHADER := """
shader_type spatial;
// sem neblina: somada na fita inteira (3x mais larga que o risco), ela desenhava uma faixa cinza em volta do tiro
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float alpha = 1.0;
uniform float taper = 1.0; // 1 = cabeça (afina nas duas pontas), 0 = rastro
uniform float glow = 1.0;
const float widen = 3.0;
varying float len;
varying float thin;
float h1(float x) { return fract(sin(x * 91.17) * 4371.3); }
float noise1(float x) { float i = floor(x); return mix(h1(i), h1(i + 1.0), smoothstep(0.0, 1.0, x - i)); }
void vertex() {
	len = length(MODEL_MATRIX[2].xyz);
	float w = length(MODEL_MATRIX[0].xyz);
	float z = -(MODELVIEW_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).z;
	float px = w * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / max(z, 0.1);
	// o brilho ocupa só ~0,4 da largura: com largura mínima pequena o rastro fino piscava em pontinhos
	float grow = max(1.0, mix(2.4, 1.8, taper) / max(px, 0.001)); // mínimo em pixels: rastro 2,4, cabeça 1,8
	thin = pow(1.0 / grow, 0.6); // apaga menos que o alargamento, senão o rastro some
	VERTEX.x *= widen * grow;
	if (taper > 0.5) {
		float a = 1.0 - UV.y;
		VERTEX.x *= smoothstep(0.0, 0.85, a) * mix(1.0, 0.15, smoothstep(0.96, 1.0, a));
	}
}
void fragment() {
	float across = abs(UV.x - 0.5) * 2.0 * widen; // 1 = a beirada do traço
	float along = clamp(1.0 - UV.y, 0.0, 1.0); // 0 na cauda, 1 na cabeça
	vec3 c;
	if (taper > 0.5) {
		// esfria da ponta para trás: branco, amarelo, laranja, vermelho
		vec3 heat = mix(vec3(1.6, 0.16, 0.03), vec3(3.6, 1.05, 0.16), smoothstep(0.0, 0.45, along));
		heat = mix(heat, vec3(5.0, 3.0, 0.9), smoothstep(0.4, 0.78, along));
		heat = mix(heat, vec3(6.6, 6.2, 5.2), smoothstep(0.74, 0.95, along));
		c = heat * glow * (exp(-across * across * 7.0) + 0.12 * exp(-across * across * 0.9)) * smoothstep(0.0, 0.25, along);
	} else {
		float m = along * len; // metros desde o cano: as brasas ficam presas no chão, não escorregam com a bala
		float n = noise1(m * 5.0) * 0.6 + noise1(m * 17.0) * 0.4;
		float live = smoothstep(1.0 - alpha * 1.25, 1.15 - alpha * 1.1, n); // vai se partindo em brasas
		c = mix(vec3(0.9, 0.10, 0.02), vec3(2.4, 0.8, 0.14), alpha * n) * exp(-across * across * 4.0) * live * mix(0.25, 1.0, along);
	}
	ALBEDO = c * thin;
}
"""

var style := "rifle"

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _muzzle: Node3D # a boca que o começo segue (null = não segue)
var _age := 0.0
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
	_trail_mat.set_shader_parameter("taper", 0.0)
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

## Com `muzzle`, e se o traço nasce nela, o começo a acompanha por FOLLOW_TIME (a chegada continua em `to`).
func launch(from: Vector3, to: Vector3, p_style: String, use_light: bool, on_arrive := Callable(), muzzle: Node3D = null) -> void:
	assert(STYLES.has(p_style), "estilo de traço desconhecido: " + p_style)
	style = p_style
	_to = to
	_aim_from(from)
	_muzzle = null
	if muzzle != null and muzzle.is_inside_tree() and from.distance_to(muzzle.global_position) <= 0.01:
		_muzzle = muzzle
	_age = 0.0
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
	_light.light_energy = 2.0 * float(STYLES[style].get("light", glow)) # a luz não mudou com a brasa
	_head_mat.set_shader_parameter("glow", glow)
	_trail_mat.set_shader_parameter("alpha", 0.8)
	_update_visual()
	if _muzzle != null:
		_settle.call_deferred.call_deferred() # já no quadro em que nasce

func _aim_from(from: Vector3) -> void:
	_from = from
	_dist = from.distance_to(_to)
	_dir = (_to - from) / _dist if _dist > 0.0001 else Vector3.FORWARD

## Leva o começo para onde a boca está; se ela passou do alvo, fica onde estava.
func _follow() -> void:
	if not is_instance_valid(_muzzle) or not _muzzle.is_inside_tree():
		return
	var at := _muzzle.global_position
	if (_to - at).dot(_dir) < CLOSE_STREAK:
		return
	_aim_from(at)
	if _arrived:
		_head = _dist

func _process(delta: float) -> void:
	advance(delta)
	if _active and _age < FOLLOW_TIME:
		_settle.call_deferred.call_deferred() # depois de o helicóptero andar e de a animação pôr a arma nas mãos

## O começo do traço na boca do quadro que vai ser desenhado (igual ao clarão, em Fx).
func _settle() -> void:
	if _active and _age < FOLLOW_TIME:
		_follow()
		_update_visual()

func advance(delta: float) -> void:
	if not _active:
		return
	_age += delta
	if _age < FOLLOW_TIME:
		_follow()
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
	var basis := aim_basis(_dir)
	if style == "cine":
		# a fita é chata: de lado (câmera baixa) ela sumia. Aqui ela fica de frente para a câmera
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var to_cam := cam.global_position - (_from + _dir * (_head * 0.5))
			var n := to_cam - _dir * to_cam.dot(_dir)
			if n.length() > 0.01:
				basis = Basis.looking_at(_dir, n.normalized())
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

## Base com -Z em `dir` (serve também quando ele é quase vertical).
static func aim_basis(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)

## De onde o traço deve sair. Normalmente do cano; se o ponto atingido está colado (zumbi encostado,
## parede junto do soldado), o cano já passou dele e o traço andaria para trás: aí vira um risco curto até o alvo.
static func safe_start(muzzle: Vector3, end: Vector3, dir: Vector3) -> Vector3:
	if (end - muzzle).dot(dir) >= CLOSE_STREAK:
		return muzzle
	return end - dir * CLOSE_STREAK
