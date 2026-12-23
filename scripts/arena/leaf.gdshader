shader_type spatial;
// Uma folha seca levada pelo vento. INSTANCE_CUSTOM: x = ponto da travessia em que começa (0 a 1),
// y = faixa (z), z = altura, w = sorteio. A luz é a da cena: de noite a folha escurece.
render_mode diffuse_burley, cull_disabled;

uniform float half_size = 28.0;
uniform float wind_speed = 1.7;
uniform float side_drift = 9.0; // quanto o vento empurra para o lado numa travessia
uniform vec3 dry_brown : source_color = vec3(0.45, 0.29, 0.15);
uniform vec3 burnt_yellow : source_color = vec3(0.66, 0.50, 0.14);
uniform vec3 dark_olive : source_color = vec3(0.30, 0.33, 0.13);

varying flat float pick;

// o relógio das folhas (Leaves) para na pausa e volta a zero a cada ROLLOVER: com um número inteiro de voltas
// nesse tempo, cada folha recomeça exatamente de onde estava. Ele não usa o TIME, que corre na pausa.
uniform float u_time = 0.0;
const float ROLLOVER = 3600.0;

float whole_turns(float turns_per_second) {
	return round(turns_per_second * ROLLOVER) / ROLLOVER;
}

// o mesmo para uma velocidade em radianos por segundo
float wave(float radians_per_second) {
	return u_time * whole_turns(radians_per_second / TAU) * TAU;
}

mat3 turn(float yaw, float pitch, float roll) {
	mat3 y = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	mat3 x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(pitch), sin(pitch)), vec3(0.0, -sin(pitch), cos(pitch)));
	mat3 z = mat3(vec3(cos(roll), sin(roll), 0.0), vec3(-sin(roll), cos(roll), 0.0), vec3(0.0, 0.0, 1.0));
	return y * x * z;
}

void vertex() {
	float seed = INSTANCE_CUSTOM.w;
	float phase = seed * TAU;
	float span = half_size * 2.0 + 4.0;
	float speed = wind_speed * (0.8 + 0.5 * seed);
	float f = fract(INSTANCE_CUSTOM.x + u_time * whole_turns(speed / span));
	vec3 p = vec3(f * span - span * 0.5, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.y + (f - 0.5) * side_drift);
	// voltas no ar (um laço de vez em quando) e o balanço para os lados
	float a = wave(1.6 + seed) + phase;
	float loop_size = 0.45 * smoothstep(0.2, 0.9, sin(wave(0.31) + phase));
	p.x += sin(a) * loop_size;
	p.y += (1.0 - cos(a)) * loop_size + sin(wave(1.1) + phase) * 0.25;
	p.z += sin(wave(0.7) + phase) * 0.9;
	p.y = max(p.y, 0.15);
	mat3 r = turn(wave(0.8 + seed) + phase, sin(wave(1.9) + phase) * 0.9, sin(wave(2.7) + phase) * 1.2);
	float ends = smoothstep(0.0, 0.04, f) * (1.0 - smoothstep(0.96, 1.0, f)); // nasce e some aos poucos
	VERTEX = r * (VERTEX * ends) + p;
	NORMAL = r * NORMAL;
	pick = fract(seed * 7.31);
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y); // y: 0 na ponta, 1 no cabo
	float blade = clamp(q.y / 0.86, 0.0, 1.0);
	float wide = pow(max(sin(blade * PI), 0.0), 0.75) * mix(0.75, 1.0, blade); // oval de ponta fina
	bool stem = q.y > 0.82 && abs(q.x) < 0.07;
	if ((abs(q.x) > wide || q.y > 0.86) && !stem) {
		discard;
	}
	vec3 c = pick < 0.45 ? dry_brown : (pick < 0.75 ? burnt_yellow : dark_olive);
	float rib = 1.0 - smoothstep(0.03, 0.09, abs(q.x)); // nervura do meio
	float veins = smoothstep(0.8, 1.0, sin((q.y + abs(q.x) * 0.35) * 38.0)) * 0.18;
	float edge = smoothstep(0.55, 1.0, abs(q.x) / max(wide, 0.001)); // borda ressecada
	ALBEDO = c * (1.0 - 0.45 * rib - veins - 0.2 * edge);
	ROUGHNESS = 0.85;
}
