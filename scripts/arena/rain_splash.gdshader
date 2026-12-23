shader_type spatial;
// Um respingo de chuva no chão (Rain): a batida, um anel fraco que abre e umas gotículas saltando. Cada vez nasce num lugar novo, preso ao mundo.
// INSTANCE_CUSTOM: x = ritmo, y = atraso, z = tamanho.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec3 box = vec3(38.0, 8.0, 28.0);
uniform vec2 center;
uniform float opacity = 0.5;
uniform vec3 rain_color = vec3(0.6, 0.65, 0.75);
// onde não há chão: centro (x, z) e meio lado (x, z), com o giro de cada um (cos, sen)
uniform vec4 blocks[16];
uniform vec2 turns[16];
uniform int block_count;
uniform float half_size = 28.0;

const float HEIGHT = 0.03; // m acima do chão
const float LIFE = 0.6; // parte de cada volta em que o anel aparece

varying flat float ring; // raio e grossura em fração do quadrado
varying flat float thick;
varying flat float age;
varying flat float twist;

uniform float u_time = 0.0;
const float ROLLOVER = 3600.0;

uint scramble(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	return x ^ (x >> 16u);
}

bool blocked(vec2 p) {
	if (any(greaterThan(abs(p), vec2(half_size - 0.1))) && all(lessThan(abs(p), vec2(half_size + 0.9)))) {
		return true; // o muro
	}
	for (int i = 0; i < block_count; i++) {
		vec2 d = p - blocks[i].xy;
		vec2 t = turns[i];
		vec2 l = vec2(d.x * t.x - d.y * t.y, d.x * t.y + d.y * t.x);
		if (all(lessThan(abs(l), blocks[i].zw))) {
			return true;
		}
	}
	return false;
}

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float turn = u_time * round((2.0 + 1.2 * c.x) * ROLLOVER) / ROLLOVER + c.y;
	uint k = scramble(uint(INSTANCE_ID) * 7919u + uint(floor(turn)) * 104729u);
	vec2 spot = vec2(float(k & 0xffffu), float(k >> 16u)) / 65535.0;
	vec2 p = center + mod(spot * box.xz - center + box.xz * 0.5, box.xz) - box.xz * 0.5;
	age = fract(turn) / LIFE;
	float radius = mix(0.025, 0.105, sqrt(clamp(age, 0.0, 1.0))) * (0.6 + 0.8 * c.z);
	twist = float(k % 628u) * 0.01;
	float dist = max(-(VIEW_MATRIX * vec4(p.x, HEIGHT, p.y, 1.0)).z, 0.1);
	float pixel = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float line = max(0.014, 1.1 * pixel);
	float reach = radius * 1.4 + line; // as gotículas passam um pouco do anel
	float side = reach * ((age < 1.0 && !blocked(p)) ? 1.0 : 0.0);
	ring = radius / reach;
	thick = line / reach;
	VERTEX = vec3(p.x, HEIGHT, p.y) + VERTEX * 2.0 * side;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float a = atan(q.y, q.x);
	float edge = 1.0 - smoothstep(0.0, thick, abs(d - ring));
	edge *= 0.35 + 0.2 * sin(a * 2.0 + twist) + 0.15 * sin(a * 3.0 - twist * 2.0); // fraco e desigual
	edge *= smoothstep(0.05, 0.25, age);
	float sparks = 0.0; // as gotículas da coroa, cada uma para um lado e a uma distância
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float to = twist * (1.0 + n) + n * 1.7;
		vec2 at = vec2(cos(to), sin(to)) * ring * (0.8 + 0.45 * fract(twist * 3.7 + n * 0.31));
		sparks = max(sparks, 1.0 - smoothstep(thick * 0.4, thick * 1.3, length(q - at)));
	}
	float drop = (1.0 - smoothstep(0.1, 0.4, d)) * (1.0 - smoothstep(0.0, 0.3, age)); // a batida no meio
	edge = max(edge, sparks);
	ALBEDO = rain_color;
	ALPHA = opacity * (1.0 - smoothstep(0.35, 1.0, age)) * max(edge, drop);
}
