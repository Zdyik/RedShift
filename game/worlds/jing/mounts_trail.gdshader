shader_type spatial;
render_mode cull_disabled, blend_add, unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	float d = abs(UV.y*2.0-1.0);
	float line = 0.37*pow(1.0-d,2.)+0.91*exp(-74.*d*d);
	ALBEDO = COLOR.rgb;
	ALPHA = line*COLOR.a;
}
