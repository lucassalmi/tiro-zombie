shader_type spatial;
// Os quatro muros: o concreto do pacote repetido em metros do mundo (sem esticar), com as linhas da forma na
// horizontal e as manchas em pé. Para a sujeira não se repetir à vista nos 56 m, o muro é cortado em trechos de
// poucos metros e cada um pega um pedaço sorteado da textura (às vezes virado da esquerda para a direita), com a
// emenda misturada e torta; e o tom muda de leve de um trecho para outro. Um material só para os quatro.

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; // ruído sem emenda, de 0 a 1
uniform vec4 tint : source_color = vec4(1.0); // a hora do dia (DayCycle "wall_tint")
uniform float tile_meters = 4.5; // o tamanho de uma repetição do concreto
uniform float exposure = 0.62; // o concreto do pacote é claro demais: assim ele não acende na lanterna à noite
uniform float saturation = 0.4; // a terra da textura puxa para o marrom; o muro é concreto cinza
uniform float patch_meters = 2.7; // o comprimento de cada trecho sorteado
uniform float half_size = 28.0; // meia largura da arena: nos quatro cantos o topo é dos muros norte e sul

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// Que pedaço da textura o trecho `id` usa: xy = deslocamento, z = 1.0 ou -1.0 (virado).
vec3 patch_pick(float id) {
	vec3 r = fract(sin(vec3(id * 12.9898, id * 78.233, id * 39.425)) * 43758.5453);
	// só alturas em que uma linha da forma cai no meio do muro, para ela seguir reta de um trecho para o outro
	float line = r.y < 0.25 ? 0.146 : (r.y < 0.5 ? 0.315 : (r.y < 0.75 ? 0.615 : 0.815));
	return vec3(r.x, line + 0.155, r.z < 0.5 ? -1.0 : 1.0);
}

void fragment() {
	vec3 n = normalize(world_normal);
	float u; // metros ao longo do muro
	float v; // metros para baixo na textura
	vec3 t; // para onde o u cresce no mundo
	vec3 up; // para onde fica o alto da textura
	if (abs(n.y) > 0.7) {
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
	float along = u + n.x * 23.0 + n.z * 41.0; // cada face começa num lugar diferente

	float wobble = texture(noise_tex, vec2(along, v) / 3.1 + vec2(0.21, 0.67)).r - 0.5;
	float x = along / patch_meters + wobble * 0.7; // a emenda entre os trechos sai torta
	float id = floor(x);
	float blend = smoothstep(0.75, 1.0, x - id);
	vec3 pa = patch_pick(id);
	vec3 pb = patch_pick(id + 1.0);
	vec2 base = vec2(along, v) / tile_meters;
	vec2 dx = dFdx(base); // o mesmo para todos os trechos: sem risco na emenda
	vec2 dy = dFdy(base);
	vec2 uv_a = base * vec2(pa.z, 1.0) + pa.xy;
	vec2 uv_b = base * vec2(pb.z, 1.0) + pb.xy;
	vec2 da_x = dx * vec2(pa.z, 1.0);
	vec2 da_y = dy * vec2(pa.z, 1.0);
	vec2 db_x = dx * vec2(pb.z, 1.0);
	vec2 db_y = dy * vec2(pb.z, 1.0);
	vec3 col = mix(textureGrad(color_tex, uv_a, da_x, da_y).rgb, textureGrad(color_tex, uv_b, db_x, db_y).rgb, blend);
	vec2 nm_a = textureGrad(normal_tex, uv_a, da_x, da_y).rg * 2.0 - 1.0;
	vec2 nm_b = textureGrad(normal_tex, uv_b, db_x, db_y).rg * 2.0 - 1.0;
	vec2 nm = mix(nm_a * vec2(pa.z, 1.0), nm_b * vec2(pb.z, 1.0), blend); // virado, o relevo vira junto
	float rough = mix(textureGrad(rough_tex, uv_a, da_x, da_y).r, textureGrad(rough_tex, uv_b, db_x, db_y).r, blend);

	col = mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))), col, saturation) * exposure;
	col *= mix(0.85, 1.08, (texture(noise_tex, vec2(along, v) / 19.0).r + texture(noise_tex, vec2(along, v) / 31.7 + vec2(0.5)).r) * 0.5); // trechos um pouco mais claros ou escuros

	ALBEDO = col * tint.rgb;
	ROUGHNESS = rough;
	float nz = sqrt(max(1.0 - dot(nm, nm), 0.04));
	vec3 wn = normalize(t * nm.x * 0.6 + up * nm.y * 0.6 + n * nz);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
