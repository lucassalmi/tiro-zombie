// Os estojos vazios. A instância guarda o ponto de saída; INSTANCE_CUSTOM traz: x = quando saiu (relógio das
// cápsulas, em segundos), yzw = velocidade. Pela idade: voa girando, cai, quica uma vez no chão (y = 0),
// fica deitado, afunda e some. COLOR.r = latão (1) ou plástico (0), COLOR.g = sombra de dentro da boca.
shader_type spatial;

uniform float u_now = 0.0;
uniform float u_radius = 0.005;
uniform float u_lie = 4.0;
uniform float u_sink = 0.6;
uniform vec3 u_brass : source_color = vec3(0.86, 0.66, 0.27);
uniform vec3 u_plastic : source_color = vec3(0.557, 0.102, 0.078); // #8E1A14

uniform vec4 holes[4]; // bocas de túnel (min x, min z, max x, max z): ali não tem chão
uniform int hole_count = 0;

const float GRAVITY = 9.8;
const float BOUNCE = 0.3; // quanto da velocidade de queda volta na quicada
const float SKID = 0.4; // quanto da velocidade de lado sobra depois dela

float rnd(float s) {
	return fract(sin(s * 12.9898) * 43758.5453);
}

bool over_hole(vec2 p) {
	for (int i = 0; i < hole_count; i++) {
		if (p.x > holes[i].x && p.y > holes[i].y && p.x < holes[i].z && p.y < holes[i].w) {
			return true;
		}
	}
	return false;
}

void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 v0 = INSTANCE_CUSTOM.yzw;
	float t = u_now - INSTANCE_CUSTOM.x;
	float h1 = rnd(INSTANCE_CUSTOM.x + float(INSTANCE_ID) * 7.31);
	float h2 = rnd(h1 * 91.7 + 3.1);

	float floor_y = min(start.y, u_radius);
	float fall = (v0.y + sqrt(v0.y * v0.y + 2.0 * GRAVITY * (start.y - floor_y))) / GRAVITY;
	float up = (GRAVITY * fall - v0.y) * BOUNCE;
	float hop = max(2.0 * up / GRAVITY, 0.0);
	float land = max(fall + hop, 0.001);

	// bateria em cima de um buraco: não quica, segue caindo e some lá embaixo
	bool sunk = over_hole(start.xz + v0.xz * fall);
	// quica no chão e a quicada leva para o buraco: cai quando pararia
	bool drops = !sunk && over_hole(start.xz + v0.xz * (fall + SKID * hop));

	vec3 p = start;
	if (t < fall || sunk) {
		p += v0 * t;
		p.y -= 0.5 * GRAVITY * t * t;
	} else {
		float tb = min(t - fall, hop);
		p.xz += v0.xz * (fall + SKID * tb);
		p.y = floor_y + up * tb - 0.5 * GRAVITY * tb * tb;
	}
	if (drops) {
		float td = max(t - land, 0.0);
		p.y -= 0.5 * GRAVITY * td * td;
	} else {
		p.y -= clamp((t - land - u_lie) / u_sink, 0.0, 1.0) * u_radius * 2.5;
	}

	// sai paralelo ao cano; capota meias-voltas inteiras até pousar, então sempre termina deitado
	float turn = clamp(t / land, 0.0, 1.0);
	float yaw = atan(v0.x, v0.z) + (h1 - 0.5) * 7.0 * turn * land;
	float tumble = (3.0 + floor(h2 * 5.0)) * PI * turn;
	float cy = cos(yaw);
	float sy = sin(yaw);
	float ct = cos(tumble);
	float st = sin(tumble);
	mat3 spin = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy))
		* mat3(vec3(ct, st, 0.0), vec3(-st, ct, 0.0), vec3(0.0, 0.0, 1.0));

	bool alive = t >= 0.0 && t < land + u_lie + u_sink && !((sunk || drops) && p.y < -2.0);
	VERTEX = alive ? spin * VERTEX + (p - start) : vec3(0.0);
	NORMAL = spin * NORMAL;
}

void fragment() {
	ALBEDO = mix(u_plastic, u_brass, COLOR.r) * COLOR.g;
	METALLIC = COLOR.r * 0.75; // um pouco menos que metal puro: sem céu para refletir o latão ficava marrom
	ROUGHNESS = mix(0.6, 0.35, COLOR.r);
}
