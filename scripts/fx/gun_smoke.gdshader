// Um pedaço do fio de fumaça do cano. MODEL_MATRIX leva os dois pontos (coluna 3 e coluna 0) e a direção do fio em
// cada um (colunas 1 e 2); COLOR = (hora em que cada ponto saiu, idade de cada um) e INSTANCE_CUSTOM = (largura de
// cada ponta, opacidade de cada ponta). O pedaço vira de frente para a câmera; as manchas vêm de um ruído preso ao
// mundo (arredondadas, sem riscos ao comprido, com a arma parada ou correndo) que vai se mexendo.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float u_time = 0.0;
uniform float u_light = 1.0; // menos de noite
uniform vec3 u_color : source_color = vec3(0.7, 0.7, 0.71);

varying float v_alpha;
varying float v_age;
varying float v_across;

float hash(vec2 p) {
	// sem seno: com números grandes ele dava valores diferentes para o mesmo canto, e apareciam quadrados
	vec3 q = fract(mod(p, 289.0).xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float end = step(0.0, VERTEX.x); // 0 = o ponto mais novo do pedaço, 1 = o mais velho
	vec3 world = mix(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, end);
	vec3 along = mat3(VIEW_MATRIX) * mix(MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz, end);
	vec3 p = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	vec3 side = cross(along, normalize(p));
	float flat_on = length(side);
	side /= max(flat_on, 0.0001);
	v_across = sign(VERTEX.y);
	v_alpha = mix(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, end) * smoothstep(0.1, 0.55, flat_on); // de ponta, some
	v_age = mix(COLOR.z, COLOR.w, end);
	VERTEX = p + side * v_across * mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, end);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// o ponto do mundo deste pixel, visto de cima (a câmera olha de cima); conta por pixel: por vértice, o pedaço
	// torto mostrava as facetas
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 spot = world.xz + vec2(world.y * 0.7, -world.y * 0.7) - vec2(0.14, -0.06) * u_time; // as manchas vão com o ar
	// as bordas se rasgam e o miolo balança mais quanto mais velho o pedaço
	float wander = (noise(spot * 7.0 + u_time * 0.8) - 0.5) * min(v_age * 2.5, 0.9);
	float across = v_across + wander;
	// some antes da borda da fita, por mais que o miolo balance: senão aparecia um corte reto
	float body = (1.0 - smoothstep(0.0, 1.0, abs(across))) * (1.0 - smoothstep(0.55, 1.0, abs(v_across)));
	// cada camada girada, para a grade do ruído não aparecer como blocos
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float wisps = noise(turn * spot * 10.0 - vec2(0.0, u_time * 1.3)) * 0.5 + noise(turn * turn * spot * 19.0 + u_time * 1.1) * 0.32
		+ noise(spot * 37.0 - u_time) * 0.18;
	float torn = mix(1.0, smoothstep(0.18, 0.82, wisps) * 1.6, clamp(0.25 + v_age * 1.8, 0.0, 1.0));
	ALBEDO = u_color * u_light;
	ALPHA = clamp(body * torn * v_alpha, 0.0, 0.85);
}
