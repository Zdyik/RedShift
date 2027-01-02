shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/air_field.gdshaderinc"
uniform int hour=0;
varying flat vec3 colour;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	vec3 flow=air_wind(MODEL_MATRIX[3].xz,TIME-seed.y,0.);
	float ph=TIME*(.328+.22*seed.y)+seed.z*47.61;
	float flit=sin(ph*3.1+seed.y*2.);
	vec3 ride=vec3(flow.x,.0,flow.y)*(.58+.48*seed.x);
	ride+=vec3(cos(ph)*1.17+.3*flit,.27*sin(ph*1.61)+.12*cos(5.8*ph),sin(ph)*.83);
	vec4 view=MODELVIEW_MATRIX[3]+VIEW_MATRIX*vec4(ride,0.);
	float d=-view.z;
	float twinkle=sin(TIME*(2.64+.87*seed.x)+seed.z*38.+flit*.73);
	float pulse=smoothstep(-.64,.88,twinkle)*(.43+.55*seed.w)+.035;
	float dusk=hour==2?1.:hour==1?.83:hour==3?.46:.18;
	float power=pulse*dusk*(1.-.75*planet_weather.x)*smoothstep(.19,1.31,d)*(1.-smoothstep(58.,98.,d));
	view.xy+=VERTEX.xy*(.19+.26*seed.y+.18*pulse)*min(1.,power*33.);
	VERTEX=view.xyz;
	MODELVIEW_MATRIX=mat4(1.);
	colour=mix(vec3(.91,1.,.33),vec3(1.,.47,.086),seed.w)*power;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float d=dot(q,q);
	if(d>=1.)discard;
	ALBEDO=colour*(10.4*exp(-d*286.)+1.23*exp(-d*38.)+.19*exp(-d*5.));
	ALPHA=1.-smoothstep(.67,1.,d);
}
