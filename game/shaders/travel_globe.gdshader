shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/kestrel_world.gdshaderinc"
uniform int destination=0;
uniform vec2 screen=vec2(1600.,900.);
uniform vec2 drift=vec2(0.);
uniform float reveal=1.;
uniform bool preview=false;

float stars(vec2 p,float scale,float cutoff) {
	vec2 z=p*scale;
	vec2 cell=floor(z);
	float a=hash12(cell);
	vec2 d=fract(z)-(.17+.66*hash22(cell));
	return smoothstep(cutoff,1.,a)*exp(-dot(d,d)*95.);
}
void fragment(){
	vec2 p=(UV-.5)*screen+vec2(800.,450.);
	vec2 uv=p/900.;
	vec2 at=vec2(1090.,419.)+drift;
	float scale=destination==0 ? 248.:272.;
	vec2 k=preview?(UV-.5)*2.62:(p-at)/(scale*mix(.94,1.,reveal));
	k.y=-k.y;
	float r=length(k);
	vec3 air=air_color(destination);
	vec3 sun=normalize(vec3(-.83,.66,.19));
	vec3 color=vec3(.004,.008,.017);
	if(!preview){
		vec2 u=uv+drift*.00026;
		float mist=fbm2(u*4.7+vec2(2.,fbm2(u*3.,4)),6);
		float band=exp(-abs(u.x+u.y*1.44-1.94+.36*mist)*2.);
		color+=air*(.021+.56*mist*mist*band)*.38;
		color+=vec3(.13,.055,.024)*smoothstep(.43,.85,fbm2(u*6.9,5))*band;
		color+=vec3(.58,.73,.88)*(stars(u,136.,.88)*.52+stars(u,72.,.936)*1.25+stars(u,39.,.962)*1.43);
		color*=.11+.89*smoothstep(.18,1.,uv.x);
	}
	float illum=clamp(.48+.52*dot(k,sun.xy),.03,1.);
	color+=air*illum*(.16*exp(-5.6*abs(r-1.))+.49*exp(-62.*abs(r-1.)));
	vec3 n=vec3(k,sqrt(max(0.,1.-r*r)));
	float tilt=.31;
	float incline=.262;
	vec3 pole=normalize(vec3(-sin(tilt),cos(tilt),incline));
	vec3 right=vec3(cos(tilt),sin(tilt),0.);
	mat3 frame=transpose(mat3(right,pole,cross(right,pole)));
	if(r<1.){
		vec3 m=marble(frame*n,frame*sun,frame*vec3(0.,0.,1.),destination,TIME*.021+.74);
		color=mix(color,pow(m,vec3(.6))*1.21,smoothstep(.0,preview?.04:.006,1.-r));
	}
	if(destination==0){
		vec3 plane=vec3(k,-dot(pole.xy,k)/pole.z);
		float rad=length(plane);
		float span=fwidth(rad);
		if(rad>1.19 && rad<2. && (r>1. || plane.z>n.z)){
			float shadow=smoothstep(.96,1.06,length(plane-min(0.,dot(plane,sun))*sun));
			float dust=sampled_dust(rad,span);
			vec3 rock=mix(vec3(.23,.34,.49),vec3(.98,.93,.83),smoothstep(.28,.83,dust));
			color=mix(color,rock*(.13+.91*shadow),dust);
		}
	}
	if(!preview){
		vec2 spark=k-vec2(-.737,.691);
		float spot=length(spark);
		color+=vec3(.87,.91,1.)*(.52*exp(-spot*9.)+1.08*exp(-spot*95.)+.25*exp(-abs(spark.y)*366.-abs(spark.x)*2.8));
		color*=1.-.838*smoothstep(654.,860.,p.y);
		color*=1.-.79*(1.-smoothstep(0.,260.,p.x));
		color*=.71+.29*reveal;
	}
	COLOR=vec4(color,preview?1.-smoothstep(1.,1.3,r):1.);
}