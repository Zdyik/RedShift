// Pressure front: a thin lit shell that bends what is behind it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, filter_linear;
uniform vec3 tint : source_color = vec3(1., .7, .3);
uniform float t = 1.;
uniform float flat_ = 0.;
varying vec3 pos;
void vertex() { pos = VERTEX; }
void fragment() {
	float f = clamp(abs(dot(NORMAL, VIEW)), 0., 1.);
	float n = vnoise3(pos * 5. + t * 3.);
	float front = abs(length(pos.xz) - .922 + .052 * (n - .5));
	float rim = flat_ > .5 ? 1. - smoothstep(.008, .064, front) : pow(1. - f, 2.6);
	float band = smoothstep(.15, .85, rim + (n - .5) * .5);
	float life = (1. - t) * (1. - t);
	vec2 push = NORMAL.xy * rim * life * (flat_ > .5 ? .026 : .055);
	vec3 seen = texture(behind, SCREEN_UV - push * vec2(1., -1.)).rgb;
	ALBEDO = seen + tint * band * life * (flat_ > .5 ? .84 : 1.7);
	ALPHA = clamp(rim * (flat_ > .5 ? .62 : 1.6), 0., 1.) * (1. - smoothstep(.75, 1., t));
}
