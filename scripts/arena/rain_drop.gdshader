shader_type spatial;
// Um risco de chuva (Rain). INSTANCE_CUSTOM: x e z = lugar dentro da caixa, y = altura em que começa, w = sorteio.
// Sem luz própria: a cor vem da hora do dia. Fino, com largura mínima em pixels e beiradas macias, para não virar
// pontilhado com nenhuma suavização.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec3 box = vec3(38.0, 8.0, 28.0);
uniform vec2 center; // o ponto do chão que a câmera olha
uniform vec2 shift; // quanto o meio anda para o lado da câmera por metro de altura
uniform vec2 wind = vec2(2.1, 0.5);
uniform float fall_speed = 9.0;
uniform float len = 0.5;
uniform float opacity = 0.4;
uniform vec3 rain_color = vec3(0.6, 0.65, 0.75);

const float WIDTH = 0.012; // m
const float MIN_PIXELS = 1.3;

varying flat float fade;

// o relógio das gotas (Rain) para na pausa e volta a zero a cada ROLLOVER: com um número inteiro de voltas nesse
// tempo, cada gota recomeça de onde estava
uniform float u_time = 0.0;
const float ROLLOVER = 3600.0;

float whole_turns(float turns_per_second) {
	return round(turns_per_second * ROLLOVER) / ROLLOVER;
}

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float speed = fall_speed * (0.85 + 0.3 * c.w);
	float y = box.y * (1.0 - fract(c.y + u_time * whole_turns(speed / box.y)));
	// o vento com duas rajadas leves; a velocidade (que inclina o risco) é a derivada do caminho
	float slow = whole_turns(0.13) * TAU;
	float quick = whole_turns(0.31) * TAU;
	vec2 drift = u_time * vec2(whole_turns(wind.x / box.x), whole_turns(wind.y / box.z)) * box.xz;
	drift.x += 0.8 * sin(u_time * slow) + 0.25 * sin(u_time * quick);
	float gust = 0.8 * slow * cos(u_time * slow) + 0.25 * quick * cos(u_time * quick);
	vec3 dir = normalize(vec3(wind.x + gust, -speed, wind.y));
	vec2 mid = center + shift * y;
	vec2 xz = mid + mod(c.xz * box.xz + drift - mid + box.xz * 0.5, box.xz) - box.xz * 0.5;
	vec3 head = vec3(xz.x, y, xz.y);
	float dist = max(-(VIEW_MATRIX * vec4(head, 1.0)).z, 0.1);
	float pixel = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); // um pixel, em metros
	float width = max(WIDTH, MIN_PIXELS * pixel);
	vec3 side = normalize(cross(dir, CAMERA_POSITION_WORLD - head));
	float long_ = len * (0.65 + 0.7 * fract(c.w * 7.31));
	VERTEX = head - dir * long_ * (VERTEX.y + 0.5) + side * VERTEX.x * 2.0 * width;
	// some no alto (para não nascer gota grande colada na câmera) e compensa o engrossado
	fade = (1.0 - smoothstep(0.7, 1.0, y / box.y)) * smoothstep(5.0, 9.0, dist) * clamp(WIDTH / width, 0.65, 1.0)
			* (0.6 + 0.4 * fract(c.w * 13.7));
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.75, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y)); // cabeça forte, rabo sumindo
	ALBEDO = rain_color;
	ALPHA = opacity * fade * across * along;
}
