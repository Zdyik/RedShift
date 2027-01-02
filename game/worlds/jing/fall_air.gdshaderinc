#ifndef JING_FALL_AIR
#define JING_FALL_AIR
#include "res://shaders/air_field.gdshaderinc"

// Integrate the horizontal drag from release. The wind and the channel are
// in different frames: each waterfall has its own bearing. sample the same
// gust on the sheet and in the spray, with more drift on smaller droplets.
vec2 fall_drift(vec3 mouth, mat3 frame, float age, float t){
	vec3 breeze=air_wind(mouth.xz,t-.71*age,0.);
	vec2 flow=mix(air_current(0.)*.5,breeze.xy,.68);
	vec3 local=transpose(frame)*vec3(flow.x,0.,flow.y);
	// The outward rock face shelters the jet until it clears the lip.
	float d=max(0.,age-.16);
	return vec2(local.x,max(local.z,-.14))*(.49*d*d);
}

// The centre of a primary spray bow is opposite the sun. Only an arc
// where droplets cross the 40-42 degree cone is visible. Overlapping
// lobes and angular antialiasing avoid narrow coloured rings at distance.
vec3 fall_bow(float alignment){
	vec3 offset=vec3(alignment)-vec3(.743,.755,.766);
	float width=.012+min(.015,fwidth(alignment));
	vec3 u=offset/width;
	return exp(-u*u)*vec3(.92,.81,.94);
}
#endif
