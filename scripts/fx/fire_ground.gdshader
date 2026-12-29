// O chão queimado do molotov: carvão com brasas nas rachaduras e uma borda irregular em brasa que se espalha
// quando a garrafa quebra e esfria no último segundo. Um quadrado por poça; INSTANCE_CUSTOM = (quando nasceu,
// quando apaga, sorteio, raio). As medidas do contorno foram calibradas num raio de 3 m e encolhem com ele.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float u_now = 0.0;
uniform sampler2D u_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D u_cell : filter_linear_mipmap, repeat_enable;
uniform vec4 u_holes[4]; // bocas de túnel: min x, min z, max x, max z
uniform float u_edge = 27.9;

varying vec2 v_p;
varying vec2 v_w;
varying flat vec4 v_data;

void vertex() {
	v_data = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_w = w.xz;
	v_p = w.xz - MODEL_MATRIX[3].xz;
}

float nz(vec2 p) {
	return texture(u_noise, p).r;
}

void fragment() {
	float birth = v_data.x;
	float death = v_data.y;
	float seed = v_data.z;
	float radius = v_data.w;
	float t = u_now - birth;
	if (t < 0.0 || u_now > death) discard;
	for (int i = 0; i < 4; i++) {
		if (v_w.x > u_holes[i].x && v_w.y > u_holes[i].y && v_w.x < u_holes[i].z && v_w.y < u_holes[i].w) discard;
	}
	if (abs(v_w.x) > u_edge || abs(v_w.y) > u_edge) discard;

	float spread = 1.0 - pow(1.0 - clamp(t / 0.35, 0.0, 1.0), 3.0);
	float R = radius * mix(0.12, 1.0, spread);
	float k = radius / 3.0;
	vec2 np = v_p / k; // o desenho do contorno é o mesmo em qualquer tamanho
	vec2 s = vec2(seed * 7.31, seed * 3.17);
	vec2 warp = vec2(nz(np * 0.11 + s), nz(np * 0.11 - s + vec2(0.37, 0.71))) - 0.5;
	float dist = (nz(np * 0.075 + warp * 0.10 + s * 2.0) - 0.5) * 1.8
			+ (nz(np * 0.20 + warp * 0.12 + s + vec2(u_now * 0.004, 0.0)) - 0.5) * 0.5
			+ (nz(np * 0.62 + s + vec2(0.0, u_now * 0.02)) - 0.5) * 0.06;
	dist = clamp(dist * k, -0.35, 0.25) * spread; // o que se vê bate com o que queima
	float e = length(v_p) - (R + dist); // > 0 fora
	float sd = e;
	if (e > 0.45) discard;

	float cool = smoothstep(death - 1.6, death, u_now);
	float rim_on = 1.0 - smoothstep(death - 0.8, death, u_now);
	float gone = smoothstep(death - 1.0, death, u_now); // some junto com a vaga; a mancha do chão fica
	float flick = 0.55 + 0.9 * nz(v_p * 0.55 + s + vec2(u_now * 0.21, -u_now * 0.16));

	// queimado: quase preto e marrom, manchado, com rachaduras acesas
	float inside = 1.0 - smoothstep(-0.05, 0.04, sd);
	float m1 = nz(v_p * 0.42 + s);
	float m2 = nz(v_p * 1.3 + s * 3.0);
	vec3 char_col = mix(vec3(0.004, 0.0025, 0.002), vec3(0.048, 0.022, 0.011), smoothstep(0.35, 0.75, m1 * 0.6 + m2 * 0.4));
	float cell = texture(u_cell, v_p * 0.23 + warp * 0.12 + s).r;
	float crack = 1.0 - smoothstep(0.0, 0.11, cell);
	float patch_ = smoothstep(0.5, 0.72, nz(v_p * 0.2 - s + vec2(u_now * 0.018, u_now * 0.011)));
	float near_rim = exp(min(sd, 0.0) / 0.2);
	vec3 ember = vec3(0.85, 0.11, 0.006) * crack * (patch_ * 0.45 + near_rim * 0.75) * flick;
	ember += vec3(0.3, 0.03, 0.002) * smoothstep(0.62, 0.82, m2) * (patch_ * 0.5 + near_rim * 0.8) * flick;
	ember *= (1.0 - 0.85 * cool) * (1.0 - gone);
	float char_a = inside * mix(0.86, 0.96, m2) * (1.0 - gone) * smoothstep(0.0, 0.1, t);

	// beirada: miolo amarelo-branco, laranja e um halo vermelho
	float core = exp(-pow(sd / 0.012, 2.0));
	float orange = exp(-abs(sd) / 0.026);
	float halo = exp(-abs(sd) / 0.08) * (1.0 - smoothstep(0.27, 0.42, e));
	vec3 rim = vec3(2.0, 1.15, 0.3) * core * smoothstep(0.5, 1.15, flick)
			+ vec3(1.35, 0.33, 0.015) * orange * (0.35 + 0.65 * flick)
			+ vec3(0.22, 0.018, 0.0) * halo;
	rim = mix(rim, rim * vec3(0.45, 0.18, 0.1), cool) * rim_on;

	ALBEDO = char_col * char_a + ember * inside + rim;
	ALPHA = char_a;
}
