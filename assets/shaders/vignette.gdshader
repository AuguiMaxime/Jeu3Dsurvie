shader_type canvas_item;
uniform float force = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5)) * 1.45;
	COLOR = vec4(0.45, 0.02, 0.01, smoothstep(0.45, 1.05, d) * force);
}
