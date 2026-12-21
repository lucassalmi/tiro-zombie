shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lamps[8];
varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), t.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), t.x), t.y);
}

float stripe(float distance, float width) {
	float aa = max(fwidth(distance) * 0.65, 0.003);
	return 1.0 - smoothstep(width - aa, width + aa, abs(distance));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec3 base = texture(asphalt, UV).rgb;
	float grain = noise(p * 16.2);
	// A película d'água quebra o reflexo da lua em manchas pequenas.
	vec2 wave = vec2(noise(p * 2.2), noise(p.yx * 3.8)) - 0.5;
	vec2 normal_xz = wave * 0.081 + vec2(grain - 0.5) * 0.052;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(normal_xz.x, 0.0, normal_xz.y));
	float wet = smoothstep(0.44, 0.73, noise(p * 0.41) * 0.59 + noise(p * 1.7) * 0.28 + grain * 0.13);
	vec3 pavement = mix(base, vec3(0.11,0.12,0.14), 0.18) * (0.51 - wet * 0.16);
	// Faixas interrompidas antes dos cruzamentos e da passagem de pedestres.
	float upper = step(-1.0, world.y) * step(abs(p.x), 9.32);
	float lower = step(world.y, -7.9) * step(abs(p.y), 46.3);
	float crossing = min(abs(p.y - 78.0), abs(p.y + 63.2));
	float on_road = max(upper * step(10.0, crossing), lower);
	float side = mix(abs(p.x), abs(p.y), lower);
	float along = mix(p.y, p.x, lower);
	float worn = smoothstep(0.08, 0.47, grain * 0.6 + noise(p * 3.0) * 0.4);
	float center = stripe(abs(side - 0.12) - 0.09, 0.046);
	float dash = stripe(mod(side + 1.54, 3.08) - 1.54, 0.068);
	dash *= step(1.0, side) * (1.0 - step(2.9, mod(along, 7.0)));
	pavement = mix(pavement, vec3(0.62,0.63,0.56), on_road * dash * worn * 0.8);
	pavement = mix(pavement, vec3(0.96,0.51,0.075), upper * on_road * center * worn);
	ALBEDO = pavement;
	ROUGHNESS = mix(0.46, 0.30, wet);
	SPECULAR = 0.47;

	// Refletir também os postes que ficaram fora da imagem.
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec2 dir = eye.xz / max(length(eye.xz), 0.001);
	float ripple = (noise(p * vec2(7.0, 34.0) + vec2(0, TIME * 1.7)) - 0.5);
	vec3 reflected = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec3 to_lamp = lamps[i] - world;
		float dist = length(to_lamp.xz);
		float longitudinal = -dot(to_lamp.xz, dir);
		float lateral = dot(to_lamp.xz, vec2(dir.y, -dir.x)) + ripple * (dist * 0.065 + 0.35);
		float radius = 0.3 + dist * 0.024;
		float streak = (radius * radius) / (lateral * lateral + radius * radius);
		streak *= smoothstep(0.0, 2.0, longitudinal) * (1.0 - smoothstep(0.0, 28.0, dist));
		vec3 tint = i == 7 ? vec3(0.12,0.76,0.84) : (i == 6 ? vec3(1.0,0.07,0.018) : vec3(0.61,0.67,1.0));
		reflected += tint * streak;
	}
	EMISSION = reflected * max(0.0, 0.63 + ripple) * (0.03 + 0.44 * wet) * step(-1.0, world.y);
}
