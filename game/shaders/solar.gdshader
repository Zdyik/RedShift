// Solar array: deep blue photovoltaic cells in a silver grid, glossy, with sun glints.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
varying vec3 P;
void vertex() { P = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); }
void fragment() {
	vec2 q = P.xz / vec2(4.0, 3.0);
	vec2 f = fract(q);
	float grid = max(step(f.x, 0.04), step(f.y, 0.05));
	vec2 c2 = fract(q * 6.0);
	float fine = max(step(c2.x, 0.06), step(c2.y, 0.06)) * 0.4;
	float h = hash12(floor(q));
	vec3 cell = mix(vec3(0.02, 0.04, 0.12), vec3(0.04, 0.07, 0.18), h);
	ALBEDO = mix(cell, vec3(0.55, 0.56, 0.58), clamp(grid + fine * 0.3, 0.0, 1.0));
	METALLIC = mix(0.3, 0.9, grid);
	ROUGHNESS = mix(0.12, 0.35, grid) + 0.05 * h;
	SPECULAR = 0.8;
}
