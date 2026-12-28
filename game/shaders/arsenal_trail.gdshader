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
	float age = COLOR.r, power = COLOR.g * gain, along = UV.x, r = UV.y;
	float live = clamp(1. - age, 0., 1.);
	// Strands peel away from the inside as the arc gets older.
	float n = vnoise2(vec2(along * 1.6, r * 9. * grain + 3.)) * .55 + vnoise2(vec2(along * 5.2, r * 26. * grain)) * .45;
	float body = smoothstep(-.13, .20, r * .67 + n * .55 - age) * smoothstep(.03, .36, r);
	// Keep the edge legible even across the narrow dagger trail or a grazing view.
	float aa = clamp(fwidth(r), .002, .12);
	float edge = 1. - smoothstep(max(.0, .030 - aa), .030 + aa, abs(r - .965));
	float strand = 1. - smoothstep(.012, .028 + aa, abs(r - (.65 + .09 * n + .12 * age)));
	float rim = smoothstep(.75, .98, r);
	float a = body * live * (.22 + .78 * r);
	vec3 c = mix(deep, energy, smoothstep(.14, .86, r * live + n * .18)) * a * (.52 + .64 * n);
	c += energy * live * (.56 * rim + .76 * strand * body * smoothstep(.22, .72, n));
	c += mix(energy, core, .78) * edge * pow(live, 1.35) * 2.2;
	c *= power;
	// Roll off only the hottest highlights, preserving the weapon's hue.
	float peak = max(c.r, max(c.g, c.b));
	ALBEDO = c / (1. + .45 * max(peak - 1., 0.));
	ALPHA = clamp((a * .36 + edge * live * .19) * power, 0., 1.);
}
