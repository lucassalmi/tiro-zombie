shader_type spatial;
// As marcas de tiro: um quadrado colado na parede ou na lata, com o desenho vindo do atlas feito no jogo. Recebe a
// luz como o resto (nada acende à noite) e a borda é alfa com mipmap: não depende de MSAA (RX 400/500 usa SMAA) e
// não lê a tela nem a profundidade. O sumiço é contado aqui, pela idade.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 grid = vec2(8.0, 2.0); // desenhos por linha (concreto em cima, metal embaixo)
uniform vec3 wall_tint : source_color = vec3(1.0); // WallMaterial.tint: a hora do dia que está no muro
uniform float now = 0.0;
uniform float hold = 3.0;
uniform float life = 5.0;

varying float fade;
varying float tinted;
varying float metal;

void vertex() {
	// x = nascimento, y = desenho, z = 1 no muro (leva o tom da hora), w = 1 espelhado (muda o contorno, não a luz)
	float age = now - INSTANCE_CUSTOM.x;
	fade = 1.0 - clamp((age - hold) / (life - hold), 0.0, 1.0);
	if (fade <= 0.0) {
		VERTEX = vec3(0.0); // lugar livre: não desenha nada
	}
	float tile = INSTANCE_CUSTOM.y;
	vec2 uv = vec2(mix(UV.x, 1.0 - UV.x, INSTANCE_CUSTOM.w), UV.y);
	UV = (uv + vec2(mod(tile, grid.x), floor(tile / grid.x))) / grid;
	tinted = INSTANCE_CUSTOM.z;
	metal = step(grid.x - 0.5, tile);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	ALBEDO = t.rgb * mix(vec3(1.0), wall_tint, tinted);
	ALPHA = t.a * fade;
	ROUGHNESS = mix(0.88, 0.55, metal);
	SPECULAR = mix(0.3, 0.5, metal);
}
