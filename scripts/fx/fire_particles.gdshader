// Processo das partículas do molotov: um emissor só para as 3 poças. Cada partícula pertence a uma vaga e,
// quando morre, renasce sozinha num ponto sorteado pela GDScript (u_spots), então não precisa de restart().
shader_type particles;
render_mode keep_data;

uniform float u_now = 0.0;
uniform vec4 u_pool[3];      // x, z, quando nasceu, quando apaga (vaga livre: nasce 1e9, apaga 0)
uniform float u_radius[3];
uniform float u_pool_y[3];
uniform sampler2D u_spots : filter_nearest; // uma linha por vaga: x, z, tamanho
uniform int u_smoke = 6;     // quantas de cada tipo por poça
uniform int u_flame = 64;
uniform int u_ember = 40;
uniform int u_clump_spots = 128; // colunas de u_spots: moitas e depois beira
uniform int u_rim_spots = 32;

float h(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

void which(int i, out int kind, out int slot) {
	if (i < u_smoke * 3) { kind = 0; slot = i % 3; }
	else if (i < (u_smoke + u_flame) * 3) { kind = 1; slot = (i - u_smoke * 3) % 3; }
	else { kind = 2; slot = (i - (u_smoke + u_flame) * 3) % 3; }
}

void start() {
	CUSTOM = vec4(0.0, 1.0, -100000.0, 0.0);
	TRANSFORM = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0, -50.0, 0.0, 1.0));
	VELOCITY = vec3(0.0);
}

void process() {
	int kind; int slot;
	which(int(INDEX), kind, slot);
	vec4 pool = u_pool[slot];
	float birth = pool.z;
	float death = pool.w;
	float radius = u_radius[slot];
	bool on = u_now >= birth && u_now < death;
	uint base = uint(INDEX) * 7919u + uint(floor(u_now * 977.0));
	float spawn = CUSTOM.z;
	float seed = CUSTOM.w;
	float life = kind == 0 ? mix(1.8, 2.8, seed) : (kind == 1 ? mix(0.6, 1.15, seed) : mix(0.6, 1.7, seed));
	float age = (u_now - spawn) / life;
	bool stale = spawn < birth - 0.001; // poca nova nesta vaga
	if (on && (stale || age >= 1.0)) {
		seed = h(base + 1u);
		float r2 = h(base + 2u);
		float r3 = h(base + 3u);
		float r4 = h(base + 4u);
		bool rim = h(base + 5u) < (kind == 2 ? 0.45 : (kind == 1 ? 0.12 : 0.0));
		int col = rim ? u_clump_spots + int(r2 * (float(u_rim_spots) - 0.001)) : int(r2 * (float(u_clump_spots) - 0.001));
		vec4 spot = texelFetch(u_spots, ivec2(col, slot), 0);
		life = kind == 0 ? mix(1.8, 2.8, seed) : (kind == 1 ? mix(0.6, 1.15, seed) : mix(0.6, 1.7, seed));
		float d = length(spot.xy - pool.xy) / max(radius, 0.01);
		float delay = d * 0.35; // o fogo corre do meio para a beira
		// na primeira leva as idades ficam espalhadas, para nao morrerem todas juntas
		spawn = stale ? birth + delay - (kind == 0 ? -r3 * 0.8 : r3 * life * 0.6) : u_now;
		spawn = max(spawn, birth);
		CUSTOM.z = spawn;
		CUSTOM.w = seed;
		CUSTOM.x = float(kind);
		TRANSFORM[3].xyz = vec3(spot.x, u_pool_y[slot] + 0.05, spot.y);
		if (kind == 0) {
			TRANSFORM[3].y = u_pool_y[slot] + 0.7;
			VELOCITY = vec3(0.25 + (r3 - 0.5) * 0.3, mix(0.7, 1.1, r4), (r2 - 0.5) * 0.2);
			COLOR = vec4(mix(0.5, 1.0, r3), 0.0, 0.0, 1.0);
		} else if (kind == 1) {
			float big = spot.z; // os da beirada tem tamanho 0,5
			float tall = mix(0.65, 1.35, r4 * r4) * big;
			float hot = clamp(1.35 - d * 1.6, 0.0, 1.0); // miolo amarelo, beirada laranja e vermelha
			COLOR = vec4(tall * 0.5 + 0.26, tall, hot, 1.0);
			VELOCITY = vec3(mix(0.08, 0.25, r3) * big, mix(0.15, 0.45, r4) * big, (h(base + 6u) - 0.5) * 0.08);
		} else {
			TRANSFORM[3].y = u_pool_y[slot] + 0.1 + r4 * 0.4;
			VELOCITY = vec3((r3 - 0.5) * 1.0, mix(0.4, 2.2, r4 * r4), (h(base + 6u) - 0.5) * 1.0);
			COLOR = vec4(mix(0.03, 0.075, h(base + 7u)), 0.0, 0.0, 1.0);
		}
		age = (u_now - spawn) / life;
	}
	CUSTOM.y = age;
	bool shown = on && !stale || on && CUSTOM.z >= birth;
	shown = shown && age >= 0.0 && age < 1.0;
	vec2 size = vec2(0.0);
	if (shown) {
		float ending = smoothstep(death - 1.2, death, u_now);
		float p = TRANSFORM[3].x * 2.1 + TRANSFORM[3].z * 1.7;
		if (kind == 0) {
			size = vec2(COLOR.x * mix(0.6, 1.5, age));
		} else if (kind == 1) {
			float env = smoothstep(0.0, 0.25, age) * (1.0 - 0.55 * smoothstep(0.55, 1.0, age));
			size = vec2(COLOR.x * (0.8 + 0.2 * env), COLOR.y * env) * (1.0 - 0.65 * ending);
			VELOCITY.x += sin(u_now * 5.0 + p) * 0.8 * DELTA;
		} else {
			size = vec2(COLOR.x) * (1.0 - ending);
			// redemoinho das fagulhas
			vec3 q = TRANSFORM[3].xyz;
			VELOCITY.x += (sin(q.y * 3.1 + u_now * 2.3 + seed * 6.28) + sin(q.z * 2.3 - u_now * 1.7)) * 1.8 * DELTA;
			VELOCITY.z += (cos(q.y * 2.7 - u_now * 2.9 + seed * 9.0) + cos(q.x * 2.1 + u_now * 1.3)) * 1.4 * DELTA;
			VELOCITY.y += 0.35 * DELTA;
		}
	}
	TRANSFORM[0] = vec4(size.x, 0.0, 0.0, 0.0);
	TRANSFORM[1] = vec4(0.0, size.y, 0.0, 0.0);
	TRANSFORM[2] = vec4(0.0, 0.0, size.x, 0.0);
	if (!on) VELOCITY = vec3(0.0);
}
