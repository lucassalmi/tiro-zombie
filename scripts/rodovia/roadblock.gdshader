shader_type spatial;

varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec2 p = local.xy;
	float gap = abs(fract((p.x + 1.5) / 3.0) - 0.5);
	float panel = smoothstep(0.0, max(fwidth(p.x), 0.012), gap);
	float fleck = fract(sin(dot(floor(p * 60.0), vec2(41.3, 93.5))) * 4375.2);
	float dirt = 0.84 + 0.16 * fleck;
	vec3 concrete = vec3(0.21, 0.20, 0.19) * dirt;
	float chevron = fract((p.x - p.y * 0.8) * 1.15);
	float edge = min(fwidth(chevron) * 0.4, 0.08);
	float marking = smoothstep(0.48 - edge, 0.48 + edge, chevron);
	vec3 paint = mix(vec3(0.9, 0.055, 0.009), vec3(0.93, 0.91, 0.82), marking);
	float band = step(0.8, abs(facing.z)) * step(abs(p.y - 0.21), 0.155);
	ALBEDO = mix(concrete, paint * dirt, band) * mix(0.18, 1.0, panel);
	ROUGHNESS = 0.44 - band * 0.24;
	EMISSION = paint * band * 0.09;
}
