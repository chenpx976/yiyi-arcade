shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float strength = 0.4;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float radius = length(p);
	float core = 1.0 - smoothstep(0.25, 0.9, radius);
	float halo = (1.0 - smoothstep(0.65, 1.0, radius));
	ALBEDO = mix(vec3(0.28, 0.008, 0.015), vec3(0.015, 0.008, 0.01), core);
	ALPHA = halo * strength;
}
