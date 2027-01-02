shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
#include "burner.gdshaderinc"
varying float heat;
varying float level;
varying flat float veil;
varying float tail;

void vertex(){
	float t=air_seconds(TIME);
	float phase=INSTANCE_CUSTOM.x;
	float pulse=burner_pulse(t,phase);
	float draft=.51*sin(t*3.82+.7)+.24*sin(t*7.15+phase)+.17*cos(t*11.3-phase);
	// The root clings to the wick. Higher layers see the same gust
	// progressively later, so the tip trails the belly of the flame.
	veil=UV2.x;
	level=clamp(VERTEX.y/.082,0.,1.);
	float y=veil>.5?.39:level;
	float lag=t-.143*y;
	vec2 bend=vec2(.79*sin(lag*4.37+phase)+.17*cos(13.5*lag+phase*3.),
		.42*sin(lag*6.49+phase*2.)+.17*sin(lag*18.32+phase));
	float live=.51*sin(11.7*t+phase)+.32*cos(21.7*t-phase)+.17*cos(34.53*t+phase*7.);
	heat=1.+.245*pulse+.099*live;
	tail=y*y;
	float distance_to_eye=length(MODELVIEW_MATRIX[3].xyz);
	float scale=clamp(.68+.31*INSTANCE_CUSTOM.y,.8,1.18);
	if(veil<.5){
		VERTEX.xz*=scale*(1.+.13*pulse+.089*live+.64*smoothstep(6.,23.,distance_to_eye));
		VERTEX.y*=1.+tail*(.233*pulse+.136*live-.166*abs(draft))+.074*sin(phase);
	}
	VERTEX.x+=.0036*smoothstep(.0,.21,y);
	VERTEX.xz+=bend*tail*.026;
	VERTEX.xz+=(transpose(mat3(MODEL_MATRIX))*vec3(.023*draft,0.,.011*draft)).xz*tail;
}
void fragment(){
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	if(veil>.5){
		ALBEDO=vec3(1.,.269,.034)*.079*pow(facing,9.)*heat;
		ALPHA=1.;
	}else{
		float t=level;
		float wick=1.-smoothstep(.23,.48,t);
		float body=(1.-wick*smoothstep(.24,.74,facing))*(.26+.74*smoothstep(0.,.72,facing));
		vec3 gas=mix(vec3(.034,.091,.41),vec3(2.48,.437,.022),smoothstep(.11,.31,t));
		gas+=vec3(2.72,1.55,.547)*smoothstep(.28,.87,facing)*smoothstep(.24,.49,t)*(1.-smoothstep(.54,.91,t));
		ALBEDO=gas*body*heat*(1.-smoothstep(.71,1.,t)*.69);
		ALPHA=smoothstep(.025,.123,t);
	}
}
