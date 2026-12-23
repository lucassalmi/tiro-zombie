// O clarão do cano: miolo branco-quente e borda laranja. COLOR.r = 1 é uma estrela de u_spikes pontas;
// 0 é uma labareda que sai da boca (UV.x = 0): cone estreito (u_fan = 0) ou leque que abre (u_fan = 1).
shader_type spatial;
// sem neblina: somada na chapa inteira, ela pintava um quadrado cinza em volta do clarão
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float u_spikes = 4.0;
uniform float u_fan = 0.0;

const vec3 EDGE = vec3(2.8, 1.0, 0.18);
const vec3 CORE = vec3(5.5, 4.8, 3.4);

varying flat float v_seed;

void vertex() {
	v_seed = fract(MODEL_MATRIX[3].x * 7.13 + MODEL_MATRIX[3].z * 3.71 + floor(TIME * 60.0) * 0.618);
}

void fragment() {
	float m;
	float core;
	if (COLOR.r > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		float reach = 0.28 + 0.72 * pow(abs(cos(a * u_spikes * 0.5)), 8.0);
		m = 1.0 - smoothstep(reach * 0.35, reach, r);
		core = exp(-r * r * 16.0);
	} else {
		float u = clamp(UV.x, 0.0, 1.0); // fora da chapa o pow daria número inválido (risco pontilhado)
		float v = abs(UV.y * 2.0 - 1.0);
		float cone = sin(PI * pow(u, 0.55)) * 0.85 + 0.15 * (1.0 - u);
		float width = mix(cone, mix(0.18, 1.0, u), u_fan);
		float tongues = 1.0 - 0.4 * abs(sin((UV.y * 2.0 - 1.0) * 9.0 + v_seed * TAU)) * u_fan;
		m = (1.0 - smoothstep(width * 0.35, width, v)) * (1.0 - smoothstep(tongues * 0.45, tongues, u));
		core = (1.0 - smoothstep(0.0, width * 0.45, v)) * (1.0 - smoothstep(0.1, 0.5, u));
	}
	ALBEDO = mix(EDGE, CORE, core) * m;
}
