shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float phase = fract((UV.y + x * .088 - TIME * .66) / .65);
	float pulse = 1.0 - smoothstep(.03,.14,abs(phase - .5));
	float strip = exp(-x * 4.0) * .82 + pulse * (1. - smoothstep(.65,1.,x));
	ALBEDO = vec3(.065,1.,.73) * 3.;
	ALPHA = strip * smoothstep(.25,.85,UV.y) * (1. - smoothstep(8.,13.,UV.y));
}
