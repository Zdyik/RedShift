// All rain layers use the same spatial gust as vegetation at this point.
// air_wind is a bend response, not a speed in m/s. Keep the physical
// scale (including an exact calm) from the current forecast.
#include "res://shaders/air_field.gdshaderinc"

#ifdef RAIN_VESPER
vec2 in_street(vec3 pos,vec2 flow){
	int bits=street_at(pos.xz);
	if(bits<0)return flow;
	vec2 lane=mod(pos.xz+96.,192.)-96.;
	if(bits==0){
		// A block bounded by two crossing streets. Constrain the
		// across-street component, releasing it at the junction.
		vec2 wall=smoothstep(vec2(9.),vec2(21.),abs(lane.yx));
		float free_air=smoothstep(5.,35.,pos.y);
		vec2 near_wall=smoothstep(vec2(4.),vec2(11.),abs(lane));
		vec2 drag=wall*(.66+.24*near_wall);
		return flow*(1.-(1.-free_air)*drag);
	}
	// Resolve the open sides of stations and canopies in block space.
	vec2 upwind=pos.xz-flow*min(2.,6./max(.01,length(flow)));
	float height=shelter_top(upwind,street_at(upwind));
	return flow*(1.-.71*smoothstep(.15,3.5,height-pos.y));
}
#else
uniform float rain_region;
uniform sampler2D elevation : filter_nearest, repeat_enable;
uniform sampler2D outer_cover : filter_nearest, repeat_enable;
uniform vec2 phase_origin;
float windbreak(vec3 pos,vec2 axis,float reach,float from_eye){
	vec2 upwind=pos.xz-axis*reach;
	// The rings wrap in survey coordinates. Fade a probe out before
	// it can sample an unrelated building on the opposite side.
	float near_edge=from_eye+reach;
	float h=textureLod(elevation,upwind/24.,.0).r;
	float outer=textureLod(outer_cover,upwind/48.,.0).r;
	float a=smoothstep(.18,1.35+.34*reach,h-pos.y);
	float b=smoothstep(.35,2.1+.34*reach,outer-pos.y);
	return mix(a,b,smoothstep(8.,11.,near_edge))*(1.-smoothstep(19.,22.,near_edge));
}
#endif

// Horizontal velocity for a resolved drop, in m/s. The heavier drops
// have a longer response time to the short disturbances close to walls.
vec2 rain_flow(vec3 pos,vec3 eye,float t,float fall){
	float speed=length(planet_wind.xy);
	if(speed<.01)return vec2(.0);
#ifdef RAIN_VESPER
	vec3 gust=air_wind(pos.xz,t,3.);
	float height=max(.0,pos.y);
#else
	vec3 gust=air_wind(pos.xz-phase_origin,t,rain_region);
	float from_eye=length(pos.xz-eye.xz);
	float floor_y=from_eye<10.?textureLod(elevation,pos.xz/24.,.0).r:textureLod(outer_cover,pos.xz/48.,.0).r;
	float height=floor_y< -100.?max(.0,pos.y-eye.y+1.6):max(.0,pos.y-floor_y);
#endif
	float response=smoothstep(4.5,9.5,fall);
	float strength=length(gust.xy);
	vec2 axis=strength>.0001?gust.xy/strength:planet_wind.xy/speed;
	float profile=mix(.42,.83,smoothstep(.0,11.,height+.9*response));
	float coupling=mix(.96,.71,response);
	float magnitude=profile*coupling*speed*(.36+.53*min(1.15,strength));
	vec2 flow=axis*magnitude;
#ifdef RAIN_VESPER
	return in_street(pos,flow);
#else
	float lee=max(.86*windbreak(pos,axis,2.55,from_eye),.64*windbreak(pos,axis,6.2,from_eye));
	return flow*(1.-lee);
#endif
}
