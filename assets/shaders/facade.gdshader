shader_type spatial;
// Murs, sols et toits de la ville : texture en mètres, crépi qui s'écaille, saleté en bas des murs.
// UV = mètres, UV2.x = 1 dehors et 0 dedans, UV2.y = hauteur au-dessus du sol.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rugosite : hint_roughness_g, filter_linear_mipmap, repeat_enable;
uniform sampler2D dessous : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dessous_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float gris = 0.0;          // 1 = ne garde que les nuances, pour recolorer
uniform float metres = 2.0;        // largeur couverte par la texture
uniform float ecaille = 0.0;       // part du crépi tombée
uniform float salete = 1.0;
uniform float profondeur = 1.0;
varying vec3 monde;

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = UV / metres;
	vec3 c = texture(couleur, uv).rgb;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * 1.6, gris) * teinte;
	vec3 n = texture(relief, uv).rgb;
	float r = texture(rugosite, uv).g;
	vec2 q = vec2(monde.x + monde.z, monde.y);
	float tache = bruit(q * 0.55) * 0.6 + bruit(q * 2.3) * 0.28 + bruit(q * 9.0) * 0.12;
	if (ecaille > 0.0 && UV2.x > 0.5) {
		float seuil = ecaille * (1.0 + 0.7 * smoothstep(1.6, 0.0, UV2.y));
		float trou = smoothstep(seuil, seuil - 0.025, tache);
		float bord = smoothstep(seuil + 0.05, seuil, tache) * (1.0 - trou);
		c = mix(c * (1.0 - bord * 0.35), texture(dessous, UV / 1.6).rgb * vec3(0.62, 0.55, 0.5), trou);
		n = mix(n, texture(dessous_relief, UV / 1.6).rgb, trou);
	}
	if (UV2.x > 0.5) {
		float pluie = bruit(vec2(q.x * 3.5, q.y * 0.25));
		float bas = smoothstep(1.3, 0.0, UV2.y + tache * 0.8 - 0.3);
		c *= 1.0 - salete * (0.24 * smoothstep(0.5, 0.9, pluie) + 0.18 * tache);
		c = mix(c, vec3(0.13, 0.115, 0.08), salete * bas * 0.6);
	} else {
		c *= 0.86;
	}
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = profondeur;
	ROUGHNESS = clamp(r, 0.35, 1.0);
	SPECULAR = 0.3;
}
