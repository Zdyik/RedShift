// Laid over a body that has just been hit: a flash, then the weapon's own light running off the edges.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1., .3, .2);
uniform float flash = 0.;
uniform float shield = 0.;
uniform float fall = 0.;       // 1 when it goes down, falling to 0
uniform vec3 point = vec3(0.);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; VERTEX += NORMAL * .003; }
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.);
	float d = distance(world, point);
	// A thin front sweeps out from the actual wound. Keep the silhouette legible in bursts.
	float front = (d - (1. - flash) * 1.55) * 11.;
	float wave = exp(-front * front);
	float contact = exp(-d * 4.) * flash;
	vec3 c = tint * (flash * (.047 + rim * .54) + wave * flash * .81 + contact * 1.18);
	vec2 h = world.xy * 13. + world.z * 13. * vec2(.7, .4);
	vec2 q = vec2(h.x + h.y * .5774, h.y * 1.1547);
	vec2 cell = fract(q) - .5;
	float hex = smoothstep(.36, .46, max(abs(cell.x), abs(cell.y)));
	c += vec3(.35, .85, 1.) * shield * (hex * exp(-d * 2.4) * 2.4 + rim * .8);
	float n = vnoise3(world * 9. - vec3(0., TIME * 2.4, 0.));
	c += tint * fall * (rim * 1.2 + smoothstep(.62, .78, n) * 1.6);
	ALBEDO = c;
}
