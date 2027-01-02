#ifndef PAVEMENT_FLOW_INCLUDED
#define PAVEMENT_FLOW_INCLUDED
// Include after common.gdshaderinc for the inlet particle hashes.
#include "res://shaders/planet_weather.gdshaderinc"

// A higher bed score means a deeper hollow. Lower the waterline through
// one stationary relief field, leaving a smaller reserve in deep joints.
// Wet stone and pooled water have different clocks, even after a storm.
float paving_water(float bed, float pixel) {
	float fill = planet_runoff.x;
	float head = max(.50*mix(fill,sqrt(fill),.46),.242*planet_runoff.w);
	float border = .024+.054*smoothstep(.008,.132,pixel);
	return smoothstep(-border,border,bed+head-.881)
		*smoothstep(.0,.043,max(fill,planet_runoff.w));
}

// The first coordinate measures distance downstream. The second crosses
// the flow. Two short wave packets refract around stationary bed detail.
// Each clock coefficient is an integer multiple of 1/128 cycles per metre
// so the integrated travel distance can wrap without a visible jump.
vec2 runoff_slope(vec2 course, vec2 downhill, float bed, float channel, float pixel, float water) {
	float speed = planet_runoff.y*water*(1.-smoothstep(.019,.089,pixel));
	if(speed<.001) return vec2(0.);
	float t = planet_runoff.z;
	vec2 phase = vec2(dot(course,vec2(.6875,1.46875))-.453125*t,
			dot(course,vec2(-.4375,2.5625))+.203125*t);
	vec2 fold = sin(6.2831853*(phase+.17*bed));
	float group = smoothstep(-.89,1.46,fold.x+.74*fold.y);
	float crest = sin(6.2831853*(3.1875*course.x+.875*course.y-2.1875*t
			+.178*fold.x+.105*fold.y+.18*bed));
	float crosswave = sin(6.2831853*(5.4375*course.x-2.25*course.y-2.8125*t
			+.21*fold.y-.11*fold.x+.23*bed));
	crosswave *= 1.-smoothstep(.013,.046,pixel);
	vec2 side = vec2(-downhill.y,downhill.x);
	return (downhill*(crest+.39*crosswave)+side*(.26*crest-.32*crosswave))
		*speed*(.24+.76*group)*(.034+.052*channel);
}

// A single event can stay in the rain solver's neighbourhood for .76 s.
// Keep the displacement short compared with the .38 m event support.
vec2 runoff_velocity(vec2 downhill, float channel, float water) {
	return downhill*planet_runoff.y*water*(.027+.094*channel);
}

// Small entrained bubbles show the direction of the accelerating flow
// close to an inlet. No motion in isolated pools or on exposed grit.
// Chains break around eddies; phase and hash both tile at 128 m.
float inlet_bubbles(vec2 course, float water, float pixels) {
	float feed=water*smoothstep(.085,.87,planet_runoff.y)*(1.-smoothstep(.003,.015,pixels));
	if(feed<.001)return .0;
	float travel=planet_runoff.z;
	float meander=sin(13.*course.x-.046875*TAU*travel+24.*course.y);
	vec2 grid=vec2(course.x-.6875*travel,course.y+.009*meander)*vec2(16.,23.);
	vec2 cell=floor(grid);
	vec3 seed=hash33(vec3(mod(cell.x,1408.),cell.y,51.));
	vec2 d=(fract(grid)-.5-(seed.xy-.5)*.56)*vec2(.106,.053);
	float gate=.5+.5*sin(5.*course.x+meander+32.*course.y-TAU*travel*.5703125);
	float r=length(d);
	float size=.0018+.005*seed.y;
	float aa=max(.001,pixels*.54);
	float body=1.-smoothstep(size-aa,size+aa,r);
	float light=.31+.67*smoothstep(-.001,.004,d.x-d.y);
	return feed*body*light*smoothstep(.61,1.12,gate+.61*seed.z)*min(1.,size/aa);
}
#endif
