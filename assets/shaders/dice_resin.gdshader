shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
varying vec3 local_position;
varying vec3 local_normal;
varying vec3 local_eye;
varying vec3 world_normal;
varying vec3 world_position;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
	local_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(local_normal);
	vec3 eye = normalize(local_eye - local_position);
	vec3 ray = refract(-eye, n, 1.0 / 1.49);
	// Trace only the thickness of this die; no per-frame ray marching.
	vec3 origin = local_position - n * 0.002;
	vec3 safe_ray = sign(ray + vec3(0.00001)) * max(abs(ray), vec3(0.0001));
	vec3 exit_distance = max((vec3(0.5) - origin) / safe_ray, (vec3(-0.5) - origin) / safe_ray);
	float thickness = clamp(min(exit_distance.x, min(exit_distance.y, exit_distance.z)), 0.02, 1.7);
	vec3 transmission = exp(-vec3(0.45, 3.6, 2.8) * thickness);
	vec2 offset = NORMAL.xy * 0.005 * thickness;
	vec3 behind = texture(scene_color, clamp(SCREEN_UV + offset, vec2(0.001), vec2(0.999))).rgb;
	vec3 transmitted = behind * transmission;
	// Small internal red scattering preserves ruby colour over dark felt.
	transmitted += vec3(0.34, 0.006, 0.012) * (1.0 - exp(-thickness * 1.5));
	vec3 wn = normalize(world_normal);
	vec3 wv = normalize(CAMERA_POSITION_WORLD - world_position);
	vec3 reflected = reflect(-wv, wn);
	float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(n, eye), 0.0), 5.0);
	// Two broad studio highlights, fixed in world space, sweep across rotating faces.
	float softbox = pow(max(dot(reflected, normalize(vec3(-0.45, 0.85, 0.30))), 0.0), 65.0);
	float strip = pow(max(dot(reflected, normalize(vec3(0.70, 0.45, -0.40))), 0.0), 110.0);
	vec3 reflection = vec3(0.22, 0.25, 0.30) + vec3(1.0, 0.94, 0.84) * softbox * 3.0 + vec3(0.8, 0.9, 1.0) * strip * 2.0;
	ALBEDO = transmitted * (1.0 - fresnel) + reflection * fresnel;
	ALPHA = 0.98;
}
