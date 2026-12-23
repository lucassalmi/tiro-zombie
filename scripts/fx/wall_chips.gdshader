shader_type spatial;
// Grãos e lascas do muro: a cor de cada um vem da partícula, pintada com a hora do dia, e a luz bate neles quase como
// bate no muro (a normal puxa para a dele). Sem isso, o sol baixo do amanhecer pegava de lado e os deixava marrons.

instance uniform vec3 wall_normal = vec3(0.0, 0.0, 1.0); // a face em que a bala bateu (no mundo)
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 tint : source_color = vec3(1.0); // WallMaterial.tint
instance uniform float shard = 0.0; // 1 nas lascas: cada uma estica e gira do seu jeito

void vertex() {
	if (shard > 0.5) {
		vec3 r = fract(sin((float(INSTANCE_ID) + 1.0) * vec3(12.9898, 78.233, 39.425)) * 43758.5453);
		vec3 axis = normalize(r.yzx * 2.0 - 1.0 + vec3(0.001));
		float a = r.x * 6.283 + INSTANCE_CUSTOM.y * (r.y * 10.0 - 5.0); // e vai rodando enquanto voa
		mat3 spin = mat3(
			vec3(cos(a), 0.0, 0.0) + axis * axis.x * (1.0 - cos(a)) + vec3(0.0, axis.z, -axis.y) * sin(a),
			vec3(0.0, cos(a), 0.0) + axis * axis.y * (1.0 - cos(a)) + vec3(-axis.z, 0.0, axis.x) * sin(a),
			vec3(0.0, 0.0, cos(a)) + axis * axis.z * (1.0 - cos(a)) + vec3(axis.y, -axis.x, 0.0) * sin(a));
		vec3 stretch = mix(vec3(0.65), vec3(1.3), r.zxy);
		VERTEX = spin * (VERTEX * stretch);
		NORMAL = spin * normalize(NORMAL / stretch);
	}
}

void fragment() {
	// a cor da partícula chega em sRGB
	vec3 tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	ALBEDO = tone * color * tint;
	ROUGHNESS = 0.85;
	// no caco as faces pegam luz um pouco diferente umas das outras, senão parece papel
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(wall_normal, 0.0)).xyz, mix(0.85, 0.6, shard)));
}
