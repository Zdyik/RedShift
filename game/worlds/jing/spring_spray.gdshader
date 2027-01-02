shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/fall_air.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 sky_tint=vec3(.64,.72,.75);
uniform vec3 sun_axis=vec3(.811,.523,.263);
uniform float daylight=1.;
#include "spring_domain.gdshaderinc"
#include "cascade_flight.gdshaderinc"
varying flat vec4 state;

void vertex() {
	float i=float(INSTANCE_ID);
	vec3 seed=hash33(vec3(i,stream.w+.33,23.17));
	float duration=sqrt(2.*stream.x/9.81);
	bool fine=mod(i,3.)<1.;
	float t=fract(TIME/(fine?.81:duration*(1.23+.55*seed.z))+seed.y);
	float s=seed.x*2.-1.;
	float age=fine?t*.81:duration*mix(.051,.926,t);
	float drag=age/duration;
	float lane=s*1.18;
	vec2 jet=spill_velocity(lane,stream.w,age-TIME,section(vec2(lane,.0)));
	float speed=jet.y;
	float y=-4.905*age*age;
	vec2 xz=vec2(lane*stream.y,.61+spill_edge(lane,stream.w))+jet*age;
	vec2 size;
	if(fine){
		// Aerated fingers and splashes at the brink already have solid
		// geometry. This is only the vapour in their lee.
		xz.x=s*stream.y*(.87+.27*seed.z)+s*age*.35;
		y=.13+age*(.26+seed.x)-5.35*age*age;
		xz.y=.61+age*(speed+.47*seed.z)+.17*seed.y;
		size=vec2(.39+.58*seed.x,.74+.68*seed.z)*(.35+1.42*t);
	}else{
		// A falling parcel leaves the dense ropes, spreads, and loses
		// horizontal momentum as the crosswind picks it up.
		float curl=1.7*seed.z+stream.w+age*1.26+TIME*.72+i*.51;
		xz+=vec2(s*(.14+.37*drag)+.36*cos(curl),.72*(seed.z-.5)+.2*sin(curl))*age;
		xz+=fall_drift(MODEL_MATRIX[3].xyz,mat3(MODEL_MATRIX),age,TIME)*(1.14+seed.z);
		y+=sin(TIME*.54+i)*drag;
		size=vec2(.93+.76*seed.z,1.53+.47*seed.x)*(1.35+drag*(9.28+13.41*drag));
	}
	vec4 centre=MODELVIEW_MATRIX*vec4(xz.x,y,xz.y,1.);
	float fade=smoothstep(.0,fine?.16:.085,t)*(1.-smoothstep(.68,1.,t));
	fade*=1.-smoothstep(fine ? 26.:664.,fine ? 62.:1090.,-centre.z);
	fade*=smoothstep(.2,fine?2.:5.,-centre.z);
	centre.xy+=VERTEX.xy*size*min(1.,fade*24.);
	VERTEX=centre.xyz;
	MODELVIEW_MATRIX=mat4(1.);
	state=vec4(seed.z,fade,size.x,fine?0.:1.);
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float radius=dot(uv,uv);
	if(radius>=1. || state.y<.002)discard;
	vec2 p=uv*vec2(2.2,1.56)+state.x*71.;
	vec2 curl=vec2(vnoise2(p+TIME*.13),vnoise2(p.yx-TIME*.23))-.5;
	float vapour=fbm2(p+curl+vec2(-TIME*.17,-TIME*.21),3);
	float raw=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float intersection=smoothstep(.0,state.z*.27,VERTEX.z-back.z/max(.000001,back.w));
	float alpha=mix(.064,.214,state.w)*smoothstep(.19,.77,vapour)*(1.-radius)*(1.-radius);
	float eye=dot(mat3(INV_VIEW_MATRIX)*VIEW,sun_axis);
	float solar=daylight*(1.-smoothstep(.21,.86,planet_weather.z));
	float rim=pow(max(.0,-eye),6.);
	vec3 transmitted=sky_tint*(.83+.43*state.x+solar*rim*.94);
	vec3 bow=fall_bow(eye)*state.w*solar*.36;
	ALBEDO=transmitted+bow*vec3(1.18,1.02,.97)+vec3(.26,.32,.41)*planet_weather.w;
	ALPHA=alpha*state.y*intersection;
}
