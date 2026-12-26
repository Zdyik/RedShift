shader_type spatial;
render_mode cull_disabled, depth_draw_never;
void fragment(){
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),2.2);
	float ribs = .5+.5*cos(UV.x*87.);
	float w = smoothstep(.72,1.,sin(UV.y*31.+TIME*.72));
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	ALBEDO = tint;
	ROUGHNESS = .18;
	METALLIC = .28;
	EMISSION = tint*(.21+.43*rim+.11*w+.11*ribs);
	ALPHA = clamp(.17+.4*rim+.13*ribs+.15*w,.14,.87)*smoothstep(.0,.28,UV.y);
}
