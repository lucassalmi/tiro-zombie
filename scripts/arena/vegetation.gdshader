// O mato da arena: o mesmo desenho de antes (textura, sem recorte no capim, recorte 0,2 nas folhas) mais a queima.
// INSTANCE_CUSTOM: x = quando pegou fogo (0 = nunca), y = 0 capim, 1 folha.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D u_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_leaves : source_color, filter_linear_mipmap, repeat_enable;
uniform float u_now = 0.0;
uniform float u_burn_time = 4.0;

varying flat float v_burn; // de 0 (verde) a 1 (cinza)
varying flat float v_leaf;
varying flat float v_phase; // para o piscar não ser igual em todas
varying float v_height;

void vertex() {
	float since = u_now - INSTANCE_CUSTOM.x;
	v_burn = INSTANCE_CUSTOM.x > 0.0 ? clamp(since / u_burn_time, 0.0, 1.0) : 0.0;
	v_leaf = INSTANCE_CUSTOM.y;
	v_phase = fract(MODEL_MATRIX[3].x * 1.37 + MODEL_MATRIX[3].z * 2.11) * 6.28;
	v_height = VERTEX.y;
	VERTEX.y *= mix(1.0, 0.55, smoothstep(0.15, 1.0, v_burn)); // murcha
}

void fragment() {
	vec4 tex = v_leaf > 0.5 ? texture(u_leaves, UV) : texture(u_grass, UV);
	if (v_leaf > 0.5 && tex.a < 0.2) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.3, 0.6, 0.1));
	vec3 ash = vec3(0.085, 0.068, 0.052) * (0.7 + lum * 1.5); // mais claro que o carvão do chão
	ALBEDO = mix(tex.rgb, ash, smoothstep(0.05, 0.6, v_burn));
	ROUGHNESS = 1.0;
	float alive = smoothstep(0.0, 0.05, v_burn) * (1.0 - smoothstep(0.65, 1.0, v_burn));
	float flick = 0.65 + 0.35 * sin(u_now * 13.0 + v_phase + v_height * 9.0) * sin(u_now * 7.3 + v_phase * 2.0);
	EMISSION = vec3(2.2, 0.75, 0.08) * alive * flick * (0.45 + clamp(v_height, 0.0, 1.0));
}
