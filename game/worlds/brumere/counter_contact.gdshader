shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

// Signed distance outside the measured footprint, in units of its
// padded border. Box contacts have a short radius around the corners.
void fragment() {
	vec2 p = abs(UV-.5)*2.;
	vec2 span = max(vec2(.001),1.-COLOR.rg);
	vec2 side = (p-COLOR.rg)/span;
	float box = length(max(side+.10,vec2(0.)))-.10;
	float disc = (length(p)-COLOR.r)/span.x;
	float d = max(0.,mix(box,disc,COLOR.b));

	// Reject a shelf overhang or a gap between boards. Evaluate separation
	// normal to the supporting plane even when viewed nearly edge-on.
	float z = textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,z),1.);
	float gap = abs(dot(hit.xyz-VERTEX*hit.w,NORMAL))/max(.00001,hit.w);
	float support = 1.-smoothstep(.0014,.0038,gap);

	// Cosine-weighted visibility lost to a nearby vertical lip of height h
	// falls as 1 - d / sqrt(d*d + h*h). Limit the effective height here;
	// broad occlusion and cast shadows are already supplied by the scene.
	float distance_m = length(VERTEX);
	float fine = 1.-smoothstep(1.7,4.8,distance_m);
	float seam = 1.-d*inversesqrt(d*d+.112*.112);
	float skirt = 1.-d*inversesqrt(d*d+.466*.466);
	float contact = (.45*seam*fine+.55*skirt)*(1.-smoothstep(.58,1.,d));
	contact *= COLOR.a*support*(1.-smoothstep(4.3,8.,distance_m));
	// Leave some amber return from the timber. A multiplier preserves
	// the local grain, colour and existing light without adding black ink.
	ALBEDO = 1.-vec3(.88,.96,1.)*contact;
	ALPHA = 1.;
}
