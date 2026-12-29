// Estouro do estourador: cada quadrinho é uma coisa (anel de esporos, gosma, pedaço, fumo, clarão) e se move
// pela idade. u_now vem do jogo, então a pausa para tudo. INSTANCE_CUSTOM = (nascimento, sorteio, tipo, semente).
shader_type spatial;
// fog_disabled: com alfa pré-multiplicado a névoa pintaria o quadrado inteiro.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D u_noise : filter_linear_mipmap, repeat_enable;
uniform float u_now = 0.0;
uniform float u_cloud_life = 2.5;
uniform vec3 u_ambient = vec3(0.5);

const int RING = 0;
const int GOO = 1;
const int CHUNK = 2;
const int CLOUD = 3;
const int FLASH = 4;
const float GRAVITY = 9.8;

varying flat float v_kind;
varying flat float v_age;
varying flat float v_rand;
varying flat float v_life;

float h(float n) {
	return fract(sin(n * 91.17 + 3.7) * 43758.5453);
}

void vertex() {
	float birth = INSTANCE_CUSTOM.r;
	float r = INSTANCE_CUSTOM.g;
	int kind = int(INSTANCE_CUSTOM.b + 0.5);
	float age = u_now - birth;
	float a = h(r + INSTANCE_CUSTOM.a) * TAU;
	float b = h(r * 7.0 + INSTANCE_CUSTOM.a);
	float c = h(r * 13.0 + INSTANCE_CUSTOM.a);
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	vec3 at = vec3(0.0);
	float size = 0.0;
	float life = 1.0;
	bool flat_on_floor = false;
	if (kind == RING) { // esporos rente ao chão, abrindo e freando
		life = 0.7 + 0.5 * b;
		at = dir * (0.3 + (1.3 + 0.7 * c) * (1.0 - exp(-age * 5.0)));
		at.y = 0.08 + 0.3 * b * min(age * 2.0, 1.0);
		size = 0.2 + 0.35 * c + age * 0.3;
	} else if (kind == GOO) { // jato de gosma: sobe, cai e gruda
		float up = 2.0 + 5.0 * b;
		float side = 0.8 + 3.4 * c;
		life = 0.9 + 0.5 * h(r * 3.0);
		float fall = (up + sqrt(up * up + 2.0 * GRAVITY * 1.0)) / GRAVITY;
		float t = min(age, fall);
		at = dir * side * t;
		at.y = max(1.0 + up * t - 0.5 * GRAVITY * t * t, 0.03);
		flat_on_floor = age >= fall;
		size = flat_on_floor ? 0.18 + 0.26 * b : 0.1 + 0.12 * c;
	} else if (kind == CHUNK) {
		float up = 2.5 + 3.5 * c;
		life = 1.3;
		float fall = (up + sqrt(up * up + 2.0 * GRAVITY * 1.0)) / GRAVITY;
		float t = min(age, fall);
		at = dir * (1.0 + 2.2 * b) * t;
		at.y = max(1.0 + up * t - 0.5 * GRAVITY * t * t, 0.06);
		size = 0.09 + 0.12 * b;
	} else if (kind == CLOUD) { // a nuvem que fica enquanto o dano dura
		life = u_cloud_life + 0.35 * b;
		float spread = sqrt(b) * 1.35 * (1.0 - exp(-age * 4.0));
		at = dir * spread;
		at.y = 0.45 + 0.75 * c + age * (0.12 + 0.2 * h(r * 5.0));
		size = (0.7 + 0.6 * c) * (0.45 + 0.55 * (1.0 - exp(-age * 5.0))) + age * 0.1;
	} else {
		life = 0.14;
		at = vec3(0.0, 1.0, 0.0);
		size = 2.0 * (0.5 + age * 5.0);
	}
	v_kind = float(kind);
	v_age = age;
	v_rand = r;
	v_life = life;
	if (age < 0.0 || age > life) {
		size = 0.0;
	}
	vec3 world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up_v = INV_VIEW_MATRIX[1].xyz;
	if (flat_on_floor) {
		right = vec3(1.0, 0.0, 0.0);
		up_v = vec3(0.0, 0.0, -1.0);
	}
	world += (right * VERTEX.x + up_v * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	int kind = int(v_kind + 0.5);
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float n = texture(u_noise, UV * 0.9 + vec2(v_rand * 7.0, v_rand * 3.0 - v_age * 0.05)).r;
	float light = 0.3 + min(dot(u_ambient, vec3(0.333)) * 1.1, 0.75); // de noite o fumo não brilha
	float left = 1.0 - v_age / v_life;
	vec3 color;
	float alpha;
	float add = 0.0;
	if (kind == RING || kind == CLOUD) { // verde sujo e amarelado, diferente do cuspe do Rei
		float soft = smoothstep(1.0, 0.25, d + (n - 0.5) * 0.9);
		color = mix(vec3(0.022, 0.028, 0.002), vec3(0.17, 0.18, 0.012), n) * light;
		alpha = soft * (kind == CLOUD ? 0.68 * smoothstep(0.0, 0.16, left) * min(v_age * 9.0, 1.0) : 0.5 * left);
	} else if (kind == GOO) {
		float blob = smoothstep(0.85, 0.65, d + (n - 0.5) * 1.6);
		color = mix(vec3(0.035, 0.035, 0.003), vec3(0.22, 0.21, 0.02), smoothstep(0.35, 0.8, n)) * light;
		alpha = blob * smoothstep(0.0, 0.3, left);
	} else if (kind == CHUNK) {
		float blob = smoothstep(0.85, 0.65, d + (n - 0.5) * 1.1); // beira torta: carne, não bolinha
		color = mix(vec3(0.05, 0.004, 0.003), vec3(0.24, 0.025, 0.015), smoothstep(0.3, 0.75, n)) * light;
		alpha = blob * smoothstep(0.0, 0.25, left);
	} else {
		color = vec3(0.0);
		alpha = 0.0;
		add = smoothstep(1.0, 0.0, d) * left * 0.45;
	}
	if (alpha + add < 0.004) {
		discard;
	}
	ALBEDO = color * alpha + vec3(0.45, 0.55, 0.06) * add;
	ALPHA = clamp(alpha + add * 0.001, 0.0, 1.0);
}
