shader_type spatial;
render_mode cull_disabled;
// Corps réalistes : la peau d'un côté, tout le reste (habits, cheveux, yeux, plaies faites main) dans un atlas, à droite (UV.x > 1).
uniform sampler2D peau : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D habits : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D peau_n : hint_normal, filter_linear_mipmap;
uniform sampler2D habits_n : hint_normal, filter_linear_mipmap;
uniform float yeux = 0.0;                                   // lueur des yeux dans le noir
uniform vec3 iris : source_color = vec3(1.0);
instance uniform vec3 ton_peau : source_color = vec3(1.0);
instance uniform vec3 ton_habit : source_color = vec3(1.0);

void fragment() {
	vec2 h = UV - vec2(1.0, 0.0);
	bool habit = UV.x > 1.0;
	vec4 p = textureGrad(peau, UV, dFdx(UV), dFdy(UV));
	vec4 t = textureGrad(habits, h, dFdx(UV), dFdy(UV));
	vec4 c = habit ? t : p;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	bool tissu = habit && h.y < 0.664 && (h.x < 0.664 || h.y < 0.336);
	ALBEDO = c.rgb * (habit ? (tissu ? ton_habit * 1.7 : vec3(1.3)) : ton_peau * 1.3);
	NORMAL_MAP = habit ? texture(habits_n, h).rgb : texture(peau_n, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	float rouge = clamp((c.r - max(c.g, c.b) * 2.2) * 9.0, 0.0, 1.0);      // le sang et la chair luisent
	ROUGHNESS = mix(habit ? 0.92 : 0.62, 0.30, rouge);
	SPECULAR = mix(0.35, 0.6, rouge);
	bool oeil = habit && h.x > 0.503 && h.x < 0.661 && h.y > 0.663 && h.y < 0.822;
	if (oeil) {
		ROUGHNESS = 0.12;
		ALBEDO *= iris;
		EMISSION = c.rgb * iris * yeux;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.55;
	}
}
