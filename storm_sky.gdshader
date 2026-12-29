shader_type sky;
uniform float storm;
uniform float flash;
uniform float t;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec2 uv = EYEDIR.xz / (y + 0.18) + vec2(t * (0.02 + storm * 0.12), 0.0);
	float c = noise(uv * 1.3) * 0.55 + noise(uv * 3.1) * 0.3 + noise(uv * 7.0) * 0.15;
	vec3 calm = mix(vec3(0.75, 0.45, 0.3), vec3(0.05, 0.1, 0.22), smoothstep(0.0, 0.45, y));
	calm += vec3(step(0.996, hash(floor(uv * 90.0)))) * y * (1.0 - smoothstep(0.0, 0.4, storm));
	vec3 dark = mix(vec3(0.09, 0.11, 0.14), vec3(0.008, 0.01, 0.018), c);
	vec3 col = mix(mix(calm, vec3(0.25, 0.24, 0.28), smoothstep(0.55, 0.8, c) * 0.6), dark, storm);
	COLOR = col + vec3(0.55, 0.65, 0.85) * flash * c;
}
