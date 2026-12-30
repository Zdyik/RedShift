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
	float n = vnoise3(pos * 8. + t * 3.);
	float r = length(pos.xz) + (n - .5) * .095;
	float rim = flat_ > .5 ? smoothstep(.73, .95, r) * (1. - smoothstep(.95, 1.03, r)) : pow(1. - f, 2.6);
	float band = smoothstep(.32, .96, rim + (n - .5) * .64);
	float life = (1. - t) * (1. - t);
	vec2 push = (flat_ > .5 ? normalize(NORMAL.xy + vec2(.0001)) : NORMAL.xy) * rim * life * .023;
	vec3 seen = texture(behind, SCREEN_UV - push * vec2(1., -1.)).rgb;
	ALBEDO = seen + tint * band * life * (flat_ > .5 ? .40 : .86);
	ALPHA = rim * .78 * (1. - smoothstep(.58, 1., t));
}
