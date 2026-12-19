// Um fiapo de fumaça do cano. A instância guarda a boca da arma; INSTANCE_CUSTOM: x = quando saiu,
// yzw = velocidade. Sobe devagar, ondula, alonga e some. Sempre de frente para a câmera.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float u_now = 0.0;
uniform sampler2D u_soft : filter_linear, repeat_disable;
uniform vec3 u_color : source_color = vec3(0.55, 0.55, 0.56);

varying float v_alpha;

void vertex() {
	float t = u_now - INSTANCE_CUSTOM.x;
	float h = fract(sin(INSTANCE_CUSTOM.y * 91.7 + INSTANCE_CUSTOM.z * 47.3 + float(INSTANCE_ID)) * 43758.5453);
	float life = mix(0.8, 1.3, h);
	float k = clamp(t / life, 0.0, 1.0);
	vec3 p = MODEL_MATRIX[3].xyz + INSTANCE_CUSTOM.yzw * t * (1.0 - 0.3 * k);
	p.x += sin(t * 5.0 + h * TAU) * 0.11 * k;
	vec2 size = vec2(mix(0.035, 0.11, k), mix(0.1, 0.45, k));
	bool alive = t >= 0.0 && t < life;
	v_alpha = smoothstep(0.0, 0.1, t) * (1.0 - k) * 0.5;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + (alive ? vec3(VERTEX.xy * size, 0.0) : vec3(0.0));
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = u_color;
	ALPHA = texture(u_soft, UV).a * v_alpha;
}
