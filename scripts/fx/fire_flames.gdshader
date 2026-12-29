// Desenho das partículas do molotov: fumaça, labareda (ruído que sobe e se rasga) e fagulha, sempre de frente
// para a câmera. INSTANCE_CUSTOM: x = tipo, y = idade de 0 a 1, w = sorteio. COLOR.z = quão quente.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://scripts/fx/fire_ramp.gdshaderinc"

uniform float u_now = 0.0;
uniform vec3 u_ambient = vec3(0.17, 0.20, 0.27);
uniform sampler2D u_noise : filter_linear_mipmap, repeat_enable;

varying flat float v_kind;
varying flat float v_seed;
varying flat float v_age;
varying flat float v_hot;
varying vec2 v_c; // x -1..1, y 0 (base) .. 1 (ponta)

void vertex() {
	v_kind = INSTANCE_CUSTOM.x;
	v_age = INSTANCE_CUSTOM.y;
	v_seed = INSTANCE_CUSTOM.w;
	v_hot = COLOR.z;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec2 c = VERTEX.xy;
	v_c = vec2(c.x * 2.0, c.y + 0.5);
	float anchor = v_kind > 0.5 && v_kind < 1.5 ? 0.14 : 0.5;
	vec2 off = vec2(c.x * size.x, (c.y + 0.5 - anchor) * size.y);
	if (v_kind > 0.5 && v_kind < 1.5) {
		off.x += off.y * (0.12 + 0.1 * sin(u_now * 1.3 + o.x * 0.7 + o.z)); // o vento deita as linguas
	}
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(off, 0.0);
	if (v_kind > 0.5 && v_kind < 1.5) {
		// puxa para a camera sem mudar o tamanho na tela: o chao nao corta a base numa linha reta
		VERTEX *= 1.0 - min(size.y * 0.45, 0.6) / length(VERTEX);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float nz(vec2 p) {
	return texture(u_noise, p).r;
}

void fragment() {
	vec3 col = vec3(0.0);
	float a = 0.0;
	vec2 c = vec2(v_c.x, v_c.y * 2.0 - 1.0);
	float r = length(c);
	if (v_kind < 0.5) {
		float n = nz(v_c * 0.45 + vec2(v_seed, v_seed * 3.7 - u_now * 0.08));
		float m = (1.0 - smoothstep(0.2, 1.0, r + (n - 0.5) * 1.3)) * smoothstep(0.0, 0.2, v_age) * (1.0 - smoothstep(0.5, 1.0, v_age));
		a = m * 0.22;
		vec3 glow = vec3(0.30, 0.08, 0.015) * (1.0 - smoothstep(0.0, 0.45, v_age));
		col = (vec3(0.04, 0.035, 0.033) * clamp(u_ambient * 2.0 + 0.25, vec3(0.25), vec3(1.0)) + glow) * a;
	} else if (v_kind < 1.5) {
		float y = v_c.y;
		float t = u_now * 1.0;
		float w1 = nz(vec2(v_c.x * 0.15 + v_seed * 5.0, y * 0.20 - t * 0.55 + v_seed));
		float w2 = nz(vec2(v_c.x * 0.40 + v_seed * 2.0 + (w1 - 0.5) * 0.3, y * 0.34 - t * 1.05));
		float x = v_c.x + (w1 - 0.5) * 2.0 * y + (w2 - 0.5) * 0.85 * (y + 0.2);
		float width = 0.88 * pow(clamp(1.0 - y, 0.0, 1.0), 0.9) * smoothstep(-0.02, 0.24, y);
		float body = 1.0 - clamp(abs(x) / max(width, 0.001), 0.0, 1.0);
		// linguas: o ruido que sobe (esticado em pe) come a chama, mais em cima
		float lick = nz(vec2(x * 0.46 + v_seed * 3.0, y * 0.25 - t * 1.35));
		float heat = body * 1.3 + (lick - 0.52) * 2.6 * (0.3 + y) - y * 0.25;
		float m = smoothstep(0.03, 0.30, heat);
		m *= smoothstep(0.02, 0.2, y) * (1.0 - smoothstep(0.82, 1.0, y)) * (1.0 - smoothstep(0.72, 0.98, abs(v_c.x)));
		m *= smoothstep(0.0, 0.14, v_age) * (1.0 - smoothstep(0.65, 1.0, v_age));
		float temp = 0.12 + heat * 0.38 + v_hot * 0.32 - y * 0.24 - v_age * 0.14 + (w2 - 0.5) * 0.3;
		col = fire_ramp(temp) * m * 0.72;
		a = m * 0.52;
	} else {
		float m = 1.0 - smoothstep(0.25, 1.0, r);
		float fade = 1.0 - smoothstep(0.6, 1.0, v_age);
		float tw = 0.7 + 0.3 * sin(u_now * 23.0 + v_seed * 40.0);
		col = fire_ramp(0.9 - v_age * 0.45) * 1.9 * m * fade * tw;
	}
	if (a < 0.003 && (col.r + col.g + col.b) < 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
