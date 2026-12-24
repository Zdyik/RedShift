// Hanging station flag: cloth sway, fabric weave, printed council insignia.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
void vertex() {
	float k = 1.0 - UV.x;
	VERTEX.z += sin(TIME * 0.8 + UV.x * 4.0) * 0.12 * k + sin(TIME * 1.7 + UV.y * 6.0) * 0.04 * k;
	VERTEX.y -= k * k * 0.25;
}
void fragment() {
	vec2 q = UV - vec2(0.4, 0.5);
	float tri = step(abs(q.x) * 1.4 - q.y * 0.9, 0.18) * step(-0.25, q.y) * step(q.y, 0.3);
	float notch = step(abs(q.x) * 1.4 - q.y * 0.9 + 0.14, 0.12) * step(-0.12, q.y);
	float mark = clamp(tri - notch, 0.0, 1.0);
	float weave = 0.92 + 0.08 * sin(UV.x * 600.0) * sin(UV.y * 400.0);
	vec3 c = mix(vec3(0.82, 0.82, 0.8), vec3(0.12, 0.13, 0.15), mark) * weave * (0.85 + 0.15 * fbm2(UV * 6.0, 3));
	ALBEDO = c; ROUGHNESS = 0.85; BACKLIGHT = vec3(0.25);
}
