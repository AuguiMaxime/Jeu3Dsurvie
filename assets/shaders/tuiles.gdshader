shader_type spatial;
// Toits en tuiles ou en ardoises, dessinés rangée par rangée. UV = mètres, v monte vers le faîte.
uniform vec3 teinte : source_color = vec3(0.45, 0.22, 0.15);
uniform vec2 tuile = vec2(0.24, 0.30);
uniform float mousse = 0.35;
varying vec3 monde;

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV / tuile;
	float rang = floor(p.y);
	p.x += mod(rang, 2.0) * 0.5;
	vec2 f = fract(p);
	float id = hasard(vec2(floor(p.x), rang));
	// De loin les tuiles deviennent plus petites que les pixels : on fond le détail
	float net = clamp(1.4 - max(fwidth(p.x), fwidth(p.y)) * 2.0, 0.0, 1.0);
	float joint = smoothstep(0.0, 0.09, f.x) * smoothstep(1.0, 0.91, f.x);
	float ombre = mix(0.45, 1.0, smoothstep(0.0, 0.16, f.y));
	vec3 c = teinte * mix(1.0, (0.72 + id * 0.5) * mix(0.55, 1.0, joint) * ombre, net) * mix(0.82, 1.0, net);
	float m = bruit(monde.xz * 0.8) * 0.65 + bruit(monde.xz * 4.0) * 0.35;
	c = mix(c, vec3(0.12, 0.15, 0.05), smoothstep(1.0 - mousse, 1.15 - mousse * 0.6, m) * 0.75);
	c *= 0.8 + 0.3 * bruit(monde.xz * 0.35);
	ALBEDO = c;
	NORMAL_MAP = normalize(vec3((0.5 - f.x) * -0.55 * net, 0.42 * net * (0.6 - f.y), 1.0)) * 0.5 + 0.5;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
