shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Grottes : dehors, la même matière que le terrain ; dedans, de la roche nue. COLOR.r = part d'intérieur.
#include "res://assets/shaders/terrain.gdshaderinc"
uniform vec3 teinte = vec3(1.0);
uniform float brillant = 0.0;
varying vec3 ou;
varying vec3 nm;

void vertex() {
	ou = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
}

void fragment() {
	vec3 n = normalize(nm);
	float loin = length(VERTEX);
	Sol s = matiere(ou, n, loin);
	if (COLOR.r > 0.01) {
		vec3 tri = pow(abs(n), vec3(4.0));
		tri /= tri.x + tri.y + tri.z;
		vec2 ux = ou.zy / 5.0; vec2 uy = ou.xz / 5.0; vec2 uz = ou.xy / 5.0;
		vec3 c = texture(roche_c, ux).rgb * tri.x + texture(roche_c, uy).rgb * tri.y + texture(roche_c, uz).rgb * tri.z;
		vec3 r = texture(roche_n, ux).rgb * tri.x + texture(roche_n, uy).rgb * tri.y + texture(roche_n, uz).rgb * tri.z;
		c = vec3(gris(c)) * teinte * (0.75 + bruit(ou.xz * 0.5 + ou.y) * 0.5);
		float sol_plat = smoothstep(0.8, 0.95, n.y);
		c = mix(c, texture(terre_c, uy * 1.6).rgb * teinte * 0.7, sol_plat * 0.75);
		vec2 d = (r.xy - 0.5) * 2.0;
		vec3 nn = normalize(n + (tri.x * vec3(0.0, d.y, d.x) + tri.z * vec3(d.x, d.y, 0.0) + tri.y * vec3(d.x, 0.0, d.y)) * 1.2);
		s.couleur = mix(s.couleur, c, COLOR.r);
		s.normale = normalize(mix(s.normale, nn, COLOR.r));
		s.rugosite = mix(s.rugosite, mix(0.85, 0.25, brillant), COLOR.r);
	}
	peindre(s, ou, n, loin);
	ALBEDO = s.couleur;
	NORMAL = normalize((VIEW_MATRIX * vec4(s.normale, 0.0)).xyz);
	ROUGHNESS = s.rugosite;
	SPECULAR = 0.3;
}
