shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform bool route=false;
uniform bool selected=false;
void vertex(){
	// Expand a centreline in view space, so a path stays legible at any zoom.
	vec3 p = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 tangent = (MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz;
	vec2 v = normalize(tangent.xy*p.z - tangent.z*p.xy + .000001);
	p.xy += vec2(v.y,-v.x)*UV.y*abs(p.z)*(route?.0024:.0012);
	POSITION = PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
	float width = 1.-smoothstep(.02,1.,abs(UV.y));
	if(route){
		float sweep = fract(UV.x-TIME*.38);
		float marker = exp(-pow(abs(sweep-.45)*34.,2.));
		ALBEDO = vec3(1.,.42,.098)*(.88+marker*3.);
		ALPHA = width*(.78+.22*smoothstep(.04,.15,fract(UV.x*36.)));
	} else {
		ALBEDO = selected ? vec3(.25,.75,.95) : vec3(.32,.52,.69);
		ALPHA = width*(selected?.68:.28);
	}
}
