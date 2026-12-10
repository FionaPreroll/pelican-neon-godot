shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float road_offset = 0.0;
uniform float travel = 0.0;
varying vec3 position_world;

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 241.0), vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = position_world.x + travel;
	float z = position_world.z - (1.5 * sin(x * 0.05) + 0.75 * sin(x * 0.13 + 1.0) - road_offset);
	vec2 p = vec2(x, z);
	float shimmer = hash(floor(p * vec2(24.0, 175.0)));
	float water = smoothstep(-0.68, 0.36, sin(x * 2.4 + z * 1.7) * cos(z * 3.0 - x * 0.7));
	float grazing = pow(1.0 - abs(normalize(VERTEX).y), 2.7);
	float edges = exp(-abs(abs(z) - 2.53) * 2.2);
	float window_streaks = pow(max(0.0, cos(x * 0.42) * sin(x * 1.7 + z)), 4.0);
	vec3 neon = mix(vec3(0.56, 0.035, 0.43), vec3(0.018, 0.38, 0.53), smoothstep(-0.16, 0.25, z));
	vec3 color = vec3(0.055, 0.075, 0.13) + shimmer * 0.041;
	color += neon * (edges * 0.55 + window_streaks * 0.47) * (0.23 + water * 0.77) * grazing;
	float tail = exp(-abs(position_world.z) * 4.4 - abs(position_world.x + 1.9) * 0.53);
	float head = exp(-abs(position_world.z) * 2.2 - abs(position_world.x - 3.5) * 0.35);
	color += (vec3(0.65, 0.016, 0.07) * tail + vec3(0.02, 0.46, 0.58) * head) * grazing * (0.25 + 0.48 * shimmer);
	ALBEDO = mix(color, vec3(0.145, 0.082, 0.225), smoothstep(15.0, 76.0, length(VERTEX)));
}
