shader_type spatial;
// Um vaga-lume visto de cima: cabeça e corpo escuros, duas asas batendo e a barriga que brilha.
// INSTANCE_CUSTOM: x = para onde voa (ângulo na tela), y = brilho (0 a 1), z = fase das asas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 light_color : source_color = vec3(0.85, 1.0, 0.45);
uniform vec3 body_color : source_color = vec3(0.14, 0.09, 0.05);
uniform vec3 wing_color : source_color = vec3(0.70, 0.76, 0.85);
uniform float light_power = 2.6; // acima de 1,2 o brilho do jogo faz a luz "espalhar"
uniform float wing_speed = 38.0;

varying float glow;
varying float wing_phase;

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	glow = INSTANCE_CUSTOM.y;
	wing_phase = INSTANCE_CUSTOM.z;
	// sempre de frente para a câmera, com a cabeça apontada para onde voa
	mat4 spin = mat4(vec4(cos(a), sin(a), 0.0, 0.0), vec4(-sin(a), cos(a), 0.0, 0.0),
			vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]) * spin;
}

// 1 dentro da elipse de centro c e raios r, com a borda macia
float oval(vec2 p, vec2 c, vec2 r) {
	return 1.0 - smoothstep(0.75, 1.15, length((p - c) / r));
}

// pinta uma camada por cima da outra, como tinta (sem borda clara em volta)
void over(inout vec3 color, inout float alpha, vec3 paint, float a) {
	float total = a + alpha * (1.0 - a);
	color = (paint * a + color * alpha * (1.0 - a)) / max(total, 0.001);
	alpha = total;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); // cabeça para cima
	// asas: um par espelhado, abrindo e fechando
	float open = 0.5 + 0.5 * sin(TIME * wing_speed + wing_phase);
	float ang = mix(0.55, 1.45, open); // 0 = fechadas para trás, 1,57 = de lado
	vec2 dir = vec2(sin(ang), -cos(ang));
	vec2 q = vec2(abs(p.x), p.y - 0.12) - dir * 0.34;
	float wing = 1.0 - smoothstep(0.75, 1.15, length(vec2(dot(q, dir) / 0.36, dot(q, vec2(-dir.y, dir.x)) / 0.16)));
	float body = max(oval(p, vec2(0.0, 0.12), vec2(0.13, 0.22)), oval(p, vec2(0.0, 0.40), vec2(0.11, 0.11)));
	float belly = oval(p, vec2(0.0, -0.22), vec2(0.17, 0.24));
	vec2 h = p - vec2(0.0, -0.22);
	float halo = exp(-dot(h, h) * 6.0) * glow;

	vec3 color = vec3(0.0);
	float alpha = 0.0;
	over(color, alpha, light_color * light_power, halo * 0.55);
	over(color, alpha, wing_color, wing * 0.55);
	over(color, alpha, body_color, body);
	over(color, alpha, light_color * (0.25 + light_power * glow), belly);
	ALBEDO = color;
	ALPHA = alpha;
}
