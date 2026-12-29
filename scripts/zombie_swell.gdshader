// Infectado estourador: a barriga e as bolsas incham (máscara: vermelho) e acendem o verde (máscara: verde).
// Um material só para todos; cada um tem o seu inchaço (instance uniform). Sem TIME: quem pulsa é o zumbi.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap;
uniform vec3 glow_color : source_color = vec3(0.55, 0.72, 0.08);

const float PUSH = 0.24; // m que a barriga avança, inchada de todo
const float SWOLLEN_GLOW = 0.12;

instance uniform float swell = 0.0; // 0 a 1
instance uniform float beat = 0.0; // força do pulso agora
instance uniform vec3 belly = vec3(0.0, 1.03, 0.02); // meio da barriga, na pose de agora

void vertex() {
	float m = textureLod(mask_tex, UV, 0.0).r;
	VERTEX += normalize(VERTEX - belly) * (m * swell * PUSH); // do meio para fora: pela normal as bolsas facetam
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = texture(rough_tex, UV).r;
	METALLIC = 0.0;
	vec2 mask = texture(mask_tex, UV).rg;
	EMISSION = glow_color * (mask.g + mask.r * swell * 0.06) * (beat + swell * SWOLLEN_GLOW);
}
