shader_type spatial;
render_mode cull_disabled;
// Cinematic ocean. height() must stay identical to sea_h() in cinematic.gd.
uniform float t;
uniform float storm;
uniform float vortex;
uniform float wave_x;
uniform float wave_h;
uniform float glow;
uniform vec2 glow_at;
uniform vec2 ship_at;
varying vec3 pos;

float height(vec2 p) {
	float a = 0.35 + storm * 2.0;
	float s = sin(p.x * 0.09 + t * 1.1) * 0.5 + 0.5;
	float y = a * ((s * s * 2.0 - 0.75) + sin(p.y * 0.13 - t * 1.5 + p.x * 0.04) * 0.7 + sin((p.x + p.y) * 0.21 + t * 2.2) * 0.35);
	y -= vortex * 14.0 * exp(-dot(p, p) / 484.0);
	float d = p.x - wave_x;
	y += wave_h * exp(-d * d / (d < 0.0 ? 30.0 : 220.0));
	return y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec2 p = VERTEX.xz;
	float y = height(p);
	NORMAL = normalize(vec3(y - height(p + vec2(1.0, 0.0)), 1.0, y - height(p + vec2(0.0, 1.0))));
	VERTEX.y = y;
	pos = VERTEX;
}

void fragment() {
	vec2 p = pos.xz;
	float n = noise(p * 0.7 + vec2(t * 0.9, -t * 0.6));
	float n2 = noise(p * 2.1 - vec2(t * 1.4, t));
	vec3 ripple = vec3(n - 0.5, 0.0, n2 - 0.5) * (0.35 + storm * 0.4);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(ripple, 0.0)).xyz);
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	vec3 deep = mix(vec3(0.008, 0.09, 0.13), vec3(0.004, 0.022, 0.035), storm);
	vec3 horizon = mix(vec3(0.33, 0.45, 0.55), vec3(0.07, 0.09, 0.12), storm);
	float r = length(p);
	float spiral = sin(atan(p.y, p.x) * 3.0 + r * 0.45 - t * 6.0);
	float foam = smoothstep(1.3, 2.6, pos.y / (0.35 + storm * 2.0)) * storm;
	foam += vortex * smoothstep(0.55, 1.0, spiral) * exp(-r * r / 900.0);
	foam += smoothstep(5.0, 13.0, pos.y) * step(0.5, wave_h);
	foam += exp(-pow(length((p - ship_at) * vec2(1.0, 0.55)) - 7.5, 2.0) / 3.0) * 0.7;
	foam = clamp(foam * smoothstep(0.25, 0.75, n2 + n * 0.5), 0.0, 1.0);
	ALBEDO = mix(mix(deep, horizon, fres), vec3(0.8, 0.86, 0.9), foam);
	ROUGHNESS = mix(0.08, 0.85, foam);
	METALLIC = 0.15;
	float g = glow * exp(-dot(p - glow_at, p - glow_at) / 260.0);
	EMISSION = horizon * fres * 0.25 + vec3(0.45, 0.85, 1.0) * g * (1.5 + n);
}
