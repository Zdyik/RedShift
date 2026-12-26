// The light left hanging behind a blade: a white cutting edge, a coloured body torn into strands, a dark root.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 energy : source_color = vec3(1., .24, .30);
uniform vec3 core : source_color = vec3(1., .94, .92);
uniform vec3 deep : source_color = vec3(.55, .03, .09);
uniform float grain = 1.;
uniform float gain = 1.;
void fragment() {
	float age = COLOR.r, power = COLOR.g, along = UV.x, r = UV.y;
	float live = clamp(1. - age, 0., 1.);
	// Strands peel away from the inside as the arc gets older.
	float n = vnoise2(vec2(along * 1.6, r * 9. * grain + 3.)) * .55 + vnoise2(vec2(along * 5.2, r * 26. * grain)) * .45;
	float body = smoothstep(age * 1.05 - .12, age * 1.05 + .22, r * .62 + n * .62) * smoothstep(0., .22, r);
	float edge = smoothstep(.80 + .10 * age, .985, r) * (1. - smoothstep(.985, 1., r) * .4);
	float line = smoothstep(.55, .95, n) * smoothstep(.15, .7, r);
	float a = body * live * (.30 + .70 * r);
	vec3 c = mix(deep * .9, energy, smoothstep(.10, .75, r * live + line * .25)) * a * 1.5;
	c += energy * line * live * live * .9 * body;
	c += mix(energy, core, .75) * edge * pow(live, 1.4) * 2.6;
	ALBEDO = c * power * gain;
	ALPHA = clamp(a * .42 * power, 0., 1.);
}
