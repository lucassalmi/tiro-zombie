// Folha de quadros da explosão simulada (Blender, fumaça + fogo), sempre virada para a câmera.
// A folha guarda a cor já multiplicada pela opacidade: o fogo soma luz e a fumaça tampa o fundo.
// Duas formas de usar: num quadrado solto (os valores "instance" mandam) ou em partículas
// (o giro e a idade vêm de cada partícula, e a cor da partícula escurece/some).
shader_type spatial;
// A névoa do jogo pinta o quadrado inteiro (até onde é transparente) e deixa um quadrado cinza;
// por isso ela fica desligada aqui e é feita à mão, só onde tem fumaça ou fogo.
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec2 grid = vec2(8.0, 8.0);
uniform bool particles = false;
uniform float frame_from = 0.0; // partículas: quadro no começo da vida
uniform float frame_to = 63.0; // partículas: quadro no fim da vida
uniform float soft_distance = 1.5; // some perto do chão em vez de cortar reto
// Quadro solto: puxa o quadro tantos metros para a câmera e encolhe na mesma conta. Na tela fica igual,
// mas o quadro deixa de atravessar o chão (com a câmera do alto, o chão cortava a bola numa linha reta).
uniform float toward_camera = 0.0;
uniform float hot_boost = 1.0; // partículas: brilho extra das partes quentes
uniform vec3 fog_color = vec3(0.45, 0.45, 0.52);
uniform float fog_density = 0.0;

instance uniform float frame = 0.0;
instance uniform float spin = 0.0;
instance uniform float fade = 1.0;
instance uniform float glow = 1.0;
instance uniform vec3 tint = vec3(1.0);

varying float v_frame;
varying float v_fade;
varying float v_glow;
varying vec3 v_tint;

vec4 cell(vec2 uv, float f) {
	float n = grid.x * grid.y;
	f = clamp(f, 0.0, n - 1.0);
	vec2 c = vec2(mod(f, grid.x), floor(f / grid.x));
	return texture(sheet, (c + clamp(uv, 0.002, 0.998)) / grid);
}

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float a = particles ? INSTANCE_CUSTOM.x : spin;
	float ca = cos(a);
	float sa = sin(a);
	vec2 v = VERTEX.xy * s;
	VERTEX = vec3(ca * v.x - sa * v.y, sa * v.x + ca * v.y, 0.0);
	vec4 center = MODEL_MATRIX[3];
	if (!particles && toward_camera > 0.0) {
		vec3 to_cam = INV_VIEW_MATRIX[3].xyz - center.xyz;
		float dist = length(to_cam);
		float d = min(toward_camera, dist * 0.6);
		center.xyz += to_cam / dist * d;
		VERTEX *= (dist - d) / dist;
	}
	mat4 world = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], center);
	MODELVIEW_MATRIX = VIEW_MATRIX * world;
	if (particles) {
		v_frame = mix(frame_from, frame_to, INSTANCE_CUSTOM.y);
		v_fade = COLOR.a;
		v_tint = COLOR.rgb;
		v_glow = hot_boost;
	} else {
		v_frame = frame;
		v_fade = fade;
		v_tint = tint;
		v_glow = glow;
	}
}

void fragment() {
	float f0 = floor(v_frame);
	vec4 c = mix(cell(UV, f0), cell(UV, f0 + 1.0), v_frame - f0);
	// partes quentes (fogo) brilham além do branco para o "glow" da tela pegar
	float hot = smoothstep(0.18, 0.75, max(c.r - c.b, 0.0));
	vec3 col = c.rgb * mix(v_tint, vec3(1.0), hot) * mix(1.0, v_glow, hot);
	// fumaça macia onde encosta no chão
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -view.z / view.w;
	float soft = clamp((scene_z + VERTEX.z) / soft_distance, 0.0, 1.0);
	float k = v_fade * soft;
	float fog = 1.0 - exp(-fog_density * length(VERTEX));
	ALBEDO = mix(col, fog_color * c.a, fog) * k;
	ALPHA = c.a * k;
}
