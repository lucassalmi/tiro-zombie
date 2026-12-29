shader_type canvas_item;
// O jogo atrás da loja vira quadro pintado: cada ponto fica com a média do canto mais parecido entre si, e escurece.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float escuro = 0.42; // o quanto o jogo atrás escurece
void fragment() {
	vec3 melhor = vec3(0.0);
	float menor = 1e6;
	for (int q = 0; q < 4; q++) {
		vec2 lado = vec2((q & 1) == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
		vec3 m = vec3(0.0);
		vec3 s = vec3(0.0);
		for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) {
			vec3 c = texture(tela, SCREEN_UV + lado * vec2(float(i), float(j)) * 2.1 * SCREEN_PIXEL_SIZE).rgb;
			m += c;
			s += c * c;
		}
		m /= 9.0;
		vec3 v = abs(s / 9.0 - m * m);
		float t = v.r + v.g + v.b;
		if (t < menor) { menor = t; melhor = m; }
	}
	COLOR = vec4(mix(melhor, vec3(0.03, 0.04, 0.03), escuro), 1.0);
}
