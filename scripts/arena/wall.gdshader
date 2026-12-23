shader_type spatial;
// Os quatro muros: concreto abandonado há anos. O concreto do pacote repetido em metros do mundo (sem esticar) e,
// por cima, o desgaste feito de um ruído gerado no jogo: placas e manchas de tons diferentes, reboco velho
// descascado, chuva escorrida, ferrugem, umidade e limo no pé, fuligem e o topo gasto. Tudo é mancha na superfície:
// nada de buraco, vão ou rachadura aberta. Um material só para os quatro.
// São 8 leituras de textura por pixel (test_wall_wear conta): não acrescentar outra sem tirar uma.

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable; // 4 ruídos sem emenda, um por canal, de 0 a 1 por igual
uniform vec4 tint : source_color = vec4(1.0); // a hora do dia (DayCycle "wall_tint")
uniform float tile_meters = 4.5; // o tamanho de uma repetição do concreto
uniform float wall_height = 1.4;
uniform float exposure = 0.74; // o concreto do pacote é claro demais: assim ele não acende na lanterna à noite
uniform float saturation = 0.08; // a palha marrom da textura fazia o muro parecer barro: o concreto é cinza
uniform float panel_meters = 3.6; // o comprimento de cada placa de concreto
uniform float half_size = 28.0; // meia largura da arena: nos quatro cantos o topo é dos muros norte e sul

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// cor escolhida no olho (sRGB) para a conta de luz
vec3 eye(float r, float g, float b) {
	return pow(vec3(r, g, b), vec3(2.2));
}

void fragment() {
	vec3 n = normalize(world_normal);
	bool top = abs(n.y) > 0.7;
	float u; // metros ao longo do muro
	float v; // metros para baixo na textura
	vec3 t; // para onde o u cresce no mundo
	vec3 up; // para onde fica o alto da textura
	if (top) {
		bool runs_z = abs(world_pos.z) < half_size; // pela diagonal o desenho saía espelhado nos cantos
		u = runs_z ? world_pos.z : world_pos.x;
		v = runs_z ? world_pos.x : world_pos.z;
		t = runs_z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		up = runs_z ? vec3(-1.0, 0.0, 0.0) : vec3(0.0, 0.0, -1.0);
	} else {
		bool faces_x = abs(n.x) > abs(n.z);
		u = faces_x ? -world_pos.z * sign(n.x) : world_pos.x * sign(n.z);
		t = faces_x ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0);
		v = -world_pos.y;
		up = vec3(0.0, 1.0, 0.0);
	}
	float h = world_pos.y;
	float along = u + n.x * 23.0 + n.z * 41.0; // cada face começa num lugar diferente
	vec2 q = vec2(along, top ? v : h);

	// as 8 leituras
	vec4 wide = texture(wear_tex, q / 17.0 + vec2(0.21, 0.67 + along * 0.0218)); // 1: tom, reboco, troca, fuligem (em diagonal: a volta de 17 m não se repete)
	vec2 uv_a = vec2(along, v) / tile_meters + vec2(0.0, 0.12);
	vec2 uv_b = vec2(along, v) / (tile_meters * 1.37) + vec2(0.43, 0.57);
	float swap = smoothstep(0.38, 0.62, wide.b); // dois tamanhos de concreto trocados: a sujeira não se repete
	vec3 col = mix(texture(color_tex, uv_a).rgb, texture(color_tex, uv_b).rgb, swap); // 2 e 3
	bool second = swap > 0.5;
	vec2 base = vec2(along, v) / tile_meters;
	float scale = second ? 1.0 / 1.37 : 1.0;
	vec2 nm = textureGrad(normal_tex, second ? uv_b : uv_a, dFdx(base) * scale, dFdy(base) * scale).rg * 2.0 - 1.0; // 4
	vec4 mid = texture(wear_tex, q / 4.3 + vec2(0.37, 0.11)); // 5
	vec4 fine = texture(wear_tex, q / 1.1 + vec2(0.55, 0.29)); // 6
	// 7: riscos em pé. O ruído é lido em diagonal (o along * 0.201): a cada volta de 1,9 m cai em outra linha dele e
	// os riscos não se repetem. O fine entorta um pouco os lados.
	vec4 drip = texture(wear_tex, vec2(along / 1.9 + (fine.b - 0.5) * 0.03, h / 15.0 + 0.53 + along * 0.201));
	vec4 run = texture(wear_tex, vec2(along / 13.0, 0.41)); // 8: o que muda só ao longo do muro

	// concreto cinza, com os torrões de sujeira da textura mais apagados
	float lum = dot(col, vec3(0.3, 0.6, 0.1));
	col = mix(vec3(lum), col, saturation);
	col *= mix(1.0, 0.21 / max(lum, 0.02), 0.35 * (1.0 - smoothstep(0.08, 0.2, lum)));
	float grain = clamp(lum / 0.22, 0.7, 1.25); // o grão do concreto, para as camadas de cima não ficarem chapadas
	col *= exposure;
	float rough = 0.88;

	// placas: cada uma com o seu tom, e a junta rasa entre elas
	float panel = (along + (top ? 0.0 : (mid.a - 0.5) * 0.03)) / panel_meters;
	float shade = fract(sin(floor(panel) * 91.17) * 43758.5453);
	col *= mix(0.86, 1.1, shade);
	float edge = abs(fract(panel + 0.5) - 0.5) * panel_meters; // metros até a junta
	float joint = 1.0 - smoothstep(0.018, 0.038, edge);
	col *= 1.0 - joint * (0.28 + 0.2 * fine.a);
	float side = fract(panel) * panel_meters; // metros depois da junta
	col *= 1.0 + smoothstep(0.035, 0.05, side) * (1.0 - smoothstep(0.065, 0.09, side)) * 0.22;
	col *= 1.0 - (1.0 - smoothstep(0.02, 0.35, edge)) * smoothstep(0.35, 0.75, mid.r) * 0.25; // sujeira junto dela

	// manchas grandes de tons diferentes, umas frias e outras amareladas
	col *= mix(0.72, 1.12, smoothstep(0.1, 0.9, wide.r));
	col *= mix(vec3(0.97, 1.0, 1.03), vec3(1.05, 1.0, 0.93), smoothstep(0.3, 0.7, mid.r));
	col *= 1.0 - smoothstep(0.62, 0.9, mid.g + (fine.b - 0.5) * 0.35) * 0.3; // encardido

	// reboco velho: restos claros com a beirada descascada (mais claro que o concreto, não parece buraco)
	float field = wide.g + (mid.b - 0.5) * 0.3 + (fine.r - 0.5) * 0.22;
	float plaster = smoothstep(0.70, 0.715, field);
	float lip = smoothstep(0.665, 0.70, field) * (1.0 - plaster); // a sombra fina da casca
	col = mix(col, eye(0.62, 0.62, 0.57) * grain * mix(0.82, 1.05, fine.g), plaster * 0.65);
	col *= 1.0 - lip * 0.28;

	if (!top) {
		// chuva escorrida do topo: riscos em pé, cada trecho com o seu comprimento
		float len = 0.3 + run.g * 1.2;
		float fall = smoothstep(wall_height - len, wall_height, h);
		float streak = smoothstep(0.5, 0.74, drip.r) * fall;
		col = mix(col, col * vec3(0.34, 0.34, 0.33), streak * 0.85);
		col = mix(col, col * 1.3, smoothstep(0.66, 0.85, drip.g) * fall * 0.6); // o sal branco que a água deixa
		col *= 1.0 - 0.35 * smoothstep(wall_height - 0.24, wall_height, h + (fine.g - 0.5) * 0.2);

		// ferrugem escorrida, em poucos lugares: afina e se desfaz descendo, com a beirada e o tom irregulares
		float zone = smoothstep(0.75, 0.87, run.r);
		float bleed = drip.b + (fine.r - 0.5) * 0.45 + (mid.g - 0.5) * 0.25 - (wall_height - h) * 0.3;
		float rust = zone * smoothstep(0.52, 0.78, bleed) * mix(0.55, 1.0, smoothstep(0.2, 0.75, fine.a));
		vec3 oxide = mix(eye(0.25, 0.18, 0.13), eye(0.44, 0.29, 0.18), smoothstep(0.25, 0.75, fine.g));
		col = mix(col, oxide * grain, rust * 0.8);

		// umidade subindo do chão e limo discreto
		float line = 0.12 + run.b * 0.4 + (mid.b - 0.5) * 0.22 + (fine.g - 0.5) * 0.1;
		float wet = 1.0 - smoothstep(line - 0.06, line + 0.04, h);
		col *= mix(1.0, 0.66, wet);
		rough = mix(rough, 0.6, wet);
		float moss = smoothstep(0.42, 0.7, fine.g) * (1.0 - smoothstep(0.02, line + 0.16, h)) * smoothstep(0.3, 0.65, run.a);
		col = mix(col, eye(0.22, 0.28, 0.12) * grain * mix(0.7, 1.2, fine.a), moss * 0.85);
	}

	// fuligem, em poucas manchas grandes
	float soot = smoothstep(0.74, 1.02, wide.a + (mid.a - 0.5) * 0.35 + (fine.b - 0.5) * 0.15);
	col = mix(col, eye(0.15, 0.145, 0.14) * grain, soot * 0.6);

	// topo gasto: quina clara e irregular; em cima, terra e musgo seco juntados
	if (top) {
		float dirt = smoothstep(0.55, 0.82, mid.g + (fine.r - 0.5) * 0.4);
		col = mix(col, eye(0.27, 0.25, 0.20) * grain, dirt * 0.65);
		col = mix(col, eye(0.24, 0.29, 0.14) * grain, smoothstep(0.68, 0.86, fine.g) * smoothstep(0.45, 0.7, mid.a) * 0.8);
	} else {
		float worn = smoothstep(wall_height - 0.1, wall_height - 0.02, h + (fine.b - 0.5) * 0.14 + (mid.r - 0.5) * 0.08);
		col = mix(col, eye(0.57, 0.57, 0.55) * grain, worn * smoothstep(0.35, 0.8, fine.a) * 0.6);
	}

	col = max(col, vec3(0.032) * grain); // nenhuma mancha chega ao preto: preto pareceria buraco

	ALBEDO = col * tint.rgb;
	ROUGHNESS = rough;
	float nz = sqrt(max(1.0 - dot(nm, nm), 0.04));
	vec3 wn = normalize(t * nm.x * 0.6 + up * nm.y * 0.6 + n * nz);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
