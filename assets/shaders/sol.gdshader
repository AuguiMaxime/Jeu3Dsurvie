shader_type spatial;
render_mode diffuse_burley, specular_disabled;
varying vec3 monde;
varying vec3 nor;

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { monde = VERTEX; nor = NORMAL; }
void fragment() {
	float n = bruit(monde.xz * 0.12) * 0.6 + bruit(monde.xz * 0.7) * 0.4;
	float fin = bruit(monde.xz * 4.0);
	vec3 herbe = mix(vec3(0.10, 0.17, 0.045), vec3(0.19, 0.25, 0.07), n);
	vec3 terre = mix(vec3(0.17, 0.115, 0.065), vec3(0.24, 0.17, 0.10), n);
	vec3 roche = mix(vec3(0.20, 0.20, 0.20), vec3(0.32, 0.31, 0.29), bruit(monde.xz * 0.9 + monde.y * 1.3));
	vec3 sable = mix(vec3(0.46, 0.39, 0.25), vec3(0.55, 0.48, 0.32), n);
	float pente = 1.0 - normalize(nor).y;
	vec3 c = mix(herbe, terre, smoothstep(0.62, 0.78, n) * 0.6);
	c = mix(c, terre, smoothstep(0.10, 0.17, pente + n * 0.03));
	c = mix(c, roche, smoothstep(0.20, 0.30, pente + n * 0.05));
	c = mix(c, roche, smoothstep(30.0, 42.0, monde.y + n * 8.0));
	c = mix(sable, c, smoothstep(0.9, 2.0, monde.y + n * 0.6));
	c *= mix(1.0, 0.45, smoothstep(0.5, -4.0, monde.y));
	ALBEDO = c * (0.88 + fin * 0.24);
	ROUGHNESS = 0.95;
}
