shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
void fragment(){
	float d = length((UV-.5)*vec2(1.8,2.2));
	ALBEDO = vec3(.003,.002,.009);
	ALPHA = .87*(1.-smoothstep(.03,.85,d));
}
