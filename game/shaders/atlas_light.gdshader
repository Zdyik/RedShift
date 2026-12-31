// Camera-facing optical sprites. Planet silhouettes themselves use opaque depth.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform int mode = 0;
uniform vec3 tint : source_color = vec3(1.);
uniform vec3 light_dir;
varying vec2 side;
void vertex(){
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	vec2 extent = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	center.xy += VERTEX.xy*extent;
	POSITION = PROJECTION_MATRIX * vec4(center,1.);
	side = (VIEW_MATRIX*vec4(light_dir,0.)).xy;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	vec3 c;
	if(mode==0){
		// Sun: tight white disc, amber corona and faint horizontal diffraction.
		float flare = exp(-abs(p.y)*255.-abs(p.x)*4.);
		float aa=max(.003,.55*fwidth(d));
		float limb=sqrt(max(.0,1.-d*d/(.073*.073)));
		float core=(.40+.60*limb)*(1.-smoothstep(.073-aa,.073+aa,d));
		c = vec3(5.,3.8,2.3)*core + vec3(1.,.55,.18)*(exp(-d*26.)*4.+exp(-d*6.)*.46);
		c += vec3(1.,.41,.2)*flare*.55;
	} else if(mode==1){
		float mu = max(0.,dot(p/max(d,.00001),vec2(side.x,-side.y)));
		c = tint*(.13+.74*mu)*exp(-max(0.,d-.746)*23.);
	} else {
		c = COLOR.rgb*(3.*exp(-d*d*185.)+.43*exp(-d*8.)+.095*exp(-d*3.5));
	}
	ALBEDO = c*(1.-smoothstep(.78,1.,d));
	ALPHA = 1.;
}
