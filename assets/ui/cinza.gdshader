shader_type canvas_item;
// Foto da arma sem cor e escura, no cartão que o jogador não pode pagar.

uniform float brightness = 0.55;

void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)) * brightness;
	COLOR.rgb = vec3(grey);
}
