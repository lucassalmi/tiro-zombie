class_name ArenaGround
extends Node3D
## Chão da arena: corpo sólido (camada 1) com o desenho do piso.

const COLLISION_LAYER := 1
const EXTRA := 4.0 # quanto o chão passa de cada lado dos muros (somado ao tamanho total)
const THICKNESS := 1.0

const OUTSIDE_SIZE := 220.0 # lado do chão visual de fora (sem colisão)
const OUTSIDE_Y := -0.02 # um pouco abaixo do chão de dentro (evita brilho duplo na emenda)

## Asfalto escuro e rachado, faixas de rua apagadas e manchas de grama nas rachaduras.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wpos;
const vec3 ASPHALT = vec3(0.060, 0.064, 0.074);
const vec3 GRASS = vec3(0.035, 0.080, 0.040);
const vec3 PAINT = vec3(0.34, 0.30, 0.13);
const float CRACK_SCALE = 0.22;   // tamanho das placas (menor = placas maiores)
const float CRACK_WIDTH = 0.055;
const float LANE_HALF_WIDTH = 0.11;
const float LANE_DASH = 3.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 19.19)); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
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
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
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
	// faixas de rua apagadas
	float lane_x = step(abs(p.x), LANE_HALF_WIDTH) * step(fract(p.y / LANE_DASH), 0.55);
	float lane_z = step(abs(p.y), LANE_HALF_WIDTH) * step(fract(p.x / LANE_DASH), 0.55);
	float worn = smoothstep(0.35, 0.75, vnoise(p * 3.1));
	col = mix(col, PAINT * 0.5, max(lane_x, lane_z) * worn * 0.8);
	ALBEDO = col;
	ROUGHNESS = 0.9;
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
	sh.code = SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fmesh.material_override = smat
	floor_body.add_child(fmesh)
	_build_outside()

## Chão de fora: só visual, sem colisão (assim o mapa de navegação não vaza para fora da arena).
func _build_outside() -> void:
	var holder := Node3D.new()
	holder.name = "OutsideGround"
	add_child(holder)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(OUTSIDE_SIZE, OUTSIDE_SIZE)
	mi.mesh = pm
	var sh := Shader.new()
	sh.code = OUTSIDE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mi.material_override = mat
	mi.position.y = OUTSIDE_Y
	holder.add_child(mi)
