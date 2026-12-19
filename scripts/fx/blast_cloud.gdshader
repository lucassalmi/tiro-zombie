// Todas as explosões de granada num desenho só. Cada quadrinho é uma instância; INSTANCE_CUSTOM traz:
// x = quando nasceu (relógio da nuvem, em segundos), y = sorteio da partícula, z = tipo
// (0 anel de poeira no chão, 1 fumaça, 2 fogo, 3 clarão, 4 faísca, 5 torrão de terra), w = sorteio da explosão. A idade sai de u_now, escrito pelo
// jogo, para a explosão congelar na pausa. Cor já multiplicada pela cobertura: alfa 0 soma luz (fogo),
// alfa maior que 0 cobre o que está atrás (fumaça).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float u_now = 0.0;
uniform vec3 u_ambient = vec3(0.17, 0.20, 0.27);
uniform sampler2D u_noise : filter_linear_mipmap, repeat_enable;

varying flat float v_kind;
varying float v_alpha; // opacidade da fumaça / entrada do fogo / força do clarão e da faísca
varying float v_heat;  // fumaça: brilho laranja por dentro; fogo: temperatura
varying vec3 v_tint;   // cor da fumaça e da fuligem
varying vec2 v_nuv;
varying float v_up; // altura do canto do quadrinho na tela: o topo da fumaça pega mais luz

float rnd(float s, float k) {
	return fract(sin(s * 91.345 + k * 47.853) * 43758.5453);
}

vec3 fire_ramp(float t) {
	t = clamp(t, 0.0, 1.0);
	vec3 c = mix(vec3(0.03, 0.01, 0.005), vec3(0.40, 0.05, 0.01), smoothstep(0.0, 0.25, t));
	c = mix(c, vec3(1.25, 0.30, 0.02), smoothstep(0.25, 0.55, t));
	c = mix(c, vec3(1.9, 0.75, 0.08), smoothstep(0.55, 0.85, t));
	c = mix(c, vec3(2.8, 1.9, 0.6), smoothstep(0.85, 1.0, t));
	return c;
}

void vertex() {
	float birth = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.y;
	float kind = INSTANCE_CUSTOM.z;
	float bseed = INSTANCE_CUSTOM.w;
	float t = u_now - birth;
	vec3 origin = MODEL_MATRIX[3].xyz;

	float h1 = rnd(seed, 1.0);
	float h2 = rnd(seed, 2.0);
	float h3 = rnd(seed, 3.0);
	float h4 = rnd(seed, 4.0);
	float h5 = rnd(seed, 5.0);
	float h6 = rnd(seed, 6.0);
	float h7 = rnd(seed, 7.0);
	float h8 = rnd(seed, 8.0);
	float ang = h1 * TAU;
	vec3 radial = vec3(cos(ang), 0.0, sin(ang));

	vec3 p = origin;
	vec3 vel = vec3(0.0);
	float size = 0.0;
	float life = 1.0;
	float rot = 0.0;
	v_alpha = 0.0;
	v_heat = 0.0;
	v_tint = vec3(0.13, 0.12, 0.115) * clamp(u_ambient * 1.6 + 0.08, vec3(0.25), vec3(1.0));

	float ground = min(origin.y, 0.0); // o chão é y = 0; o ensaio de abertura fica lá embaixo
	if (kind < 0.5) {
		// anel de poeira: uma chapa deitada em que o anel corre para fora até uns 5 m
		float tc = max(t, 0.0);
		life = 0.6;
		p.y = ground + 0.08;
		size = 10.4;
		v_heat = 1.0 - exp(-tc / 0.2); // raio do anel, de 0 a 1 (a borda da chapa)
		v_alpha = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.15, life, t));
	} else if (kind < 1.5) {
		// fumaça: sai um pouco depois do fogo, sobe e se espalha; parte dela fica uns 6 s
		t -= 0.12 * h8;
		float tc = max(t, 0.0);
		float stays = step(0.6, rnd(seed, 9.0));
		life = mix(mix(2.4, 3.4, h5), mix(5.0, 6.0, h5), stays);
		float r = mix(0.2, 2.1, h2) * (1.0 - exp(-tc / 0.35));
		vec3 drift = vec3(cos(bseed * TAU), 0.0, sin(bseed * TAU)) * 0.25 * tc;
		float y = 0.4 + mix(0.5, 1.5, h3) * (1.0 - exp(-tc / 0.5)) + mix(0.35, 0.22, stays) * tc;
		p += radial * r + vec3(0.0, y, 0.0) + drift;
		size = mix(1.6, 2.4, h4) * (0.45 + 0.55 * (1.0 - exp(-tc / 0.4))) + mix(0.3, 0.22, stays) * tc;
		rot = h6 * TAU + (h7 - 0.5) * 0.8 * tc;
		// vai afinando conforme se espalha: dá para ver quem ficou embaixo
		float thin = 1.0 / (1.0 + mix(0.6, 0.25, stays) * max(tc - 0.4, 0.0));
		v_alpha = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(mix(0.3, 0.6, stays) * life, life, t)) * mix(0.7, 0.85, stays) * thin;
		v_heat = 1.6 * exp(-tc * 2.0) * (1.0 - 0.6 * h2) * (1.0 - smoothstep(0.4, 0.9, tc)); // apaga junto com o fogo: senão a fumaça de noite fica rosada
	} else if (kind < 2.5) {
		// fogo
		float tc = max(t, 0.0);
		life = mix(0.65, 1.15, h5);
		float r = mix(0.2, 1.5, h2) * (1.0 - exp(-tc / 0.12));
		float y = 0.5 + mix(0.2, 1.0, h3) * (1.0 - exp(-tc / 0.15)) + 0.8 * tc;
		p += radial * r + vec3(0.0, y, 0.0);
		size = mix(1.0, 1.8, h4) * (0.5 + 0.8 * (1.0 - exp(-tc / 0.1))) * (1.0 - 0.35 * clamp(tc / life, 0.0, 1.0));
		rot = h6 * TAU + (h7 - 0.5) * 2.0 * tc;
		v_alpha = smoothstep(0.0, 0.03, t);
		v_heat = pow(clamp(1.0 - tc / life, 0.0, 1.0), 0.7) * mix(1.0, 0.8, h2);
	} else if (kind < 3.5) {
		// clarão do meio
		life = 0.14;
		float k = clamp(t / life, 0.0, 1.0);
		p += vec3(0.0, 0.6, 0.0);
		size = mix(3.6, 5.0, k);
		v_alpha = (1.0 - k) * (1.0 - k);
	} else if (kind < 4.5) {
		// faísca
		life = mix(0.3, 0.6, h5);
		float tc = max(t, 0.0);
		vec3 dir = normalize(vec3(radial.x, mix(0.35, 1.0, h3), radial.z));
		vec3 v0 = dir * mix(5.0, 11.0, h2);
		vel = v0 + vec3(0.0, -16.0, 0.0) * tc;
		p += vec3(0.0, 0.3, 0.0) + v0 * tc + vec3(0.0, -8.0, 0.0) * tc * tc;
		p.y = max(p.y, origin.y + 0.05);
		v_alpha = pow(clamp(1.0 - tc / life, 0.0, 1.0), 1.5);
	} else {
		// torrão de terra: voa em arco, cai, fica um instante e some
		life = mix(0.9, 1.4, h5);
		vec3 v0 = radial * mix(2.0, 5.5, h2) + vec3(0.0, mix(4.0, 8.0, h3), 0.0);
		float fall = (v0.y + sqrt(v0.y * v0.y + 32.0 * (p.y + 0.14 - ground))) / 16.0; // até o chão, de onde quer que estoure
		float tc = clamp(t, 0.0, fall);
		p += vec3(0.0, 0.2, 0.0) + v0 * tc + vec3(0.0, -8.0, 0.0) * tc * tc;
		p.y = max(p.y, ground + 0.06);
		size = mix(0.18, 0.38, h4);
		rot = h6 * TAU + (h7 - 0.5) * 16.0 * tc;
		v_alpha = 1.0 - smoothstep(0.7 * life, life, t);
	}

	bool alive = t >= 0.0 && t < life;
	v_kind = kind;
	v_nuv = UV * 0.6 + vec2(h7, h8) + vec2(0.0, -max(t, 0.0) * 0.12);

	vec3 vp = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec2 c = VERTEX.xy; // QuadMesh 1x1: cantos em +-0,5
	vec2 off;
	if (kind > 3.5 && kind < 4.5) {
		vec2 vv = (mat3(VIEW_MATRIX) * vel).xy;
		float len = length(vv);
		vec2 ax = len > 0.001 ? vv / len : vec2(0.0, 1.0);
		vec2 px = vec2(-ax.y, ax.x);
		off = ax * c.y * (0.08 + len * 0.035) + px * c.x * 0.07;
	} else {
		float cr = cos(rot);
		float sr = sin(rot);
		off = vec2(c.x * cr - c.y * sr, c.x * sr + c.y * cr) * size;
	}
	if (!alive) {
		off = vec2(0.0); // quadrinho sem área: não desenha nada
	}
	v_up = c.y; // cima da tela = luz
	VERTEX = vp + vec3(off, 0.0);
	if (kind < 0.5) { // deitado no chão, não de frente para a câmera
		VERTEX = (VIEW_MATRIX * vec4(p + vec3(c.x, 0.0, c.y) * (alive ? size : 0.0), 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	vec3 col = vec3(0.0);
	float a = 0.0;

	if (v_kind > 4.5) {
		// torrão: mancha escura e irregular
		float n = texture(u_noise, v_nuv * 1.7).r;
		a = (1.0 - smoothstep(0.6, 0.75, r + (n - 0.5) * 1.1)) * v_alpha;
		col = vec3(0.085, 0.058, 0.035) * clamp(u_ambient * 2.0 + 0.35, vec3(0.3), vec3(1.0)) * (0.8 + n + 0.8 * v_up) * a;
	} else if (v_kind > 3.5) {
		float m = (1.0 - smoothstep(0.0, 1.0, abs(c.x))) * (1.0 - smoothstep(0.6, 1.0, abs(c.y)));
		col = vec3(5.0, 3.6, 1.6) * m * v_alpha;
	} else if (v_kind > 2.5) {
		float m = pow(max(1.0 - r, 0.0), 2.2);
		col = vec3(5.5, 4.2, 2.4) * m * v_alpha;
	} else if (v_kind > 1.5) {
		// fogo: labaredas (o segundo ruído dá o desenho de dentro); ao esfriar vira fuligem escura
		float n = texture(u_noise, v_nuv).r;
		float n2 = texture(u_noise, v_nuv * 2.3 + vec2(0.61, 0.27)).r;
		float d = r + (n - 0.5) * 0.7;
		float m = 1.0 - smoothstep(mix(0.15, 0.4, v_heat), 1.0, d);
		float temp = v_heat - (1.0 - m) * 0.3 + (n2 - 0.5) * 0.7;
		a = m * pow(1.0 - v_heat, 1.5) * smoothstep(0.0, 0.25, v_heat) * 0.5 * v_alpha;
		col = fire_ramp(temp) * m * smoothstep(0.15, 0.5, temp) * v_alpha * 1.05 + vec3(0.02, 0.015, 0.012) * a;
	} else if (v_kind > 0.5) {
		// fumaça: cobre o que está atrás, com um brilho laranja enquanto o fogo dura
		float n = texture(u_noise, v_nuv).r;
		float n2 = texture(u_noise, v_nuv * 2.1 + vec2(0.37, 0.11)).r;
		float d = r + (n - 0.5) * 0.55 + (n2 - 0.5) * 0.25;
		float m = 1.0 - smoothstep(0.45, 1.0, d);
		a = m * v_alpha;
		vec3 base = v_tint * (0.55 + 0.9 * n2) * (1.0 + 0.7 * v_up) + vec3(1.0, 0.35, 0.05) * v_heat * clamp(1.0 - d, 0.0, 1.0);
		col = base * a;
	} else {
		// anel de poeira: faixa que some para dentro, com falhas
		float n = texture(u_noise, c * 0.9 + v_nuv * 0.2).r;
		float d = r + (n - 0.5) * 0.14;
		float m = smoothstep(v_heat - 0.35, v_heat - 0.04, d) * (1.0 - smoothstep(v_heat - 0.04, v_heat + 0.03, d));
		a = m * v_alpha * clamp(0.25 + 1.2 * n, 0.0, 1.0) * 0.75;
		col = vec3(0.42, 0.35, 0.26) * clamp(u_ambient * 2.0 + 0.25, vec3(0.25), vec3(1.0)) * a;
	}

	if (a < 0.003 && (col.r + col.g + col.b) < 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
