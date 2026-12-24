// Emissive display: procedural UI graphics (graphs, bars, rings, text rows, schematic grid),
// scanlines and flicker. Used on cockpit consoles, terminals, kiosks, holo signs.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.35, 0.8, 1.0);
uniform vec3 tint2 : source_color = vec3(1.0, 0.55, 0.2);
uniform int mode = 0;           // 0 data rows, 1 radar/ring, 2 graph, 3 schematic grid, 4 holo flat
uniform float bright = 2.0;
uniform float seed = 0.0;
uniform float alpha = 1.0;
uniform bool additive = false;

float rect(vec2 p, vec2 a, vec2 b) { return step(a.x, p.x) * step(p.x, b.x) * step(a.y, p.y) * step(p.y, b.y); }

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 c = vec3(0.0);
	float bg = 0.06;
	if (mode == 0) {
		float row = floor(uv.y * 14.0);
		float rf = fract(uv.y * 14.0);
		float len = 0.2 + 0.7 * hash11(row + seed + floor(t * 0.3 + hash11(row) * 5.0) * 0.1);
		float txt = step(uv.x, len) * step(0.25, rf) * step(rf, 0.65) * step(0.08, uv.x);
		float chars = step(0.35, hash12(vec2(floor(uv.x * 60.0), row + seed)));
		c += tint * txt * chars * (row < 2.0 ? 1.4 : 0.8);
		c += tint2 * rect(uv, vec2(0.75, 0.05), vec2(0.95, 0.05 + 0.3 * (0.5 + 0.5 * sin(t + seed)))) * 0.8;
	} else if (mode == 1) {
		vec2 q = uv - 0.5; float r = length(q); float a = atan(q.y, q.x);
		float rings = smoothstep(0.006, 0.0, abs(fract(r * 6.0) - 0.5) / 6.0 - 0.0) * step(r, 0.48);
		float sweep = smoothstep(0.0, 1.2, mod(a - t * 1.5, 6.2831)) ; sweep = pow(1.0 - sweep, 6.0) * step(r, 0.48);
		float cross = (step(abs(q.x), 0.002) + step(abs(q.y), 0.002)) * step(r, 0.48);
		float blip = 0.0;
		for (int i = 0; i < 5; i++) { vec2 bp = (hash22(vec2(float(i), seed)) - 0.5) * 0.7; blip += smoothstep(0.02, 0.008, length(q - bp)); }
		c += tint * (rings * 0.5 + sweep * 0.5 + cross * 0.3) + tint2 * blip * 1.5;
	} else if (mode == 2) {
		float g = 0.5 + 0.3 * sin(uv.x * 18.0 + t * 2.0 + seed) * fbm2(vec2(uv.x * 6.0 + t * 0.5, seed), 3);
		float line = smoothstep(0.012, 0.0, abs(uv.y - g));
		float fill = step(uv.y, g) * 0.15;
		float grid = (step(fract(uv.x * 10.0), 0.02) + step(fract(uv.y * 6.0), 0.03)) * 0.15;
		c += tint * (line + fill + grid);
		float bars = 0.0;
		for (int i = 0; i < 6; i++) { float x0 = 0.05 + float(i) * 0.07; bars += rect(uv, vec2(x0, 0.82), vec2(x0 + 0.05, 0.82 + 0.12 * hash11(float(i) + floor(t * 2.0)))); }
		c += tint2 * bars;
	} else if (mode == 3) {
		vec2 q = uv * vec2(12.0, 8.0);
		float grid = smoothstep(0.04, 0.0, min(fract(q.x), fract(q.y))) * 0.25;
		float shape = smoothstep(0.01, 0.0, abs(length((uv - vec2(0.5, 0.5)) * vec2(2.0, 3.5)) - 0.6)) +
			smoothstep(0.01, 0.0, abs(uv.y - 0.5) - 0.0) * step(abs(uv.x - 0.5), 0.35);
		float pulse = smoothstep(0.03, 0.0, abs(uv.x - fract(t * 0.3)));
		c += tint * (grid + shape) + tint2 * pulse * 0.4 * step(abs(uv.y - 0.5), 0.2);
	} else {
		c += tint * (0.6 + 0.4 * fbm2(uv * 4.0 + t * 0.2, 3));
	}
	float scan = 0.85 + 0.15 * sin(uv.y * 500.0);
	float flick = 0.95 + 0.05 * sin(t * 37.0 + seed);
	vec3 outc = (c + tint * bg) * scan * flick * bright;
	float edge = smoothstep(0.0, 0.02, uv.x) * smoothstep(1.0, 0.98, uv.x) * smoothstep(0.0, 0.02, uv.y) * smoothstep(1.0, 0.98, uv.y);
	ALBEDO = outc * edge;
	if (additive) { ALPHA = clamp(length(c) * 0.8 + 0.08, 0.0, 1.0) * alpha * edge; }
}
