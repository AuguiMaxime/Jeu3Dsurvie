shader_type spatial;
render_mode cull_disabled;
// Matière des tenues. UV et UV2.x portent la position au repos, en mètres : le motif suit le corps quand il bouge.
uniform vec3 couleur : source_color = vec3(0.5);
uniform vec3 usure : source_color = vec3(0.6);
uniform float metal = 0.0;
uniform float rugosite = 0.9;
uniform int motif = 0;      // 0 uni, 1 matelassé, 2 cuir, 3 tôle, 4 laine

float hasard(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bruit(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hasard(i), hasard(i + vec3(1, 0, 0)), f.x), mix(hasard(i + vec3(0, 1, 0)), hasard(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hasard(i + vec3(0, 0, 1)), hasard(i + vec3(1, 0, 1)), f.x), mix(hasard(i + vec3(0, 1, 1)), hasard(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 p = vec3(UV, UV2.x);
	float taches = bruit(p * 22.0) * 0.6 + bruit(p * 55.0) * 0.4;
	vec3 c = couleur;
	float r = rugosite;
	float m = metal;
	vec3 haut = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	if (motif == 1) {          // boudins cousus tous les six centimètres
		float b = fract(p.y / 0.06) * 2.0 - 1.0;
		c *= mix(1.0, 0.55, smoothstep(0.82, 1.0, abs(b))) * mix(0.92, 1.05, taches);
		NORMAL = normalize(NORMAL + haut * b * abs(b) * 0.55);
	} else if (motif == 2) {
		c = mix(c * 0.78, usure, smoothstep(0.35, 0.85, taches) * 0.55);
		r = mix(r, r * 0.75, taches);
	} else if (motif == 3) {   // tôle martelée, un peu rouillée
		float rouille = smoothstep(0.56, 0.72, bruit(p * 14.0) * 0.7 + bruit(p * 48.0) * 0.3);
		c = mix(c * mix(0.75, 1.1, taches), usure, rouille * 0.8);
		m = metal * (1.0 - rouille * 0.8);
		r = mix(r, 0.9, rouille);
		NORMAL = normalize(NORMAL + (vec3(bruit(p * 30.0), bruit(p * 30.0 + 7.0), 0.5) - 0.5) * 0.28);
	} else if (motif == 4) {   // côtes de laine
		float a = sin(atan(p.x, p.z - 0.05) * 46.0);
		c *= mix(0.72, 1.06, a * 0.5 + 0.5) * mix(0.9, 1.05, taches);
	}
	ALBEDO = c;
	METALLIC = m;
	ROUGHNESS = r;
}
