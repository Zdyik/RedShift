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
	// A thin expanding pulse keeps the hit readable without flattening the suit.
	float wave = 1. - smoothstep(.018, .118, abs(d - (1. - flash) * 1.35));
	float local = exp(-d * 3.2);
	vec3 c = tint * flash * (.025 + rim * (.24 + .52 * local) + wave * .61);
	c += mix(tint, vec3(1.), .68) * local * local * flash * flash * .84;
	if (shield > 0.) {
		// Nearest of two staggered lattices gives a hexagonal energy cell.
		vec2 p = (mat3(VIEW_MATRIX) * (world - point)).xy * 8.;
		vec2 pitch = vec2(1., 1.73205);
		vec2 a = mod(p + .5 * pitch, pitch) - .5 * pitch;
		vec2 b = mod(p, pitch) - .5 * pitch;
		vec2 q = abs(dot(a,a) < dot(b,b) ? a : b);
		float edge = max(q.x, dot(q, vec2(.5, .866025)));
		float aa = max(fwidth(edge), .012);
		float hex = smoothstep(.45 - aa, .45 + aa, edge);
		float front = 1. - smoothstep(.03, .23, abs(d - (1. - shield) * 1.15));
		c += vec3(.16, .72, 1.) * shield * (rim * .36 + hex * (exp(-d * 2.5) + front * 1.55));
	}
	if (fall > 0.) {
		float n = vnoise3((world - point) * 9. - vec3(0., TIME * 2.4, 0.));
		c += tint * fall * (rim * .32 + smoothstep(.62, .78, n) * .42);
	}
	ALBEDO = c;
}
