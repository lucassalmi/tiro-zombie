// O fogo do molotov num desenho só (poças e corpos). INSTANCE_CUSTOM: x = quando nasceu (relógio do fogo),
// y = sorteio, z = tipo (0 fumaça, 1 labareda no chão, 2 labareda no corpo, 3 caco de vidro, 4 fagulha,
// 5 clarão, 6 o combustível queimando deitado no chão), w = quando apaga. A posição de cada quadrinho é a da própria instância. Cor já multiplicada
// pela cobertura: alfa baixo soma luz (fogo), alfa maior cobre o que está atrás (fumaça).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://scripts/fx/fire_ramp.gdshaderinc"

uniform float u_now = 0.0;
uniform vec3 u_ambient = vec3(0.17, 0.20, 0.27);
uniform sampler2D u_noise : filter_linear_mipmap, repeat_enable;

varying flat float v_kind;
varying flat float v_seed;
varying float v_alpha;
varying float v_age;   // fagulha e fumaça: onde está no ciclo
varying vec2 v_c;      // x de -1 a 1, y de 0 (base) a 1 (ponta)

float rnd(float s, float k) {
	return fract(sin(s * 91.345 + k * 47.853) * 43758.5453);
}

void vertex() {
	float birth = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.y;
	float kind = INSTANCE_CUSTOM.z;
	float death = INSTANCE_CUSTOM.w;
	float t = u_now - birth;
	float h1 = rnd(seed, 1.0);
	float h2 = rnd(seed, 2.0);
	float h3 = rnd(seed, 3.0);
	float h4 = rnd(seed, 4.0);

	vec3 p = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(0.0);
	float anchor = 0.5; // quanto do quadrinho fica acima do ponto (0,5 = no meio)
	v_alpha = 0.0;
	v_age = 0.0;
	bool alive = t >= 0.0 && u_now < death;
	float ending = smoothstep(death - 1.0, death, u_now); // no último segundo baixa e apaga
	float grow = smoothstep(0.0, 0.12, t);

	if (kind < 0.5) {
		// fumaça fina e escura que sobe em ciclos
		float period = mix(2.0, 3.0, h1);
		float ph = fract(t / period + h2);
		v_age = ph;
		p.y += 0.5 + ph * 2.8;
		p.x += sin(h3 * TAU + ph * 2.0) * 0.45 * ph + 0.25 * ph;
		p.z += cos(h4 * TAU + ph * 1.7) * 0.35 * ph;
		size = vec2(mix(0.6, 1.7, ph));
		v_alpha = smoothstep(0.0, 0.2, ph) * (1.0 - smoothstep(0.55, 1.0, ph)) * smoothstep(0.1, 0.5, t) * (1.0 - 0.7 * ending);
		alive = alive && t > period * fract(1.0 - h2) * 0.5;
	} else if (kind < 2.5) {
		// labareda: altura própria, lambendo (poucas altas, muitas baixas)
		bool body = kind > 1.5;
		float h = body ? mix(0.35, 0.68, h1) : mix(0.3, 1.45, h1 * h1 * h1);
		float lick = 0.78 + 0.22 * sin(u_now * mix(6.0, 12.0, h2) + h3 * TAU) + 0.14 * sin(u_now * 19.0 + h4 * TAU);
		h *= lick * grow * (1.0 - 0.75 * ending);
		size = vec2(h * (body ? 0.7 : 0.72) + 0.22, h);
		anchor = body ? 0.3 : 0.12;
		v_alpha = grow * (1.0 - smoothstep(0.55, 1.0, ending));
	} else if (kind < 3.5) {
		// caco de vidro voando
		float life = mix(0.45, 0.75, h1);
		float tc = clamp(t, 0.0, life);
		float ang = h2 * TAU;
		p += vec3(cos(ang), 0.0, sin(ang)) * mix(1.5, 4.5, h3) * tc + vec3(0.0, 0.12 + mix(2.0, 4.0, h4) * tc - 8.0 * tc * tc, 0.0);
		p.y = max(p.y, 0.03);
		size = vec2(mix(0.03, 0.08, h4));
		v_alpha = 1.0;
		alive = t >= 0.0 && t < life;
	} else if (kind < 4.5) {
		// fagulha que sobe
		float period = mix(0.7, 1.7, h1);
		float ph = fract(t / period + h2);
		v_age = ph;
		p.y += 0.2 + ph * mix(1.4, 2.8, h3);
		p.x += sin(u_now * mix(2.0, 5.0, h4) + h1 * TAU) * 0.18 * ph;
		p.z += cos(u_now * mix(2.0, 5.0, h3) + h2 * TAU) * 0.18 * ph;
		size = vec2(mix(0.035, 0.07, h4));
		v_alpha = (1.0 - smoothstep(0.6, 1.0, ph)) * (1.0 - ending);
	} else if (kind > 5.5) {
		// combustível queimando: chapa deitada no chão
		size = vec2(mix(1.3, 2.2, h1) * grow * (1.0 - 0.35 * ending));
		v_alpha = grow * (1.0 - smoothstep(0.4, 1.0, ending));
		p.y = 0.04 + 0.02 * h2;
	} else {
		// clarão de quando quebra
		float life = 0.2;
		float k = clamp(t / life, 0.0, 1.0);
		p.y += 0.4;
		size = vec2(mix(2.6, 5.0, k));
		v_alpha = (1.0 - k) * (1.0 - k);
		alive = t >= 0.0 && t < life;
	}

	v_kind = kind;
	v_seed = seed;
	vec2 c = VERTEX.xy; // QuadMesh 1x1: cantos em +-0,5
	v_c = vec2(c.x * 2.0, c.y + 0.5);
	vec2 off = vec2(c.x * size.x, (c.y + 0.5 - anchor) * size.y);
	if (!alive) {
		off = vec2(0.0); // quadrinho sem área: não desenha nada
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(off, 0.0);
	if (kind > 4.5 && kind < 5.5) {
		VERTEX *= 1.0 - size.x * 0.6 / length(VERTEX); // clarão puxado para a câmera: o chão não corta numa linha reta
	}
	if (kind > 5.5) { // deitado, não de frente para a câmera
		float turn = h3 * TAU;
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (alive ? c * size.x : vec2(0.0));
		VERTEX = (VIEW_MATRIX * vec4(p + vec3(q.x, 0.0, q.y), 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = vec3(0.0);
	float a = 0.0;
	vec2 c = vec2(v_c.x, v_c.y * 2.0 - 1.0);
	float r = length(c);

	if (v_kind < 0.5) {
		float n = texture(u_noise, v_c * 0.35 + vec2(v_seed, v_seed * 3.7 - u_now * 0.08)).r;
		float m = 1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.9);
		a = m * v_alpha * 0.26;
		vec3 glow = vec3(0.35, 0.10, 0.02) * (1.0 - smoothstep(0.0, 0.35, v_age));
		col = (vec3(0.05, 0.045, 0.042) * clamp(u_ambient * 2.0 + 0.25, vec3(0.25), vec3(1.0)) + glow) * a;
	} else if (v_kind < 2.5) {
		float y = v_c.y;
		float n = texture(u_noise, vec2(v_c.x * 0.3 + v_seed * 5.0, y * 0.6 - u_now * 1.6 + v_seed)).r;
		float n2 = texture(u_noise, vec2(v_c.x * 0.75 + v_seed * 2.0, y * 1.4 - u_now * 2.7)).r;
		float x = v_c.x + (n - 0.5) * 2.0 * y + (n2 - 0.5) * 0.7; // a ponta balança mais que a base
		float width = sqrt(clamp(y * 2.6, 0.0, 1.0)) * (1.0 - y * y) * 0.9;
		float m = 1.0 - smoothstep(width * 0.1, width * 1.15 + 0.03, abs(x));
		m *= 1.0 - smoothstep(0.4, 1.0, y + (n2 - 0.5) * 1.3); // línguas que se soltam na ponta
		float temp = 0.93 - y * 0.62 - abs(x) * 0.35 + (n - 0.5) * 0.6 + (n2 - 0.5) * 0.25;
		col = fire_ramp(temp) * m * v_alpha * 0.58;
		a = m * v_alpha * 0.34;
	} else if (v_kind < 3.5) {
		float m = 1.0 - smoothstep(0.5, 1.0, abs(c.x) + abs(c.y));
		col = vec3(1.2, 1.7, 1.3) * m * v_alpha;
		a = m * 0.5;
	} else if (v_kind > 5.5) {
		// manchas de brasa que se mexem, com buracos escuros
		float n = texture(u_noise, v_c * 0.6 + vec2(v_seed * 7.0 + u_now * 0.11, v_seed * 3.0 - u_now * 0.07)).r;
		float n2 = texture(u_noise, v_c * 1.4 + vec2(-u_now * 0.23, v_seed + u_now * 0.17)).r;
		float m = 1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 1.2);
		float temp = 0.18 + (n2 - 0.35) * 1.5 + (n - 0.5) * 0.6;
		col = fire_ramp(temp) * m * v_alpha * 0.55;
		a = m * v_alpha * 0.45;
	} else if (v_kind < 4.5) {
		float m = 1.0 - smoothstep(0.3, 1.0, r);
		col = fire_ramp(0.95 - v_age * 0.5) * 2.2 * m * v_alpha;
	} else {
		float m = pow(max(1.0 - r, 0.0), 2.0);
		col = vec3(4.5, 2.6, 0.9) * m * v_alpha;
	}

	if (a < 0.003 && (col.r + col.g + col.b) < 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
