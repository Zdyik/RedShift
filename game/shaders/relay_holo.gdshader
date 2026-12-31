// Projected images. The artwork is light on black. A few copies stepped along the view give it thickness.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float energy = 1.2;
uniform float depth = .02;               // thickness as a share of the width
uniform float lines = 220.;
uniform vec4 region = vec4(0.,0.,1.,1.); // part of a sheet: offset, size
uniform bool flip_back = true;           // readable from behind
uniform vec2 far_only = vec2(0.);        // appears between these distances, for marks meant to be read from afar
uniform bool single = false;             // seen from the front only
varying vec3 v_view;
void vertex(){
	vec3 c=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	v_view=VERTEX-c;
}
void fragment(){
	if(single && !FRONT_FACING) discard;
	float seen=far_only.y>0.?smoothstep(far_only.x,far_only.y,distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz)):1.;
	if(seen<.004) discard;
	vec2 uv=UV;
	vec3 r=normalize(v_view);
	vec2 slip=r.xy/max(abs(r.z),.25)*vec2(1.,-1.)*depth;
	if(flip_back && !FRONT_FACING){ uv.x=1.-uv.x; slip.x=-slip.x; }
	float glitch=step(.985,fract(sin(floor(TIME*9.)*12.9)*43.7))*step(.8,fract(sin(floor(uv.y*28.)+floor(TIME*20.))*91.7));
	uv.x+=glitch*.02;
	vec3 c=vec3(0.);
	for(int i=0;i<4;i++){
		vec2 q=uv+slip*float(i);
		vec2 inside=step(vec2(0.),q)*step(q,vec2(1.));
		c+=texture(art,region.xy+q*region.zw).rgb*inside.x*inside.y*(i==0?1.:.2);
	}
	float px=fwidth(uv.y)*lines;
	float scan=mix(.72+.28*sin((uv.y*lines-TIME*3.)*6.283),.72,smoothstep(.25,.8,px));
	float sweep=1.+.24*smoothstep(.89,1.,sin(uv.y*3.-TIME*1.1)*.5+.5);
	float breathe=.94+.06*sin(TIME*2.3);
	float angle=clamp(abs(r.z),0.,1.);
	vec3 plate=c*energy*scan*sweep*breathe*seen*(.56+.44*sqrt(angle));
	float peak=max(plate.r,max(plate.g,plate.b));
	ALBEDO=plate/(1.+.19*max(.0,peak-1.31));
}
