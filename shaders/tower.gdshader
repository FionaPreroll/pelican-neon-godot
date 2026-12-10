shader_type spatial;
render_mode unshaded;

varying vec3 local_position;
varying vec3 local_normal;
varying vec3 dimensions;
varying float building;

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 251.0), vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
	dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 origin = MODEL_MATRIX[3].xyz;
	building = floor(origin.x + origin.z * 3.13);
}

void fragment() {
	vec3 at = (local_position + 0.5) * dimensions;
	vec2 facade = vec2(abs(local_normal.x) > 0.5 ? at.z : at.x, at.y);
	vec2 grid = facade * vec2(1.63, 1.33);
	vec2 rectangle = abs(fract(grid) - 0.5);
	float on = step(0.54, hash(floor(grid) + vec2(building)));
	float glass = (1.0 - smoothstep(0.29, 0.34, rectangle.x)) * (1.0 - smoothstep(0.15, 0.19, rectangle.y));
	glass *= on * (1.0 - abs(local_normal.y));
	float type = hash(vec2(building * 2.0, floor(grid.y)));
	vec3 hue = mix(vec3(0.17, 0.83, 1.0), vec3(1.0, 0.19, 0.62), step(0.59, type));
	vec3 dark = vec3(0.098, 0.087, 0.20) + vec3(0.01, 0.016, 0.03) * step(0.43, fract(grid.x));
	float rail = step(0.965, fract(grid.y / 5.0)) * (1.0 - abs(local_normal.y));
	float fog = smoothstep(24.0, 105.0, length(VERTEX));
	ALBEDO = mix(dark + hue * (glass * 0.79 + rail * 0.26), vec3(0.28, 0.128, 0.35), fog * 0.55);
}
