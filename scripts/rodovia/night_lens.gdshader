shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;

// O efeito fica no mundo 3D. A mira e os textos são desenhados em outra camada.
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 axis = uv * 2.0 - 1.0;
	float r2 = dot(axis, axis);
	float edge = smoothstep(0.13, 1.65, r2);
	vec2 offset = SCREEN_PIXEL_SIZE * axis * (1.8 * edge);
	vec3 raw = texture(frame, uv).rgb;
	vec3 left = texture(frame, uv - offset).rgb;
	vec3 right = texture(frame, uv + offset).rgb;
	vec3 color = mix(raw, vec3(right.r, (left.g + right.g) * 0.5, left.b), 0.52);
	vec2 tangent = vec2(-offset.y, offset.x);
	vec3 soft = 0.25 * (left + right + texture(frame, uv + tangent).rgb + texture(frame, uv - tangent).rgb);
	color = mix(color, soft, edge * 0.65);
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(luma), color, 0.81);
	color *= mix(vec3(0.82, 0.90, 1.12), vec3(1.04, 0.99, 1.01), smoothstep(0.06, 0.70, luma));
	color = max(vec3(0.0), (color - 0.008) * 1.05);
	color *= 1.0 - edge * 0.50;
	vec2 cell = floor(FRAGCOORD.xy) + mod(floor(TIME * 20.0), 53.0) * vec2(3.0, 13.0);
	float grain = fract(52.982 * fract(dot(cell, vec2(0.06711056, 0.00583715)))) - 0.5;
	color += grain * (0.013 + 0.061 * smoothstep(0.02, 0.45, luma));
	COLOR = vec4(color, 1.0);
}
