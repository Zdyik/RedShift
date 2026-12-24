// Canopy glass: nearly invisible; faint fresnel sheen, fine dust specks and wiper-arc smears.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
void fragment() {
	vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
	float f = pow(1.0 - abs(dot(n, v)), 4.0);
	vec2 q = UV * 900.0;
	float speck = step(0.997, hash12(floor(q))) * 0.6;
	float smear = smoothstep(0.5, 0.9, fbm2(UV * vec2(3.0, 18.0), 4)) * 0.05;
	ALBEDO = vec3(0.6, 0.7, 0.8) * (f * 0.25 + speck * 0.08 + smear * 0.3);
}
