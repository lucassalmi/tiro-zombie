shader_type spatial;
// A poeira do muro: bolinha macia virada para a câmera, com a cor do muro na hora do dia e a luz dele (normal da face).
render_mode blend_mix, depth_draw_opaque;

instance uniform vec3 wall_normal = vec3(0.0, 0.0, 1.0);
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D soft_tex : filter_linear_mipmap;

void vertex() {
	// vira para a câmera, guardando o tamanho de cada partícula
	mat4 face = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	ALBEDO = color * tint;
	ALPHA = texture(soft_tex, UV).a * COLOR.a;
	ROUGHNESS = 0.85;
	NORMAL = normalize((VIEW_MATRIX * vec4(wall_normal, 0.0)).xyz);
}
