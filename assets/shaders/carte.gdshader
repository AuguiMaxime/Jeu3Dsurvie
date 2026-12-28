shader_type canvas_item;
// Vieillit le terrain de la carte : couleurs passées, grain et taches du parchemin.

uniform sampler2D papier : repeat_enable, filter_linear;

void fragment() {
	vec3 c = COLOR.rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 feuille = texture(papier, FRAGCOORD.xy / 512.0).rgb;
	feuille = mix(vec3(dot(feuille, vec3(0.333))), feuille, 0.55);
	vec3 encre = mix(vec3(0.30, 0.21, 0.13), vec3(1.0, 0.95, 0.84), smoothstep(0.02, 0.80, l));
	vec3 lavis = mix(vec3(l), c, 1.25) * 1.35 + vec3(0.06, 0.10, 0.12);
	COLOR = vec4(mix(encre, lavis, 0.66) * feuille * 1.3, 1.0);
}
