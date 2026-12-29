// As cores do fogo, de brasa escura a branco-amarelado (t de 0 a 1). Usadas pela explosão e pelo molotov.
vec3 fire_ramp(float t) {
	t = clamp(t, 0.0, 1.0);
	vec3 c = mix(vec3(0.03, 0.01, 0.005), vec3(0.40, 0.05, 0.01), smoothstep(0.0, 0.25, t));
	c = mix(c, vec3(1.25, 0.30, 0.02), smoothstep(0.25, 0.55, t));
	c = mix(c, vec3(1.9, 0.75, 0.08), smoothstep(0.55, 0.85, t));
	c = mix(c, vec3(2.8, 1.9, 0.6), smoothstep(0.85, 1.0, t));
	return c;
}
