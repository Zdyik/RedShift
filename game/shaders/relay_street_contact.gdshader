// One shallow footprint per fixed street prop. Remain depth-tested so
// people, curbs and other objects can obscure the contact on the paving.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying flat vec4 footprint;
varying vec2 metres;
void vertex(){
	footprint=INSTANCE_CUSTOM;
	metres=VERTEX.xz*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	vec2 q=abs(metres)-footprint.xy+footprint.z;
	float d=max(0.,length(max(q,vec2(0.)))-footprint.z);
	float contact=.63*exp(-10.*d)+.37*(1.-smoothstep(.0,.82,d));
	ALBEDO=vec3(.001,.002,.004);
	// Only the weather drum has a 95 cm circular seat. The other prop
	// silhouettes keep their existing feather and dimensions.
	if(abs(footprint.z-.95)<.003){
		float lip=max(0.,d-.12);
		float dirt=vnoise2(metres*vec2(7.3,11.4));
		float apron=1.-smoothstep(.018,.227+.31*dirt,lip);
		float stain=smoothstep(.29,.71,dirt)*apron;
		// Mineral trails below the two return pipes, at 30 and 210 degrees.
		float chute=abs(dot(metres,vec2(.866025,-.5)))+.054*(dirt-.5);
		float run=(1.-smoothstep(.021,.112+lip*.15,chute))*(1.-smoothstep(.06,.62,lip));
		ALBEDO+=vec3(.032,.013,.006)*stain;
		contact=1.02*exp(-lip*25.)+.39*apron+.39*stain+.5*run;
		contact=min(1.53,contact);
	}
	ALPHA=contact*footprint.w*(1.-smoothstep(36.,75.,length(VERTEX)));
}
