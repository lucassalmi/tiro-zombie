class_name ArenaGround
extends Node3D
## Chão da arena: corpo sólido (camada 1) com o desenho do piso.

const COLLISION_LAYER := 1
const EXTRA := 4.0 # quanto o chão passa de cada lado dos muros (somado ao tamanho total)
const THICKNESS := 1.0

const OUTSIDE_SIZE := 220.0 # lado do chão visual de fora (sem colisão)
const OUTSIDE_OVERLAP := 0.2 # as faixas de fora entram um pouco por baixo do chão de dentro (sem fresta)
const OUTSIDE_Y := -0.02 # um pouco abaixo do chão de dentro (evita brilho duplo na emenda)
const PATCH_EDGE_JITTER := 0.8 # a borda das manchas de grama varia até isso (m), só visual
const MAX_PATCHES := 40 # tamanho do array de manchas no shader (a tabela tem que caber)
const MAX_HOLES := 4 # buracos no chão (um por boca de túnel); o shader tem este tamanho

## Asfalto escuro e rachado e manchas de grama nas rachaduras. Com chuva ("wet"), molha: escurece, alisa (os postes e a
## lanterna brilham nele) e junta poças rasas no concreto. Só cor e aspereza, sem reflexo de tela.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
instance uniform bool rest_xz = false; // placa que saiu do chão: o desenho vem de onde ela estava (UV2)
varying vec3 wpos;
varying float model_up;
const vec3 ASPHALT = vec3(0.060, 0.064, 0.074);
const vec3 GRASS = vec3(0.035, 0.080, 0.040);
const vec3 GRASS_FLOOR = vec3(0.075, 0.150, 0.060); // grama das manchas grandes (mais clara, aparece no escuro)
const vec3 SOIL = vec3(0.040, 0.034, 0.026);
const float EDGE_JITTER = %JITTER%;
uniform vec4 patches[%MAXP%]; // x, z, raio, 0
uniform int patch_count;
uniform vec4 holes[%MAXH%]; // buracos da escada dos túneis: x mínimo, z mínimo, x máximo, z máximo
uniform int hole_count;
uniform float wet = 0.0; // 0 = seco, 1 = encharcado
const vec3 WATER = vec3(0.075, 0.095, 0.125); // a poça: cinza azulado, um pouco mais claro que o asfalto (buraco não é)
// lisa o bastante para pegar o brilho dos postes, sem virar espelho: espelho faz uma bola de luz que parece item
const float PUDDLE_ROUGH = 0.42;
const float PUDDLE_SPECULAR = 0.25;
const float CRACK_SCALE = 0.22;   // tamanho das placas (menor = placas maiores)
const float CRACK_WIDTH = 0.055;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 19.19)); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// o mesmo ruído com sorteio por número inteiro: o de seno deixa degraus quadrados, que a borda da poça mostraria
float ihash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(32768));
	uint x = (q.x * 1597334677u) ^ (q.y * 3812015801u);
	x *= 2654435761u;
	return float(x >> 8u) / 16777215.0;
}
float smooth_noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ihash(i), ihash(i + vec2(1.0, 0.0)), f.x), mix(ihash(i + vec2(0.0, 1.0)), ihash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// distância até a borda entre placas (linhas de rachadura)
float crack_edge(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g);
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	model_up = NORMAL.y;
}
void fragment() {
	if (!rest_xz) {
		for (int i = 0; i < hole_count; i++) {
			vec4 h = holes[i];
			if (wpos.x > h.x && wpos.z > h.y && wpos.x < h.z && wpos.z < h.w) {
				discard;
			}
		}
	}
	vec2 p = rest_xz ? UV2 : wpos.xz;
	float grain = vnoise(p * 2.7) * 0.5 + vnoise(p * 9.0) * 0.5;
	vec3 col = ASPHALT * (0.75 + 0.5 * grain);
	// manchas escuras grandes (óleo, remendos)
	col *= 0.82 + 0.3 * vnoise(p * 0.35);
	// rachaduras
	float e = crack_edge(p * CRACK_SCALE);
	float crack = 1.0 - smoothstep(0.0, CRACK_WIDTH, e);
	col = mix(col, col * 0.35, crack);
	// grama nas rachaduras (só onde o ruído deixa)
	float gmask = crack * smoothstep(0.50, 0.62, vnoise(p * 0.9 + 7.0));
	col = mix(col, GRASS * (0.7 + 0.6 * grain), gmask);
	// manchas grandes de grama: borda irregular por ruído
	float dmin = 100.0;
	for (int i = 0; i < %MAXP%; i++) {
		if (i >= patch_count) { break; }
		dmin = min(dmin, length(p - patches[i].xy) - patches[i].z);
	}
	dmin += (vnoise(p * 0.7) - 0.5) * 2.0 * EDGE_JITTER;
	float pmask = 1.0 - smoothstep(-0.3, 0.3, dmin);
	vec3 gcol = mix(GRASS_FLOOR, SOIL, 0.35 * smoothstep(0.55, 0.8, vnoise(p * 2.3 + 3.0))) * (0.7 + 0.6 * grain);
	col = mix(col, gcol, pmask);
	if (rest_xz && model_up < 0.7) { // a borda quebrada da placa é mais clara; o avesso é terra
		float broken = vnoise(vec2(p.x + wpos.y, p.y - wpos.y) * 7.0);
		col = model_up < -0.7 ? mix(SOIL * 0.8, SOIL * 1.6, broken) : mix(SOIL * 2.0, ASPHALT * 1.5, broken);
	}
	float rough = 0.9;
	float spec = 0.5;
	if (wet > 0.0) {
		float top = step(0.7, model_up);
		float stone = (1.0 - pmask) * top; // concreto: molha mais que a terra e é onde a água empoça
		col *= 1.0 - wet * mix(0.14, 0.24, stone);
		rough = mix(0.9, mix(0.72, 0.5, stone), wet);
		// poças de borda irregular, que crescem enquanto o chão molha
		float low = smooth_noise(p * 0.23 + 31.0) * 0.72 + smooth_noise(p * 0.9 + 5.0) * 0.28;
		float level = mix(0.82, 0.60, wet);
		float puddle = smoothstep(level, level + 0.04, low) * stone * smoothstep(0.0, 0.35, wet);
		col = mix(col, WATER, puddle * 0.7);
		rough = mix(rough, PUDDLE_ROUGH, puddle);
		spec = mix(0.5, PUDDLE_SPECULAR, puddle);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

## Terra e mato escuro para o lado de fora (só visual).
const OUTSIDE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wpos;
const vec3 DIRT = vec3(0.045, 0.040, 0.034);
const vec3 GRASS = vec3(0.028, 0.060, 0.034);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float n = vnoise(p * 0.25) * 0.6 + vnoise(p * 1.3) * 0.4;
	vec3 col = mix(DIRT, GRASS, smoothstep(0.35, 0.65, n));
	col *= 0.8 + 0.4 * vnoise(p * 6.0);
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""

var material: ShaderMaterial # o desenho do chão de dentro (as placas da terra que se abre usam o mesmo)

var wet := 0.0 # quanto o chão está molhado agora

## O quanto o chão fica molhado com a chuva nesta força: a moderada já molha bem.
static func wetness(rain_strength: float) -> float:
	return pow(clampf(rain_strength, 0.0, 1.0), 0.6)

## A chuva molha e seca o chão junto com a força (ArenaLighting).
func set_rain(rain_strength: float) -> void:
	wet = wetness(rain_strength)
	material.set_shader_parameter("wet", wet)

func build() -> void:
	var half := ArenaLayout.HALF_SIZE
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = COLLISION_LAYER
	add_child(floor_body)
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(half * 2 + EXTRA, THICKNESS, half * 2 + EXTRA)
	fshape.shape = fbox
	fshape.position.y = -THICKNESS / 2.0
	floor_body.add_child(fshape)
	var fmesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = fbox.size
	fmesh.mesh = bm
	fmesh.position.y = -THICKNESS / 2.0
	var sh := Shader.new()
	sh.code = SHADER.replace("%MAXP%", str(MAX_PATCHES)).replace("%MAXH%", str(MAX_HOLES)).replace("%JITTER%", str(PATCH_EDGE_JITTER))
	var smat := ShaderMaterial.new()
	smat.shader = sh
	material = smat
	var patches := PackedVector4Array()
	patches.resize(MAX_PATCHES)
	for i in ArenaLayout.GRASS_PATCHES.size():
		var g: Vector3 = ArenaLayout.GRASS_PATCHES[i]
		patches[i] = Vector4(g.x, g.y, g.z, 0.0)
	smat.set_shader_parameter("patches", patches)
	smat.set_shader_parameter("patch_count", ArenaLayout.GRASS_PATCHES.size())
	var holes := PackedVector4Array()
	holes.resize(MAX_HOLES)
	for i in ArenaLayout.TUNNELS.size():
		var rect := ArenaLayout.tunnel_hole_rect(ArenaLayout.TUNNELS[i])
		holes[i] = Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)
	smat.set_shader_parameter("holes", holes)
	smat.set_shader_parameter("hole_count", ArenaLayout.TUNNELS.size())
	fmesh.material_override = smat
	set_rain(0.0)
	floor_body.add_child(fmesh)
	_build_outside()

## Chão de fora: só visual, sem colisão (assim o mapa de navegação não vaza para fora da arena).
## São 4 faixas em volta do chão de dentro (e não um plano grande por baixo dele): menos pixels desenhados à toa.
func _build_outside() -> void:
	var holder := Node3D.new()
	holder.name = "OutsideGround"
	add_child(holder)
	var sh := Shader.new()
	sh.code = OUTSIDE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var inner := ArenaLayout.HALF_SIZE + EXTRA / 2.0 - OUTSIDE_OVERLAP # onde o chão de dentro termina (com uma sobra)
	var outer := OUTSIDE_SIZE / 2.0
	var band := outer - inner
	var full := OUTSIDE_SIZE
	# centro e tamanho de cada faixa: norte, sul, leste, oeste
	var strips := [
		[Vector3(0, 0, -(inner + band / 2.0)), Vector2(full, band)],
		[Vector3(0, 0, inner + band / 2.0), Vector2(full, band)],
		[Vector3(inner + band / 2.0, 0, 0), Vector2(band, inner * 2.0)],
		[Vector3(-(inner + band / 2.0), 0, 0), Vector2(band, inner * 2.0)],
	]
	for st in strips:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = st[1]
		mi.mesh = pm
		mi.material_override = mat
		mi.position = (st[0] as Vector3) + Vector3(0, OUTSIDE_Y, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
