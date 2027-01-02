#include "res://shaders/vesper/cart_cover.gdshaderinc"
#include "res://shaders/vesper/road_cover.gdshaderinc"
#define RAIN_VESPER
#include "res://shaders/rain_transport.gdshaderinc"
#undef RAIN_VESPER
uniform vec4 bulb_tint : source_color;

// Resolve at the original contact, before wind moves the airborne spray.
// A roof redirects the event to its top even when it hides the street.
float rain_landing(vec2 pos,int bits,float base){
	if(bits<0)return base;
	float top=max(base,road_top(pos,true));
	if(bits>0 && top<21.)top=max(top,shelter_top(pos,bits));
	return top;
}

float exposed(vec3 wp,int layout_bits,float margin){
	if(layout_bits<0)return 1.;
	if(below_road(wp))return .0;
	if(layout_bits==0){
		vec2 d=abs(mod(wp.xz,192.)-96.);
		float eaves=smoothstep(3.78,5.,min(d.x,d.y));
		return max(1.-smoothstep(10.85,13.6,margin)*eaves,smoothstep(4.7,5.2,wp.y));
	}
	if(wp.y<21. && wp.y<shelter_top(wp.xz,layout_bits))return .0;
	return 1.;
}


// Matches gutter.gd's 2.113 x .339 m inlet at each 12 m interval.
bool over_inlet(vec2 street){
	float s=max(street.x,street.y);
	float z=20.+12.*clamp(round((s-20.)/12.),0.,6.);
	return abs(min(street.x,street.y)-7.827)<.17 && abs(s-z)<1.057;
}

vec3 rain_velocity(vec3 landing,vec3 eye,float t,float speed){
	vec2 drift=rain_flow(landing,eye,t,speed);
	return vec3(drift.x,-speed,drift.y);
}

// A cylinder of cells, fading completely before the grid steps over.
float macro_drop(float d){
	return 1.-smoothstep(1.96,2.63,d);
}
