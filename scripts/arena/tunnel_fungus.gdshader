shader_type spatial;

// A carne, as raízes e os dentes da boca do túnel (shine = 0) e as bolsas de esporo (shine = 1). A cor vem dos vértices: RGB
// em gama e A = quanto aquele pedaço respira (nas bolsas, também o tempo de cada uma). O relógio é o do jogo (pulse_time),
// então com o jogo pausado o pulso para.

uniform float pulse_time = 0.0;
uniform float shine = 0.0;
uniform float glow = 1.6;
uniform vec3 vein_color : source_color = vec3(0.50, 0.72, 0.06);
uniform float vein_glow = 0.34;
uniform float breathe = 0.014;
uniform float wet_min = 0.34;

varying vec3 local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

void vertex() {
	float beat = sin(pulse_time * 1.7 - (VERTEX.z * 2.1 + VERTEX.y * 1.3) + COLOR.a * 6.0);
	VERTEX += NORMAL * (beat * breathe * COLOR.a);
	local_pos = VERTEX;
}

void fragment() {
	// o MSAA pode extrapolar a cor para um pouco abaixo de zero na beira do triângulo: pow de negativo vira NaN (ponto branco)
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float n = vnoise(local_pos * 16.0);
	float fine = vnoise(local_pos * 47.0);
	// veias: linhas finas onde o ruído cruza o meio
	float vein = smoothstep(0.92, 0.995, 1.0 - abs(vnoise(local_pos * 8.0 + vec3(3.1)) * 2.0 - 1.0));
	// a onda sai do fundo da goela e corre para fora
	float away = length(local_pos - vec3(0.0, -1.3, 0.2));
	float wave = pow(max(0.5 + 0.5 * sin(away * 3.4 - pulse_time * 2.0), 0.0), 3.0);

	ALBEDO = base * (0.55 + 0.9 * n) * mix(1.0 - 0.4 * vein, 0.35, shine);
	// no chão do poço a luz verde fica a um palmo: ali fosco, senão a língua vira um borrão de brilhos
	float deep = 1.0 - smoothstep(-1.45, -0.95, local_pos.y);
	ROUGHNESS = mix(mix(wet_min, 0.70, fine), 0.92, deep);
	SPECULAR = mix(0.45, 0.15, deep);

	// relevo encaroçado, pelas derivadas da tela
	float h = n * 0.7 + fine * 0.3;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	// o resto somado evita o vetor zero (que vira um ponto branco estourado no brilho)
	NORMAL = normalize(abs(det) * NORMAL - grad * mix(0.026, 0.008, deep) + NORMAL * 1e-8);

	// a bolsa: membrana escura e manchada, o miolo aceso e a borda apagada
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	rim *= rim;
	float beat = 0.70 + 0.30 * sin(pulse_time * 1.7 + COLOR.a * 6.2832);
	float spots = 1.0 - 0.8 * smoothstep(0.56, 0.72, vnoise(local_pos * 58.0));
	vec3 sac = base * glow * beat * mix(0.10, 1.35, smoothstep(0.30, 0.78, n)) * spots * (1.0 - 0.8 * rim);
	// o brilho vem de baixo: as veias só acendem de dentro do poço para a soleira
	float low = 1.0 - smoothstep(-0.90, 0.25, local_pos.y);
	vec3 veins = vein_color * (vein_glow * vein * (0.25 + wave) * low * step(0.48, COLOR.a)); // só nas raízes e costelas (na língua viraria uma placa de circuito)
	EMISSION = mix(veins, sac, shine);
}
