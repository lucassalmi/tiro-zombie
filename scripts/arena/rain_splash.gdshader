shader_type spatial;
// Um respingo de chuva no chão (Rain): a água salta em três risquinhos, abertos em leque para o alto da tela, que
// sobem e somem depressa. Sem anel nem pontinhos: de cima, isso lê como bolha ou marcador. Cada vez nasce num lugar
// novo, preso ao mundo. INSTANCE_CUSTOM: x = ritmo, y = atraso, z = tamanho.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec3 box = vec3(29.0, 5.0, 16.0);
uniform vec2 center;
uniform float opacity = 0.5;
uniform vec3 rain_color = vec3(0.6, 0.65, 0.75);
// onde não há chão: centro (x, z) e meio lado (x, z), com o giro de cada um (cos, sen)
uniform vec4 blocks[24];
uniform vec2 turns[24];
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
	float reach = radius * 1.4 + line; // o quadrado sobra um pouco além dos risquinhos
	float side = reach * ((age < 1.0 && !blocked(p)) ? 1.0 : 0.0);
	ring = radius / reach;
	thick = line / reach;
	VERTEX = vec3(p.x, HEIGHT, p.y) + VERTEX * 2.0 * side;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0; // q.y negativo é o alto da tela (a câmera olha para -z)
	float sparks = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float to = -1.5708 + (n - 1.0) * 0.95 + sin(twist * (n + 2.0)) * 0.3;
		vec2 way = vec2(cos(to), sin(to));
		float far = ring * (0.8 + 0.5 * fract(twist * 3.7 + n * 0.31));
		float along = clamp(dot(q, way), far * 0.35, far);
		float spark = 1.0 - smoothstep(thick * 0.2, thick * 0.9, length(q - way * along));
		sparks = max(sparks, spark * (0.3 + 0.7 * smoothstep(far * 0.35, far, along)));
	}
	ALBEDO = rain_color;
	ALPHA = opacity * sparks * (1.0 - smoothstep(0.3, 1.0, age));
}
