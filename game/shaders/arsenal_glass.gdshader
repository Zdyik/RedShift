// The plasma flask on the Tempest: thin glass with charge crawling over it.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(.7, .4, 1.);
uniform float surge = 0.;
varying vec3 pos;
void vertex() { pos = VERTEX; }
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.2);
	float a = atan(pos.z, pos.y - .209) * 2.;
	float n = abs(vnoise2(vec2(a + TIME * 2.1, pos.x * 58. - TIME * 5.)) - .5) + abs(vnoise2(vec2(a * 2.3 - TIME * 3.4, pos.x * 130.)) - .5) * .5;
	float vein = smoothstep(.10 + .10 * surge, .0, n);
	ALBEDO = tint * .05;
	ROUGHNESS = .04;
	SPECULAR = .8;
	EMISSION = tint * (rim * .8 + vein * (1.4 + surge * 6.)) + vec3(1.) * vein * vein * surge * 2.;
	ALPHA = clamp(.10 + rim * .55 + vein * .5, 0., .9);
}
