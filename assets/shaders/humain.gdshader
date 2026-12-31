shader_type spatial;
render_mode cull_disabled;
// Survivants. La texture est grise, de moyenne 0,5 : on la teinte avec la couleur choisie.
uniform sampler2D dessin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform vec3 couleur : source_color = vec3(1.0);
uniform int matiere = 0;            // 0 peau, 1 tissu, 2 cuir, 3 poil, 4 yeux

void fragment() {
	vec4 t = texture(dessin, UV);
	vec3 c = t.rgb * couleur * 2.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	if (matiere == 0) {
		c *= 0.80;
		ROUGHNESS = 0.58;
		SPECULAR = 0.4;
		// La peau laisse passer un peu de rouge sur les bords
		c *= mix(vec3(1.0), vec3(1.12, 0.96, 0.92), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
	} else if (matiere == 2) {
		ROUGHNESS = 0.55;
	} else if (matiere == 3) {
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		ROUGHNESS = 0.62;
	} else if (matiere == 4) {
		c = t.rgb * 0.95;
		ROUGHNESS = 0.08;
		SPECULAR = 0.6;
	}
	if (matiere < 3) {
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = 1.0;
	}
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= matiere == 3 ? 0.8 : 0.45;
	}
}
