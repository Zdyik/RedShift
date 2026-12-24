// Triplanar rock / alien stone: layered strata, cracks, moss or dust on top faces, optional glowing
// glyph veins (alien ruins). Object-space so instanced rocks each look different.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"

uniform vec3 col_a : source_color = vec3(0.36, 0.24, 0.17);
uniform vec3 col_b : source_color = vec3(0.22, 0.15, 0.11);
uniform vec3 top_col : source_color = vec3(0.6, 0.4, 0.25);
uniform float top_amt = 0.4;
uniform float strata = 1.0;
uniform float scale = 1.0;
uniform float cracks = 0.6;
uniform vec3 glyph_col : source_color = vec3(0.3, 0.9, 1.0);
uniform float glyph = 0.0;
uniform float flute = 0.0;     // vertical fluting for carved columns
uniform bool world_space = true;

varying vec3 P;
varying vec3 WN;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	P = (world_space ? wp : VERTEX) * scale + (world_space ? vec3(0.0) : MODEL_MATRIX[3].xyz * 0.13);
	WN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n1 = fbm3(P * 0.5, 5);
	float n2 = fbm3(P * 3.0, 4);
	float s = sin(P.y * 4.0 + n1 * 6.0) * 0.5 + 0.5;
	vec3 col = mix(col_b, col_a, mix(n1, s, 0.5 * strata));
	col *= 0.8 + 0.4 * n2;
	vec3 an = abs(WN);
	vec2 uv = an.x > an.z ? P.zy : P.xy;
	if (an.y > 0.7) uv = P.xz;
	vec3 v = voronoi2(uv * 1.2);
	float crack = (1.0 - smoothstep(0.0, 0.05, v.y - v.x)) * cracks;
	float H = n2 * 0.6 + s * 0.4 * strata - crack;
	if (flute > 0.0) {
		float ang = atan(P.x - floor(P.x / 4.0) * 4.0 - 2.0, P.z);
		H += flute * abs(sin(uv.x * 9.0)) * 0.6;
	}
	col *= 1.0 - crack * 0.6;
	float top = smoothstep(0.55, 0.85, WN.y + (n2 - 0.5) * 0.4) * top_amt;
	col = mix(col, top_col * (0.8 + 0.4 * n2), top);
	vec3 em = vec3(0.0);
	if (glyph > 0.0) {
		vec2 g = uv * vec2(3.0, 1.5);
		vec2 gc = floor(g); vec2 gf = fract(g);
		float hh = hash12(gc);
		float line = 0.0;
		if (hh > 0.55) {
			line = max(step(abs(gf.x - 0.5), 0.04) * step(0.15, gf.y) * step(gf.y, 0.85),
			           step(abs(gf.y - 0.5 + (hh - 0.75)), 0.04) * step(0.2, gf.x) * step(gf.x, 0.8));
		}
		float vein = smoothstep(0.02, 0.0, abs(fbm3(P * 0.8, 4) - 0.5)) * 0.6;
		em = glyph_col * (line + vein) * glyph * (0.6 + 0.4 * sin(TIME * 1.3 + P.y));
		H -= line * 0.3;
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.9, 0.97, top);
	SPECULAR = 0.4;
	EMISSION = em;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.03, 1.0);
}
