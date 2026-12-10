// Analytic three-point lighting keeps the same material response on desktop and WebGL.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 pigment : source_color = vec4(1.0);
uniform float grain = 0.0;
uniform float glow = 0.0;
uniform float polish = 0.25;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view = normalize(-VERTEX);
	vec3 normal = normalize(NORMAL);
	if (!FRONT_FACING) {
		normal = -normal;
	}
	vec3 key = normalize((VIEW_MATRIX * vec4(0.38, 0.70, 0.53, 0.0)).xyz);
	vec3 pink = normalize((VIEW_MATRIX * vec4(-0.63, 0.22, -0.62, 0.0)).xyz);
	vec3 blue = normalize((VIEW_MATRIX * vec4(0.72, 0.36, -0.40, 0.0)).xyz);
	float fresnel = pow(1.0 - max(dot(normal, view), 0.0), 3.5);
	float diffuse = max(dot(normal, key), 0.0);
	float rim = max(dot(normal, pink), 0.0);
	float fill = max(dot(normal, blue), 0.0);
	float spec = pow(max(dot(normal, normalize(key + view)), 0.0), mix(21.0, 100.0, polish));
	vec3 light = vec3(0.28, 0.32, 0.51) + diffuse * vec3(0.65, 0.74, 0.97);
	light += rim * vec3(0.75, 0.07, 0.40) + fill * vec3(0.04, 0.43, 0.65);
	vec3 shaded = pigment.rgb * light + spec * polish * vec3(0.45, 0.76, 1.0);
	shaded += fresnel * (rim * vec3(0.25, 0.015, 0.12) + fill * vec3(0.02, 0.10, 0.23));
	vec2 texel = floor(world_pos.xz * 115.0);
	float speck = fract(sin(dot(mod(texel, 256.0), vec2(12.9898, 78.233))) * 43758.5453);
	shaded *= 1.0 + (speck - 0.5) * grain;
	vec3 emissive = pigment.rgb * (0.28 + glow * 0.9);
	vec3 ink = mix(shaded, emissive, clamp(glow, 0.0, 1.0));
	float fog = smoothstep(10.0, 96.0, length(VERTEX));
	ALBEDO = mix(ink, vec3(0.12, 0.09, 0.24), fog * 0.73);
}
