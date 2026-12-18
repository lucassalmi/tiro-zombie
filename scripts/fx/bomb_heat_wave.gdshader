// Onda de calor da explosão: uma bolha que cresce rápido e entorta o que está atrás dela.
shader_type spatial;
// fog_disabled: a cópia da tela já tem névoa; sem isso a borda ganhava névoa de novo (um anel claro)
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float strength = 0.04;

void fragment() {
	// mais forte na borda da bolha (onde a "casca" da onda fica de lado para a câmera)
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	rim = smoothstep(0.35, 1.0, rim);
	vec2 off = NORMAL.xy * strength * rim;
	ALBEDO = texture(screen_tex, SCREEN_UV - off).rgb;
	ALPHA = rim * clamp(strength * 40.0, 0.0, 1.0);
}
