#ifndef AVENUE_CONTACT_INCLUDED
#define AVENUE_CONTACT_INCLUDED
#include "res://shaders/planet_weather.gdshaderinc"

// Same 12 mm invert and 22.5 mm grate underside as _roadbed/_drain.
float avenue_level(float u) {
	float filling = smoothstep(.002,.10,max(planet_runoff.x,.35*planet_runoff.y));
	float depth = mix(.010,.0138+.0058*planet_runoff.x,filling);
	return depth+.0022*filling*clamp((u-.086)/.013,0.,1.);
}

// Stationing is continuous across the eight streamed road meshes.
// The regular drains are fixed before the plot stagger; a landing's
// grate moves with its cart. Plot 15 has the extra, odd-numbered one.
float avenue_drain(float station, float side, float bank, float style) {
	float i = clamp(2.*round((station-47.64)/30.),2.,24.);
	float drain = 45.+15.*i+2.64+.24*sin(i+side);
	float phase = bank*3.8+side*4.+style;
	if(i==6. || i==22.) drain = 45.+15.*i+4.01+.53*sin(i*2.48+phase);
	float delta = station-drain;
	float landing = station-(45.+15.*15.+4.01+.53*sin(15.*2.48+phase));
	return abs(delta)<abs(landing) ? delta : landing;
}

uniform vec4 jing_avenue = vec4(0.);

// A 1 m catchment texel covers the gutter and several adjacent slabs.
// Resolve the impact at the actual drop centre, preserving any roof,
// vehicle or other higher surface supplied by the common height map.
float avenue_top(vec2 survey, float level) {
	if(jing_avenue.w<.5 || abs(level-jing_avenue.z-.052)>.004) return level;
	vec2 q = survey-jing_avenue.xy;
	bool horizontal = abs(q.x)>abs(q.y);
	float station = max(abs(q.x),abs(q.y));
	float across = horizontal ? -q.y*sign(q.x) : q.x*sign(q.y);
	float u = abs(abs(across)-5.76);
	if(station<36. || station>560. || u>.23) return level;
	if(station<=460. && u<.18) {
		float side = horizontal ? (q.x>0. ? 1. : 3.) : (q.y>0. ? 0. : 2.);
		float grate = abs(avenue_drain(station,side,sign(across),jing_avenue.w-1.));
		if(grate<.55 && u>.116) return jing_avenue.z+.0705;
		if(grate<.55 && grate>.47 && u<.14) return jing_avenue.z+.065;
		if(grate<.47 && u<.124 && abs(fract(grate/.119)-.5)<.374)
			return jing_avenue.z+.0715;
	}
	float profile = mix(.012,.05,clamp((u-.096)/.021,0.,1.));
	profile += .008*clamp((u-.117)/.028,0.,1.);
	profile -= .006*clamp((u-.145)/.085,0.,1.);
	return jing_avenue.z+max(profile,avenue_level(u));
}
#endif
