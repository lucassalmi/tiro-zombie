shader_type spatial;
// Os quatro muros: o concreto do pacote repetido em metros do mundo (sem esticar), com as linhas da forma na
// horizontal e as manchas em pé. Para a sujeira não se repetir à vista nos 56 m, a mesma textura entra em dois
// tamanhos, trocados por um ruído largo, e o tom muda de leve de um trecho para outro. Um material só para os quatro.

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; // ruído sem emenda, de 0 a 1
uniform vec4 tint : source_color = vec4(1.0); // a hora do dia (DayCycle "wall_tint")
uniform float tile_meters = 4.5; // o tamanho de uma repetição do concreto
uniform float exposure = 0.62; // o concreto do pacote é claro demais: assim ele não acende na lanterna à noite
uniform float saturation = 0.4; // a terra da textura puxa para o marrom; o muro é concreto cinza

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float u; // metros ao longo do muro
	float v; // metros para baixo na textura
	vec3 t; // para onde o u cresce no mundo
	vec3 up; // para onde fica o alto da textura
	if (abs(n.y) > 0.7) {
		bool runs_z = abs(world_pos.x) > abs(world_pos.z);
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
	float along = u + n.x * 23.0 + n.z * 41.0; // cada face começa num lugar diferente

	vec2 uv_a = vec2(along, v) / tile_meters + vec2(0.0, 0.97); // uma linha da forma no meio do muro
	vec2 uv_b = vec2(along, v) / (tile_meters * 1.37) + vec2(0.43, 0.92);
	float swap = smoothstep(0.4, 0.6, texture(noise_tex, vec2(along, v) / 13.0 + vec2(0.21, 0.67)).r);
	vec3 col = mix(texture(color_tex, uv_a).rgb, texture(color_tex, uv_b).rgb, swap);
	vec2 nm = mix(texture(normal_tex, uv_a).rg, texture(normal_tex, uv_b).rg, swap) * 2.0 - 1.0;
	float rough = mix(texture(rough_tex, uv_a).r, texture(rough_tex, uv_b).r, swap);

	col = mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))), col, saturation) * exposure;
	col *= mix(0.85, 1.08, texture(noise_tex, vec2(along, v) / 19.0).r); // trechos um pouco mais claros ou escuros

	ALBEDO = col * tint.rgb;
	ROUGHNESS = rough;
	float nz = sqrt(max(1.0 - dot(nm, nm), 0.04));
	vec3 wn = normalize(t * nm.x * 0.6 + up * nm.y * 0.6 + n * nz);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
