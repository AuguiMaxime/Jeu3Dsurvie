// Matières du sol, partagées par le terrain et l'extérieur des grottes.
uniform sampler2D milieux : filter_linear, repeat_disable;      // neige, désert, marais, ville morte
uniform sampler2D routes : filter_linear, repeat_disable;
uniform sampler2D herbe_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D herbe_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gres_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D neige_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float demi = 512.0;
uniform float pas = 2.0;
uniform float points = 513.0;

// Sols peints dans l'éditeur, par cases de 2 m : voir scripts/monde/peinture.gd
uniform sampler2D peints : filter_nearest, repeat_disable;
uniform sampler2D beton_sol_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carrelage_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D parquet_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 peint_coin = vec2(0.0);
uniform int peint_cote = 0;

struct Sol { vec3 couleur; vec3 normale; float rugosite; };

float hasard(vec2 p) { return fract(sin(dot(mod(p, 1024.0), vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}
float gris(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

Sol matiere(vec3 p, vec3 n, float loin) {
	Sol s;
	vec2 q = p.xz;
	float large = bruit(q * 0.045) * 0.55 + bruit(q * 0.17) * 0.3 + bruit(q * 0.9) * 0.15;
	float moyen = bruit(q * 0.31 + 40.0);
	vec4 m = texture(milieux, (q + demi) / (demi * 2.0));
	// Les lisières se mélangent par taches plutôt qu'en dégradé
	float trouble = (bruit(q * 0.06 + 9.0) * 0.6 + bruit(q * 0.35) * 0.4 - 0.5) * 0.9;
	float grain = (bruit(q * 1.7 + 5.0) + bruit(q * 5.3) * 0.5 - 0.75) * 0.16;
	// La neige a un bord net, les autres milieux un fondu plus doux
	vec4 w = clamp((m + (trouble + grain) * m * (1.0 - m) * 4.0 - 0.5) * vec4(9.0, 4.0, 3.0, 3.0) + 0.5, 0.0, 1.0);
	float foret = clamp(1.0 - w.x - w.y - w.z - w.w, 0.0, 1.0);
	w /= max(foret + w.x + w.y + w.z + w.w, 0.001);

	vec3 tex_h = texture(herbe_c, q / 7.0).rgb;
	vec3 tex_t = texture(terre_c, q / 3.1).rgb;
	vec3 tex_g = texture(gres_c, q / 6.0).rgb;
	float gh = gris(tex_h) / 0.115;
	float gt = gris(tex_t) / 0.225;
	float gg = gris(tex_g) / 0.42;
	float relief_loin = 1.0 - smoothstep(60.0, 160.0, loin);

	// Une couche par milieu
	vec3 verdure = mix(vec3(0.075, 0.115, 0.030), vec3(0.150, 0.185, 0.055), large) * mix(1.0, gh, 0.75);
	vec3 humus = mix(vec3(0.115, 0.078, 0.045), vec3(0.185, 0.130, 0.078), moyen) * mix(1.0, gt, 0.8);
	vec3 c_foret = mix(verdure, humus, smoothstep(0.50, 0.68, large * 0.7 + moyen * 0.3));
	vec3 c_neige = mix(vec3(0.62, 0.68, 0.76), vec3(0.82, 0.85, 0.88), large) * mix(1.0, gg, 0.06);
	float rides = sin(q.x * 1.6 + q.y * 0.9 + bruit(q * 0.22) * 9.0) * 0.5 + 0.5;
	vec3 c_desert = mix(vec3(0.42, 0.275, 0.145), vec3(0.56, 0.395, 0.225), large) * mix(1.0, gg, 0.35) * (0.93 + rides * 0.09 * relief_loin);
	vec3 boue = mix(vec3(0.050, 0.042, 0.026), vec3(0.098, 0.084, 0.050), moyen) * mix(1.0, gt, 0.85);
	vec3 c_marais = mix(boue, vec3(0.070, 0.088, 0.030) * mix(1.0, gh, 0.8), smoothstep(0.38, 0.62, large));
	vec3 c_ruine = mix(vec3(0.150, 0.135, 0.115) * mix(1.0, gt, 0.7), vec3(0.120, 0.122, 0.055) * mix(1.0, gh, 0.8), smoothstep(0.42, 0.66, large));
	vec3 c = c_foret * foret + c_neige * w.x + c_desert * w.y + c_marais * w.z + c_ruine * w.w;

	// Roche dans les pentes, projetée sur les trois axes
	float pente = 1.0 - n.y;
	vec3 tri = pow(abs(n), vec3(4.0));
	tri /= tri.x + tri.y + tri.z;
	vec2 ux = p.zy / 7.5; vec2 uz = p.xy / 7.5; vec2 uy = q / 7.5;
	vec3 r = texture(roche_c, ux).rgb * tri.x + texture(roche_c, uy).rgb * tri.y + texture(roche_c, uz).rgb * tri.z;
	vec3 rg = texture(gres_c, ux * 0.7).rgb * tri.x + texture(gres_c, uy * 0.7).rgb * tri.y + texture(gres_c, uz * 0.7).rgb * tri.z;
	float strates = bruit(vec2(p.y * 1.1 + bruit(q * 0.05) * 6.0, 3.0));
	vec3 pierre = vec3(gris(r)) * vec3(1.12, 1.06, 0.98) * 1.15;
	vec3 gres = rg * vec3(0.74, 0.55, 0.42) * (0.72 + strates * 0.5);
	pierre = mix(pierre, gres, w.y);
	float seuil = mix(0.17, 0.115, w.y) + w.x * 0.06;
	float nu = smoothstep(seuil, seuil + 0.10, pente + (large - 0.5) * 0.10);
	c = mix(c, humus, smoothstep(0.08, 0.17, pente + large * 0.04) * (foret + w.w) * 0.8);
	c = mix(c, pierre, nu);
	// Neige sur les sommets de tous les milieux, plage au bord de l'eau
	c = mix(c, c_neige, smoothstep(58.0, 78.0, p.y + large * 14.0) * smoothstep(0.42, 0.25, pente) * (1.0 - w.x));
	float plage = (1.0 - smoothstep(0.9, 2.1, p.y + large * 0.8)) * (1.0 - w.z) * (1.0 - w.x * 0.6);
	c = mix(c, vec3(0.40, 0.325, 0.205) * mix(1.0, gg, 0.4), plage);
	c *= mix(1.0, 0.42, smoothstep(0.35, -3.5, p.y));
	s.rugosite = mix(0.95, 0.62, w.x * (1.0 - nu));
	s.rugosite = mix(s.rugosite, 0.38, w.z * smoothstep(1.3, 0.2, p.y + moyen * 0.5));

	// Vieilles routes : bitume fendu, bords rongés, sable et neige qui le recouvrent
	float rt = texture(routes, ((q + demi) / pas + 0.5) / points).r;
	float bitume = smoothstep(0.42, 0.58, rt + (bruit(q * 0.8) - 0.5) * 0.45 + (bruit(q * 3.1) - 0.5) * 0.2);
	float fente = smoothstep(0.035, 0.0, abs(bruit(q * 0.55) - 0.5)) + smoothstep(0.03, 0.0, abs(bruit(q * 1.3 + 7.0) - 0.5)) * 0.6;
	float usure = bruit(q * 0.21 + 3.0);
	vec3 noir = mix(vec3(0.050, 0.050, 0.052), vec3(0.105, 0.100, 0.094), usure) * (0.72 + bruit(q * 9.0) * 0.4) * mix(1.0, gt, 0.3);
	noir = mix(noir, c * 0.6, clamp(fente, 0.0, 1.0) * 0.8);
	float couvert = smoothstep(0.46, 0.72, usure * 0.6 + large * 0.5) * (w.x * 0.95 + w.y * 0.9 + 0.25 * foret + 0.5 * w.z);
	bitume *= 1.0 - couvert;
	c = mix(c, noir, bitume);
	c = mix(c, vec3(gris(c)) * vec3(1.0, 0.92, 0.82) * 1.15, smoothstep(0.02, 0.4, rt) * (1.0 - bitume) * 0.5 * (1.0 - w.x));

	vec3 nt = texture(herbe_n, q / 7.0).rgb * (foret + w.z * 0.4) + texture(terre_n, q / 3.1).rgb * (w.w + w.z * 0.6) + texture(neige_n, q / 5.0).rgb * w.x + vec3(0.5 + cos(q.x * 1.6 + q.y * 0.9 + bruit(q * 0.22) * 9.0) * 0.10, 0.5, 1.0) * w.y;
	vec3 nr = texture(roche_n, ux).rgb * tri.x + texture(roche_n, uy).rgb * tri.y + texture(roche_n, uz).rgb * tri.z;
	vec2 d = (mix(nt.xy, texture(terre_n, q / 3.1).rg, bitume * 0.7) - 0.5) * 2.0;
	vec2 dr = (nr.xy - 0.5) * 2.0;
	float f = mix(0.25, 1.0, relief_loin);
	vec3 bosse = vec3(d.x, 0.0, d.y) * 0.75 * (1.0 - nu) + (tri.x * vec3(0.0, dr.y, dr.x) + tri.z * vec3(dr.x, dr.y, 0.0) + tri.y * vec3(dr.x, 0.0, dr.y)) * 1.1 * nu;
	s.normale = normalize(n + bosse * f);
	s.couleur = c;
	return s;
}

int peint_en(vec2 w) {
	ivec2 i = ivec2(floor((w - peint_coin) / 2.0));
	if (i.x < 0 || i.y < 0 || i.x >= peint_cote || i.y >= peint_cote) { return 0; }
	return int(texelFetch(peints, i, 0).r * 255.0 + 0.5);
}

// Trait entre deux carreaux de côté c, qui s'efface au loin.
float joint(vec2 q, float c, float e, float loin) {
	vec2 f = abs(fract(q / c) - 0.5) * c;
	return smoothstep(c * 0.5 - e, c * 0.5 - e * 0.5, max(f.x, f.y)) * (1.0 - smoothstep(25.0, 70.0, loin));
}

void peindre(inout Sol s, vec3 p, vec3 n, float loin) {
	if (peint_cote == 0) { return; }
	vec2 q = p.xz;
	int t = peint_en(q);
	if (t < 10) {          // matières naturelles : bord irrégulier
		int v = peint_en(q + (vec2(bruit(q * 0.9), bruit(q * 0.9 + 31.0)) - 0.5) * 2.4 + (vec2(bruit(q * 4.0), bruit(q * 4.0 + 17.0)) - 0.5) * 0.7);
		t = v < 10 ? v : t;
	}
	float k = smoothstep(0.42, 0.58, n.y);
	if (t == 0 || k <= 0.0) { return; }
	float large = bruit(q * 0.045) * 0.55 + bruit(q * 0.17) * 0.3 + bruit(q * 0.9) * 0.15;
	float moyen = bruit(q * 0.31 + 40.0);
	float gh = gris(texture(herbe_c, q / 7.0).rgb) / 0.115;
	float gt = gris(texture(terre_c, q / 3.1).rgb) / 0.225;
	float gg = gris(texture(gres_c, q / 6.0).rgb) / 0.42;
	float gr = gris(texture(roche_c, q / 5.0).rgb);
	vec2 nt = texture(terre_n, q / 3.1).rg;
	vec3 c;
	float rug = 0.95;
	float bosse = 0.75;
	if (t == 1) {
		c = mix(vec3(0.075, 0.115, 0.030), vec3(0.150, 0.185, 0.055), large) * mix(1.0, gh, 0.75);
		nt = texture(herbe_n, q / 7.0).rg;
	} else if (t == 2) {
		float rides = sin(q.x * 1.6 + q.y * 0.9 + bruit(q * 0.22) * 9.0) * 0.5 + 0.5;
		c = mix(vec3(0.42, 0.275, 0.145), vec3(0.56, 0.395, 0.225), large) * mix(1.0, gg, 0.35) * (0.93 + rides * 0.09);
		bosse = 0.2;
	} else if (t == 3) {
		c = mix(vec3(0.115, 0.078, 0.045), vec3(0.185, 0.130, 0.078), moyen) * mix(1.0, gt, 0.8);
	} else if (t == 4) {
		c = mix(vec3(0.62, 0.68, 0.76), vec3(0.82, 0.85, 0.88), large) * mix(1.0, gg, 0.06);
		nt = texture(neige_n, q / 5.0).rg;
		rug = 0.65;
	} else if (t == 5) {
		c = mix(vec3(0.050, 0.042, 0.026), vec3(0.098, 0.084, 0.050), moyen) * mix(1.0, gt, 0.85);
		rug = mix(0.25, 0.8, moyen);
	} else if (t == 6) {
		float g = bruit(q * 11.0) * 0.6 + bruit(q * 23.0) * 0.4;
		c = vec3(0.30, 0.29, 0.27) * (0.45 + g) * mix(1.0, gt, 0.4);
	} else if (t == 7) {
		c = vec3(gr) * vec3(1.12, 1.06, 0.98) * 1.15;
		nt = texture(roche_n, q / 5.0).rg;
		bosse = 1.1;
	} else if (t == 10) {
		vec2 d = floor(q);
		vec3 a = mod(d.x + d.y, 2.0) < 0.5 ? vec3(0.66, 0.69, 0.68) : vec3(0.27, 0.36, 0.34);
		c = a * (0.94 + hasard(d) * 0.09) * (0.86 + large * 0.24);
		c = mix(c, vec3(0.10), joint(q, 1.0, 0.03, loin));
		rug = 0.28; bosse = 0.0;
	} else if (t == 11) {
		c = texture(carrelage_c, q / 2.0).rgb * (0.88 + large * 0.2);
		rug = 0.3; bosse = 0.0;
	} else if (t == 12) {
		c = texture(parquet_c, q / 2.0).rgb * (0.85 + large * 0.25);
		rug = 0.55; bosse = 0.0;
	} else if (t == 13) {
		c = vec3(0.17 + gris(texture(beton_sol_c, q / 4.0).rgb) * 0.9) * vec3(1.0, 1.0, 0.97) * (0.85 + large * 0.25);
		c = mix(c, c * 0.45, joint(q, 4.0, 0.04, loin));
		rug = 0.8; bosse = 0.0;
	} else if (t == 14) {
		vec2 f = fract(q * 5.0) - 0.5;
		float strie = mod(floor(q.x * 5.0) + floor(q.y * 5.0), 2.0) < 0.5 ? f.x + f.y : f.x - f.y;
		c = vec3(0.24, 0.255, 0.27) * (0.8 + large * 0.35) * (1.0 + smoothstep(0.16, 0.08, abs(strie)) * 0.35 * (1.0 - smoothstep(12.0, 35.0, loin)));
		c = mix(c, vec3(0.05), joint(q, 2.0, 0.04, loin));
		rug = 0.38; bosse = 0.0;
	} else {
		c = mix(vec3(0.050, 0.050, 0.052), vec3(0.095, 0.092, 0.088), moyen) * (0.72 + bruit(q * 9.0) * 0.4) * mix(1.0, gt, 0.3);
		rug = 0.85; bosse = 0.3;
	}
	vec2 d = (nt - 0.5) * 2.0 * bosse;
	s.couleur = mix(s.couleur, c, k);
	s.normale = normalize(mix(s.normale, n + vec3(d.x, 0.0, d.y), k));
	s.rugosite = mix(s.rugosite, rug, k);
}
