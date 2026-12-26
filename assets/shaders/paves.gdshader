shader_type spatial;
// Sol de la ville. Le masque dit ce qu'il y a où : rouge = pavés, vert = terre battue, bleu = potager.
uniform sampler2D masque : filter_linear, repeat_disable;
uniform sampler2D beton : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 monde;

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = monde.xz;
	float flou = bruit(q * 1.7) * 0.5 + bruit(q * 5.0) * 0.5;
	vec4 m = texture(masque, UV + (vec2(bruit(q * 0.9), bruit(q * 0.9 + 40.0)) - 0.5) * 0.006);
	// Pavés posés en rangées décalées, un peu irréguliers
	vec2 p = q / vec2(0.26, 0.19) + vec2(bruit(q * 1.3), bruit(q * 1.3 + 9.0)) * 0.22;
	float rang = floor(p.y);
	p.x += mod(rang, 2.0) * 0.5;
	vec2 f = fract(p);
	float id = hasard(vec2(floor(p.x), rang));
	float net = clamp(1.4 - max(fwidth(p.x), fwidth(p.y)) * 2.0, 0.0, 1.0);
	float joint = smoothstep(0.02, 0.14, f.x) * smoothstep(0.98, 0.86, f.x) * smoothstep(0.02, 0.18, f.y) * smoothstep(0.98, 0.82, f.y);
	vec3 pierre = texture(beton, q * 0.35).rgb * mix(vec3(0.62, 0.59, 0.55), vec3(1.0, 0.95, 0.87), id);
	vec3 terre = mix(vec3(0.17, 0.125, 0.08), vec3(0.27, 0.205, 0.135), flou);
	vec3 pave = mix(mix(terre * 0.45, pierre, joint), pierre * 0.8, 1.0 - net);
	float use = smoothstep(0.62, 0.85, bruit(q * 0.35) * 0.7 + flou * 0.3);
	pave = mix(pave, terre, use * 0.75);
	float sillon = sin(q.y * 6.2832 / 1.1);
	vec3 potager = mix(vec3(0.10, 0.066, 0.038), vec3(0.18, 0.12, 0.07), sillon * 0.5 + 0.5) * (0.8 + flou * 0.4);
	float a = max(m.r, max(m.g, m.b));
	vec3 c = terre;
	c = mix(c, pave, smoothstep(0.35, 0.6, m.r + (flou - 0.5) * 0.3));
	c = mix(c, potager, smoothstep(0.4, 0.6, m.b));
	ALBEDO = c;
	float pav = m.r * net * (1.0 - use);
	NORMAL_MAP = normalize(vec3((f.x - 0.5) * 0.5 * pav, (f.y - 0.5) * 0.5 * pav, 1.0)) * 0.5 + 0.5;
	ALPHA = smoothstep(0.25, 0.7, a + (flou - 0.5) * 0.5);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
