shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"
uniform int hour=0;
varying flat vec3 tint;
varying flat int kind;
varying flat float seed;
varying flat float energy;

void vertex(){
	kind=int(INSTANCE_CUSTOM.x+.5);
	float k=INSTANCE_CUSTOM.y;
	seed=k;
	float m=INSTANCE_CUSTOM.z;
	float size=INSTANCE_CUSTOM.w;
	float night=hour==2?1.:(hour==1?.52:(hour==3?.24:.03));
	float time=TIME;
	vec3 pos=MODEL_MATRIX[3].xyz;
	vec2 wind=air_wind(pos.xz,time-k,0.).xy;
	vec2 s=vec2(size);
	float angle=0.;
	float fade=195.;
	energy=1.;
	if(kind==0){
		float fall=fract(time*(.074+.059*k)+m);
		pos+=vec3(sin(time*.9+26.*m+fall*3.)*(.41+k),-.0,cos(22.*m+time*.71))+.63*vec3(wind.x,0.,wind.y);
		pos+=vec3(3.*fall,7.*(1.-fall),1.8*fall);
		s*=vec2(.73,1.)*(.73+.27*cos(time*3.+k*71.));
		tint=mix(vec3(.78,.194,.27),vec3(1.13,.68,.71),k)*(1.-night*.69);
		angle=time*(1.7+2.35*m)+k*36.;
		energy=smoothstep(.0,.15,fall)*(1.-smoothstep(.86,1.,fall));
	}else if(kind==1){
		float rise=fract(m+time*(.07+.034*k));
		pos+=vec3(wind.x*rise,1.36*rise,wind.y*rise);
		s*=vec2(1.68,.75)*(.56+.58*rise);
		angle=.14*sin(m*23.+time*.4);
		tint=mix(vec3(.72,.891,.776),vec3(.17,.56,.59),night);
		energy=.095*sin(3.14159*rise);
	}else if(kind==2){
		// Loose stellar river, with warm beacon stars drifting more slowly.
		float a=m*6.283185+time*.031;
		pos+=vec3(cos(a),sin(a),cos(a*2.))*(.37+k*1.37);
		fade=483.;
		tint=mix(vec3(.38,.83,1.58),vec3(1.67,1.23,.52),smoothstep(.64,.97,k));
		energy=(.32+.68*night)*(.68+.31*sin(time*(1.4+k)+m*147.));
	}else{
		pos+=vec3(wind.x,wind.y,1.)*.36;
		tint=mix(vec3(.18,.46,.92),vec3(.19,.84,.82),k);
		angle=.26*sin(time*.067+3.*m);
		s*=vec2(1.65,1.);
		fade=449.;
		energy=.049*night*night*(.61+.39*k);
	}
	vec4 view=VIEW_MATRIX*vec4(pos,1.);
	energy*=smoothstep(.14,1.16,-view.z)*(1.-smoothstep(fade*.62,fade,-view.z));
	vec2 v=VERTEX.xy*s;
	view.xy+=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*v;
	VERTEX=view.xyz;
	MODELVIEW_MATRIX=mat4(1.);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float d=dot(q,q);
	if(d>=1.)discard;
	float w=energy;
	if(kind==0){
		w*=1.-smoothstep(.38,.93,d+.23*q.y);
	}else if(kind==2){
		w*=exp(-129.*d)*3.6+.31*exp(-13.*d)+.083*exp(-4.2*d);
	}else{
		float cloud=fbm2(q*3.43+seed*17.31+vec2(.06,.018)*TIME,3);
		w*=smoothstep(.15,.75,cloud)*(1.-smoothstep(.0,.91,d));
	}
	ALBEDO=tint*w;
	ALPHA=w*(kind==0?1.:(kind==1?.88:.028));
}
