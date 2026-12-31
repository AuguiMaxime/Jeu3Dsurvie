shader_type canvas_item;
// Tout l'écran se brouille et tangue, avec des couleurs de guimauve.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float force = 0.0;

void fragment() {
	vec2 houle = vec2(sin(SCREEN_UV.y * 9.0 + TIME * 3.0), cos(SCREEN_UV.x * 8.0 - TIME * 2.4)) * 0.03 * force;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472 + TIME * 0.5;
		c += textureLod(ecran, SCREEN_UV + houle + vec2(cos(a), sin(a)) * 0.02 * force, 5.0 * force).rgb;
	}
	c /= 6.0;
	float n = sin(SCREEN_UV.x * 5.0 + TIME) * sin(SCREEN_UV.y * 4.0 - TIME * 1.3) * 0.5 + 0.5;
	COLOR = vec4(mix(c, mix(vec3(0.35, 0.62, 0.85), vec3(0.95, 0.85, 0.45), n), 0.45 * force), 1.0);
}
