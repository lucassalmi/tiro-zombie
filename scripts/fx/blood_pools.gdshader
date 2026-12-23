shader_type spatial;
// As manchas de sangue no chão (ver blood_pools.gd). A altura do atlas diz quando cada ponto é alcançado; perto da
// beirada a superfície é arredondada como a de um líquido. Não escreve profundidade e não acende sozinho.
render_mode blend_mix, depth_draw_never, cull_back;

#include "res://scripts/fx/blood_light.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable; // r: altura, gb: para onde sobe
uniform vec2 grid = vec2(4.0, 2.0);
uniform float edge = 0.2; // altura que ainda desenha com o nível cheio
uniform vec3 wet_color : source_color;
uniform vec3 thin_color : source_color; // a beirada rala, um pouco mais viva
uniform vec3 dry_color : source_color;
uniform float wet_rough = 0.25;
uniform float dry_rough = 0.9;

const float BEAD = 0.22; // largura (em altura) da beirada arredondada

varying vec2 local; // o ponto no quadrado de lado 1
varying flat vec4 cuts; // as duas retas do corte
varying flat vec3 state; // nível, quanto secou, desenho
varying vec2 world_xz;

void vertex() {
	local = VERTEX.xz;
	cuts = COLOR;
	state = INSTANCE_CUSTOM.xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
	UV = (UV + vec2(mod(state.z, grid.x), floor(state.z / grid.x + 0.001))) / grid;
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// 1 do lado de cá da reta, 0 do outro, com a borda macia
float kept(vec2 line) {
	float len = length(line);
	if (len < 0.0001) {
		return 1.0;
	}
	return 1.0 - smoothstep(-0.012, 0.0, (dot(local, line) - len * len) / len);
}

void fragment() {
	vec3 t = texture(atlas, UV).rgb;
	float cut = 1.0 - state.x * (1.0 - edge);
	float soft = max(fwidth(t.r), 0.02);
	float over = t.r - cut;
	float cover = smoothstep(-soft, soft, over) * kept(cuts.xy) * kept(cuts.zw);
	float dry = state.y;
	float thick = clamp(over / 0.35, 0.0, 1.0);
	// a beirada arredondada e uma ondulação leve, para a luz não bater igual em tudo
	vec2 slope = t.gb * 2.0 - 1.0;
	float rim = 1.0 - clamp(over / BEAD, 0.0, 1.0);
	vec2 q = world_xz * 8.0;
	vec2 ripple = vec2(sin(q.x + 1.7 * sin(q.y * 0.8)), sin(q.y * 1.1 + 1.3 * sin(q.x * 0.9)));
	vec2 tilt = -slope * rim * rim * mix(1.3, 0.35, dry) + ripple * mix(0.11, 0.04, dry);
	NORMAL = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y);
	vec3 wet = mix(thin_color, wet_color, smoothstep(0.0, 0.8, thick));
	// seca: escura e marrom, com a marca da beirada um pouco mais forte
	vec3 old = dry_color * mix(0.72, 1.0, clamp(abs(over - 0.08) / 0.1, 0.0, 1.0));
	ALBEDO = mix(wet, old, dry);
	ALPHA = cover * mix(0.82, mix(0.96, 0.9, dry), thick);
	ROUGHNESS = mix(wet_rough, dry_rough, dry);
	SPECULAR = mix(0.5, 0.2, dry);
	gloss = 1.0 - dry;
}
