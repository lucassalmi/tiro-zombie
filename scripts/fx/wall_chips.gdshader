shader_type spatial;
// Grãos e lascas do muro: a cor de cada um vem da partícula, pintada com a hora do dia, e a luz bate neles quase como
// bate no muro (a normal puxa para a dele). Sem isso, o sol baixo do amanhecer pegava de lado e os deixava marrons.

instance uniform vec3 wall_normal = vec3(0.0, 0.0, 1.0); // a face em que a bala bateu (no mundo)
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 tint : source_color = vec3(1.0); // WallMaterial.tint

void fragment() {
	// a cor da partícula chega em sRGB
	vec3 tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	ALBEDO = tone * color * tint;
	ROUGHNESS = 0.85;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(wall_normal, 0.0)).xyz, 0.85));
}
