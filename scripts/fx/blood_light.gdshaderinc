// A conta de luz do sangue (chão e muro): a do motor (Burley + GGX) e, molhado, um brilho largo e macio que aparece
// nas beiradas viradas para a luz. Tudo aqui depende de uma luz batendo: de noite nada acende sozinho.
uniform float shine_power = 0.55; // força do brilho largo
uniform float shine_tight = 24.0; // quanto maior, menor a mancha de luz (no muro, em pé, ela precisa ser mais larga)
const float GLINT_MAX = 0.03; // o máximo de brilho que cada luz dá

varying float gloss; // 1 = molhado, 0 = seco (fragment -> light)

void light() {
	vec3 h = normalize(VIEW + LIGHT);
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float ndv = max(dot(NORMAL, VIEW), 1e-4);
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float fd90 = 2.0 * ldh * ldh * ROUGHNESS - 0.5;
	float burley = (1.0 + fd90 * pow(1.0 - ndv, 5.0)) * (1.0 + fd90 * pow(1.0 - ndl, 5.0)) * ndl / PI;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * burley;
	float alpha = ROUGHNESS * ROUGHNESS;
	float a = ndh * alpha;
	float k = alpha / (1.0 - ndh * ndh + a * a);
	float d = k * k / PI;
	float g = 0.5 / mix(2.0 * ndl * ndv, ndl + ndv, alpha);
	float f = 0.04 + 0.96 * pow(1.0 - ldh, 5.0);
	float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW * 1.6)), 0.0, 1.0), shine_tight) * gloss * shine_power;
	vec3 glint = LIGHT_COLOR * ATTENUATION * (SPECULAR_AMOUNT * ndl * d * g * f + shine * sqrt(ndl) / PI);
	SPECULAR_LIGHT += min(glint, vec3(GLINT_MAX)); // uma luz colada na poça (a da caixa de munição) não a acende inteira
}
