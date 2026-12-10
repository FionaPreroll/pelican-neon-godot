shader_type canvas_item;

// Sample the native-resolution frame. Highlight extraction keeps dark surfaces sharp.
uniform float reveal = 1.0;
uniform vec2 scanner_uv = vec2(0.0);
uniform float scanner_strength = 0.0;
uniform vec2 beacon_uv = vec2(0.0);
uniform float beacon_strength = 0.0;

vec3 highlight(vec3 color) {
	float peak = max(color.r, max(color.g, color.b));
	return color * smoothstep(0.64, 1.0, peak);
}

vec3 flare(vec2 uv, vec2 source, float aspect, vec3 tint) {
	vec2 p = (uv - source) * vec2(aspect, 1.0);
	float streak = exp(-abs(p.y) * 370.0 - abs(p.x) * 5.5);
	float core = exp(-length(p) * 28.0);
	vec2 ghost_at = mix(source, vec2(0.5), 1.65);
	float ghost_dist = length((uv - ghost_at) * vec2(aspect, 1.0));
	float ghost = exp(-abs(ghost_dist - 0.037) * 120.0) * 0.12;
	return tint * (streak * 0.39 + core * 0.36 + ghost);
}

void fragment() {
	vec3 base = texture(TEXTURE, UV).rgb;
	vec3 bloom = vec3(0.0);
	vec2 unit = vec2(TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y, 1.0);
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.785398;
		vec2 ray = vec2(cos(angle), sin(angle)) * unit;
		bloom += highlight(texture(TEXTURE, UV + ray * 0.0048).rgb) * 0.075;
		bloom += highlight(texture(TEXTURE, UV + ray * 0.0135).rgb) * 0.037;
	}
	float aspect = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	vec3 light = flare(UV, scanner_uv, aspect, vec3(1.0, 0.055, 0.15)) * scanner_strength;
	light += flare(UV, beacon_uv, aspect, vec3(0.28, 0.53, 1.0)) * beacon_strength;
	float vignette = 1.0 - 0.18 * smoothstep(0.27, 0.72, length(UV - 0.5));
	COLOR = vec4((base + bloom * 0.48 + light) * vignette * reveal, 1.0);
}
