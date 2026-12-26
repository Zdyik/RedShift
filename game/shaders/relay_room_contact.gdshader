shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;

// One transparent batch per room. Panel UVs are metres from the centre.
varying vec2 profile;
void vertex(){
	profile = CUSTOM0.xy;
}
void fragment(){
	float feather = max(.005,profile.x);
	vec2 extent = UV2 - vec2(feather);
	float radius = max(0.,min(extent.x,extent.y)*profile.y);
	vec2 q = abs(UV) - extent + vec2(radius);
	float d = length(max(q,vec2(0.))) + min(max(q.x,q.y),0.) - radius;
	float t = clamp(d / feather, 0., 1.);
	// Tight at the foot, widening underneath the overhang.
	float shade = (1.-t)*(1.-t);
	ALBEDO = vec3(.002,.0015,.001);
	ALPHA = COLOR.a * shade * (1.-smoothstep(10.,15.,length(VERTEX)));
}
