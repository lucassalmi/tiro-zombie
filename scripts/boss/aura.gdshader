shader_type spatial;
// A aura da Abominação: uma borda vermelha em volta da silhueta, pulsando devagar. Segunda passada sobre a pele.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.9, 0.07, 0.03);
instance uniform float aura = 1.0; // 0 apaga

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = color * 0.7 * rim * aura * (0.8 + 0.2 * sin(TIME * 2.4));
}
