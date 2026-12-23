shader_type spatial;
// Os fios de sangue ainda molhados na face de dentro do muro (ver wall_blood.gd). Recebem a luz e brilham só com ela.
render_mode blend_mix, depth_draw_never, cull_back;

#include "res://scripts/fx/blood_light.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable; // r: onde pega, gb: a curva do fio
uniform vec3 blood_color : source_color = vec3(0.30, 0.008, 0.016);

varying vec3 along; // para a direita de quem olha o muro

void vertex() {
	along = cross(vec3(0.0, 1.0, 0.0), NORMAL);
}

void fragment() {
	vec3 t = texture(atlas, UV).rgb;
	vec2 curve = t.gb * 2.0 - 1.0;
	vec3 side = (VIEW_MATRIX * vec4(along, 0.0)).xyz;
	vec3 down = (VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(NORMAL + side * curve.x * 1.6 + down * curve.y * 1.1);
	ALBEDO = blood_color;
	ALPHA = t.r * 0.92;
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	gloss = 1.0;
}
