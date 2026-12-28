shader_type spatial;
render_mode diffuse_burley;
// Le sol du monde. La hauteur vient d'une image : le même maillage plat sert partout, à plusieurs finesses.
// UV.y = 1 sur la jupe qui cache les raccords entre deux finesses.
#include "res://assets/shaders/terrain.gdshaderinc"
uniform sampler2D hauteurs : filter_linear, repeat_disable;
uniform vec4 pinceau = vec4(0.0);      // éditeur : x, z, rayon, visible
varying vec2 ou;

float haut(vec2 w) { return texture(hauteurs, (w + demi) / pas / points + 0.5 / points).r; }

void vertex() {
	ou = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float h = texelFetch(hauteurs, ivec2(round((ou + demi) / pas)), 0).r;
	VERTEX.y = h - UV.y * 9.0;
	NORMAL = vec3(0.0, 1.0, 0.0);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(vec3(haut(ou - vec2(pas, 0.0)) - haut(ou + vec2(pas, 0.0)), 2.0 * pas, haut(ou - vec2(0.0, pas)) - haut(ou + vec2(0.0, pas))));
	vec3 p = vec3(ou.x, haut(ou), ou.y);
	Sol s = matiere(p, n, length(VERTEX));
	peindre(s, p, n, length(VERTEX));
	ALBEDO = s.couleur;
	NORMAL = normalize((VIEW_MATRIX * vec4(s.normale, 0.0)).xyz);
	ROUGHNESS = s.rugosite;
	SPECULAR = 0.25;
	if (pinceau.w > 0.0) {
		float d = distance(ou, pinceau.xy);
		float t = max(0.12, length(VERTEX) * 0.004);
		float bord = smoothstep(t, 0.0, abs(d - pinceau.z));
		EMISSION = vec3(1.0, 0.72, 0.25) * (bord + 0.06 * step(d, pinceau.z));
	}
}
