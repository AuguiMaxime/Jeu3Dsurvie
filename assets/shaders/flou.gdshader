shader_type spatial;
// Un nuage qui brouille ce qu'il y a derrière lui : on voit que ça bouge, jamais quoi.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float graine = 0.0;
varying vec3 creux;

float vagues(vec3 p, float t) {
	return sin(p.x * 5.0 + t * 2.3) * sin(p.y * 4.0 - t * 1.9) * sin(p.z * 5.0 + t * 1.4);
}

void vertex() {
	creux = VERTEX;
	VERTEX += NORMAL * vagues(VERTEX, TIME + graine) * 0.13;
}

void fragment() {
	vec2 houle = vec2(sin(SCREEN_UV.y * 26.0 + TIME * 2.6), cos(SCREEN_UV.x * 24.0 - TIME * 2.1)) * 0.014;
	vec3 flou = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472 + graine;
		flou += textureLod(ecran, SCREEN_UV + houle + vec2(cos(a), sin(a)) * 0.022, 5.0).rgb;
	}
	flou /= 6.0;
	float n = vagues(creux * 0.6, TIME * 0.7 + graine) * 0.5 + 0.5;
	vec3 brume = mix(vec3(0.35, 0.62, 0.85), vec3(0.50, 0.85, 0.62), n);
	ALBEDO = mix(flou * 1.15, brume * (0.25 + dot(flou, vec3(0.45))), 0.50);
	ALPHA = smoothstep(0.02, 0.42, dot(NORMAL, VIEW));
}
