shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 lamps[18];
varying flat vec3 hue;
varying flat vec3 optics;
varying flat float drift;
void vertex(){
	vec4 car=INSTANCE_CUSTOM;
	bool spray=VERTEX.z>1.5;
	bool head=VERTEX.z<0.;
	float side=sign(VERTEX.x);
	int model=int(floor(car.r*.25));
	car.r-=4.*float(model);
	vec4 bulb=lamps[model];
	vec3 at=vec3(side*(head?bulb.x:bulb.z),head?bulb.y:bulb.w,head?-car.g-.018:car.b+.018);
	float braking=step(car.a,-.001);
	float speed=abs(car.a);
	vec3 aim=(MODEL_MATRIX*vec4(0.,0.,sign(at.z),.0)).xyz;
	if(spray)at=vec3(.81*side,.326,car.r+.23);
	vec3 centre=(MODEL_MATRIX*vec4(at,1.)).xyz;
	vec3 eye=CAMERA_POSITION_WORLD-centre;
	float distance_m=max(length(eye),.001);
	float axial=dot(eye/distance_m,aim);
	float size=.69+.0082*distance_m;
	float gain=smoothstep(2.2,13.,distance_m)*exp(-.0047*distance_m);
	vec3 plane=(INV_VIEW_MATRIX*vec4(UV*vec2(1.65,1.)*size,.0,.0)).xyz;
	vec3 color=head?vec3(.69,.842,1.):vec3(1.,.025,.004);
	if(spray){
		plane=aim*(.1+UV.x)*1.52+MODEL_MATRIX[1].xyz*(.47*UV.y+.12*UV.x);
		plane+=MODEL_MATRIX[0].xyz*(side*.165*(.94+UV.x));
		plane.xz+=planet_wind.xy*.019*max(.0,UV.x+.17);
		color=vec3(.177,.221,.256)+vec3(.21,.016,.002)*(.2+braking);
		gain*=smoothstep(4.,17.,speed)*(1.-smoothstep(49.,98.,distance_m))*smoothstep(.23,.95,planet_weather.y);
	}else{
		gain*=smoothstep(.19,.91,axial)*(head?.78:.61+1.37*braking);
	}
	hue=color*gain;
	optics=vec3(distance_m,axial,float(spray));
	drift=side*.293+car.r*3.25;
	VERTEX=at+transpose(mat3(MODEL_MATRIX))*plane;
}
void fragment(){
	vec2 q=UV*vec2(1.65,1.);
	float radius=length(q);
	float strength=.0;
	if(optics.z>.5){
		vec2 stream=UV*vec2(.83,.52)+vec2(-TIME*1.65+drift,TIME*.24);
		float mist=texture(grain,stream).r;
		strength=smoothstep(.29,.89,mist)*(1.-smoothstep(.26,1.,length(UV)))*.32;
	}else{
		float spot=exp(-radius*6.4)*.52+exp(-radius*2.9)*.23;
		float width=.062+.00062*min(150.,optics.x);
		float core=exp(-dot(q,q)/(width*width));
		float streak=exp(-abs(q.y)*53.-abs(q.x)*3.3)*.28;
		strength=(core*1.84+spot+streak)*(1.-smoothstep(.69,1.,radius));
	}
	ALBEDO=hue*strength;
	ALPHA=1.;
}
