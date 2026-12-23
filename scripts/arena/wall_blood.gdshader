shader_type spatial;
// Sangue seco no topo do muro. Ele só multiplica o que já está na tela: o concreto, o desgaste, a hora do dia, a
// sombra e a lanterna aparecem por baixo, e ele nunca clareia nada (não acende à noite).
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable; // r: quanto pega, g: quanto é grosso
uniform vec3 thin_color : source_color = vec3(0.80, 0.34, 0.28); // o que o sangue ralo deixa passar
uniform vec3 thick_color : source_color = vec3(0.70, 0.17, 0.13); // e o grosso: mais escuro que isto vira fuligem à noite

void fragment() {
	vec2 blood = texture(atlas, UV).rg;
	ALBEDO = mix(vec3(1.0), mix(thin_color, thick_color, blood.g), blood.r);
}
