shader_type spatial;
render_mode cull_disabled;
// Mailles d'un filet, dessinées par les coordonnées de texture.
uniform vec4 couleur : source_color = vec4(0.62, 0.52, 0.34, 1.0);
uniform vec2 mailles = vec2(16.0, 8.0);

void fragment() {
	vec2 p = UV * mailles;
	vec2 q = abs(fract(vec2(p.x + p.y, p.x - p.y)) - 0.5);
	float fil = max(q.x, q.y);
	ALBEDO = couleur.rgb;
	ROUGHNESS = 0.95;
	ALPHA = step(0.41, fil);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
