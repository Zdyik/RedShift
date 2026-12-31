shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 ink : source_color;
uniform bool lettering;
instance uniform float delay = 0.;
varying vec3 local;
varying float fade;
void vertex(){
	local=VERTEX;
	vec3 origin=MODEL_MATRIX[3].xyz;
	float d=distance(origin,CAMERA_POSITION_WORLD);
	fade=smoothstep(2.,11.,d)*(1.-smoothstep(363.,733.,d));
	if(lettering){
		// The projected wordmark is readable from the opposing pavement.
		vec3 away=CAMERA_POSITION_WORLD-origin;
		if(dot(away,MODEL_MATRIX[2].xyz)<0.)VERTEX.x=-VERTEX.x;
	}
}
void fragment(){
	float tick=TIME+delay;
	if(lettering){
		float sweep=exp(-27.*abs(fract(local.x*.073-tick*.125)-.5));
		float row=local.y*13.;
		float lead=.87+.13*sin(TAU*row-tick*PI)*(1.-smoothstep(.2,.55,fwidth(row)));
		ALBEDO=(mix(ink,vec3(1.),.39)+ink*sweep*1.46)*lead;
		ALPHA=fade*.96;
	}else{
		// A finite haze plume in the open air above the projector lens.
		float h=local.y+.5;
		float edge=abs(dot(normalize(NORMAL),VIEW));
		float a=UV.x*TAU;
		float flow=.5+.5*cos(23.*a+1.2*sin(17.*a+tick*1.5707963)+.785398*tick);
		float seed=.5+.5*sin(3.*a+tick*.52359878+3.*h);
		float veil=(.36+.64*seed)*(.37+.63*pow(flow,6.));
		float falloff=(1.-smoothstep(.24,.97,h))*(.052+.78*exp(-10.*h));
		ALBEDO=ink*1.8;
		ALPHA=fade*falloff*veil*smoothstep(.005,.13,edge);
	}
}
