shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform sampler2D profondeur : hint_depth_texture, filter_linear;
uniform sampler2D milieux : filter_linear, repeat_disable;
uniform float demi = 512.0;
varying vec3 monde;
float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
float vague(vec2 p) { return bruit(p * 0.35 + TIME * 0.35) * 0.6 + bruit(p * 1.1 - TIME * 0.5) * 0.4; }
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = texture(profondeur, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float epaisseur = max(0.0, VERTEX.z - v.z / v.w);
	vec2 p = monde.xz;
	float e = 0.25;
	float h = vague(p);
	vec3 n = normalize(vec3(h - vague(p + vec2(e, 0)), 1.4, h - vague(p + vec2(0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float mousse = smoothstep(0.55, 0.0, epaisseur + h * 0.25);
	vec4 m = texture(milieux, (monde.xz + demi) / (demi * 2.0));
	vec3 eau = mix(vec3(0.05, 0.20, 0.20), vec3(0.015, 0.07, 0.10), smoothstep(0.0, 6.0, epaisseur));
	eau = mix(eau, mix(vec3(0.075, 0.080, 0.030), vec3(0.030, 0.034, 0.014), smoothstep(0.0, 1.2, epaisseur)), m.z);
	mousse *= 1.0 - m.z * 0.85;
	ALBEDO = mix(eau, vec3(0.75, 0.82, 0.8), mousse * 0.7);
	ALPHA = clamp(0.45 + epaisseur * (0.18 + m.z * 0.6) + mousse * 0.3, 0.0, 0.97);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
