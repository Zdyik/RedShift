shader_type spatial;
// Containment field across the dock portal: a faint shimmering blue membrane with drifting noise, a slow
// scan band and a bright rim. When a ship passes (hit_age reset to 0 at hit_pos) a flash and an expanding
// ripple ring run out from the crossing point.
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 col : source_color = vec3(0.32, 0.66, 1.0);
uniform float strength = 0.22;
uniform vec2 half_size = vec2(62.0, 30.0);
uniform vec2 hit_pos = vec2(0.0);
uniform float hit_age = 10.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX.xy;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = lp;
	float n = noise(p * 0.045 + vec2(TIME * 0.12, TIME * 0.05)) * 0.6 + noise(p * 0.16 - vec2(TIME * 0.25, -TIME * 0.1)) * 0.4;
	// fine hex-ish cells
	vec2 q = p * 0.35;
	float cell = abs(fract(q.x + 0.5 * floor(q.y)) - 0.5) + abs(fract(q.y) - 0.5);
	float grid = smoothstep(0.46, 0.5, cell) * 0.35;
	float scan = smoothstep(0.92, 1.0, sin(p.y * 0.12 - TIME * 1.6) * 0.5 + 0.5);
	vec2 e = abs(p) / half_size;
	float rim = smoothstep(0.86, 1.0, max(e.x, e.y));
	float d = length(p - hit_pos);
	float rd = (d - hit_age * 55.0) / 5.0;
	float ring = exp(-rd * rd) * exp(-min(hit_age, 20.0) * 1.2);
	float flash = exp(-min(hit_age, 20.0) * 3.5) * exp(-d * 0.015);
	float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float a = strength * (0.35 + 0.65 * n) * (1.0 + grid + scan * 0.8) + rim * 0.45 + fr * 0.25 + ring * 1.6 + flash * 1.4;
	ALBEDO = col * a + vec3(0.6, 0.8, 1.0) * (ring * 0.5 + flash * 0.6);
}
