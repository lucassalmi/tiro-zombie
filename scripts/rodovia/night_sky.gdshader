shader_type sky;
render_mode use_half_res_pass;

// Nuvens baixas. A mesma luz no céu se reflete nas áreas molhadas da estrada.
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

float clouds(vec2 uv) {
	mat2 turn = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
	float density = 0.0;
	float weight = 0.56;
	for (int i = 0; i < 5; i++) {
		density += noise(uv) * weight;
		uv = turn * uv + vec2(24.1, 77.5);
		weight *= 0.48;
	}
	return density;
}

vec3 storm(vec3 dir) {
	vec3 horizon = vec3(0.0006, 0.0008, 0.0022);
	if (dir.y < 0.0) {
		return horizon;
	}
	vec2 p = dir.xz / (dir.y + 0.22);
	float ridge = -0.01 + noise(dir.xz * 4.1) * 0.059 + noise(dir.xz * 12.0) * 0.016;
	float bank = smoothstep(ridge, ridge + 0.045, dir.y);
	float veil = clouds(p * vec2(1.67, 1.43));
	float gap = smoothstep(0.25, 0.82, veil);
	float height = smoothstep(0.04, 0.24, dir.y);
	vec3 sky = vec3(0.0016, 0.0022, 0.0062) + vec3(0.018, 0.023, 0.057) * gap;
	sky *= (0.78 + 0.22 * height) * (1.0 - 0.7 * smoothstep(0.32, 0.96, dir.y));
	// É o clarão por trás das nuvens, sem disco de sol no horizonte.
	float silver = max(dot(dir, normalize(vec3(-0.60, 0.21, 0.80))), 0.0);
	sky += vec3(0.038, 0.041, 0.081) * pow(silver, 44.0) * (0.1 + gap);
	return mix(horizon, sky, bank);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		// A névoa também devolve luz difusa para os reflexos rasantes.
		float mist = 1.0 - smoothstep(0.05, 0.5, abs(EYEDIR.y));
		COLOR = storm(EYEDIR) + vec3(0.017, 0.022, 0.049) * mist;
	} else if (AT_HALF_RES_PASS) {
		COLOR = storm(EYEDIR);
	} else {
		COLOR = HALF_RES_COLOR.rgb;
	}
}
