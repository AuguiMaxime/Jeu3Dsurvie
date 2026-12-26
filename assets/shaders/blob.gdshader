shader_type spatial;
// Peau de blob : gélatine un peu translucide, ventre clair, taches sur le dos.
instance uniform vec4 couleur : source_color = vec4(0.5, 0.3, 0.7, 1.0);
uniform float dessin = 1.0;      // 1 sur le corps, 0 sur les membres
varying vec3 local;

float hasard(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float bruit(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hasard(i), hasard(i + vec3(1, 0, 0)), f.x), mix(hasard(i + vec3(0, 1, 0)), hasard(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hasard(i + vec3(0, 0, 1)), hasard(i + vec3(1, 0, 1)), f.x), mix(hasard(i + vec3(0, 1, 1)), hasard(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { local = VERTEX; }

void fragment() {
	vec3 c = couleur.rgb;
	float ventre = smoothstep(0.26, 0.10, length(vec2(local.x, (local.y - 0.33) * 0.8))) * smoothstep(0.0, 0.12, local.z) * dessin;
	float taches = smoothstep(0.60, 0.68, bruit(local * 11.0 + couleur.rgb * 9.0)) * smoothstep(0.10, -0.10, local.z) * dessin;
	c = mix(c, c * 0.62, taches * 0.7);
	c = mix(c, mix(c, vec3(0.85, 0.82, 0.68), 0.38), ventre);
	c *= mix(1.0, mix(0.72, 1.06, smoothstep(0.08, 0.75, local.y)), dessin);
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c;
	EMISSION = couleur.rgb * bord * 0.22;
	ROUGHNESS = 0.48;
	SPECULAR = 0.35;
}
