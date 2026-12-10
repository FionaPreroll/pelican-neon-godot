shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

void sky() {
	vec3 dir = EYEDIR;
	vec2 uv = vec2(atan(dir.x, -dir.z), dir.y);
	vec3 color = mix(vec3(0.27, 0.10, 0.28), vec3(0.018, 0.026, 0.105), smoothstep(-0.035, 0.46, dir.y));
	vec3 moon_dir = normalize(vec3(-0.68, 0.17, -1.0));
	float moon = distance(dir, moon_dir);
	color += vec3(0.16, 0.26, 0.58) * exp(-moon * 8.0);
	float clouds = noise(uv * vec2(11.0, 49.0)) * 0.72 + noise(uv * vec2(29.0, 127.0)) * 0.28;
	color += vec3(0.16, 0.047, 0.22) * smoothstep(0.53, 0.83, clouds) * (1.0 - smoothstep(0.29, 0.63, dir.y));
	float disk = 1.0 - smoothstep(0.043, 0.044, moon);
	float surface = noise(uv * 113.0) * 0.12 + noise(uv * 268.0) * 0.08;
	color = mix(color, vec3(0.62, 0.79, 1.0) - surface, disk);
	vec2 stars_uv = uv * vec2(221.0, 179.0);
	float stars = step(0.992, hash(floor(stars_uv))) * (1.0 - smoothstep(0.05, 0.17, length(fract(stars_uv) - 0.5)));
	COLOR = color + stars * smoothstep(0.014, 0.30, dir.y) * vec3(0.47, 0.56, 0.80);
}
