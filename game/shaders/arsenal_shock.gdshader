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
	float rim = flat_ > .5 ? smoothstep(.62, .92, length(pos.xz)) * smoothstep(1., .94, length(pos.xz)) : pow(1. - f, 2.6);
	float n = vnoise3(pos * 5. + t * 3.);
	float band = smoothstep(.15, .85, rim + (n - .5) * .5);
	float life = (1. - t) * (1. - t);
	vec2 push = (flat_ > .5 ? normalize(pos.xz + .0001) : NORMAL.xy) * rim * life * .055;
	vec3 seen = texture(behind, SCREEN_UV - push * vec2(1., -1.)).rgb;
	ALBEDO = seen + tint * band * life * 1.7;
	ALPHA = clamp(rim * 1.6, 0., 1.) * smoothstep(1., .85, t);
}
