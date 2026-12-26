shader_type sky;
uniform vec4 haut : source_color;
uniform vec4 bas : source_color;
uniform vec4 couleur_nuage : source_color;
uniform float clarte = 1.0;
uniform float couvert = 0.0;

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * bruit(p); p = p * 2.03 + 17.0; a *= 0.5; }
	return s;
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(bas.rgb, haut.rgb, pow(clamp(y * 1.5, 0.0, 1.0), 0.55));
	if (EYEDIR.y > 0.02) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.12);
		float etoile = step(0.9965, hasard(floor(p * 90.0))) * (1.0 - clarte) * smoothstep(0.05, 0.3, y);
		c += vec3(etoile) * 0.8;
		float n = fbm(p * 0.9 + vec2(TIME * 0.006, TIME * 0.002));
		float m = smoothstep(0.50, 0.78, n) * smoothstep(0.02, 0.22, y);
		c = mix(c, couleur_nuage.rgb * mix(0.82, 1.05, smoothstep(0.8, 0.5, n)), m * 0.75);
		// Temps de pluie : une couche grise cache tout
		vec3 gris = mix(vec3(0.02, 0.025, 0.035), vec3(0.40, 0.43, 0.46), clarte) * mix(0.78, 1.12, n);
		c = mix(c, gris, couvert * 0.94 * smoothstep(0.02, 0.18, EYEDIR.y));
	}
	if (LIGHT0_ENABLED) {
		float d = dot(EYEDIR, LIGHT0_DIRECTION);
		float disque = smoothstep(0.9990, 0.9994, d);
		c += LIGHT0_COLOR * (disque * mix(1.2, 5.0, clarte) + pow(max(d, 0.0), 220.0) * 0.35 * mix(0.3, 1.0, clarte)) * step(0.0, EYEDIR.y + 0.02) * (1.0 - couvert);
	}
	COLOR = c;
}
