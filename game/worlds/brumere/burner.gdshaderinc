#include "res://shaders/air_weather.gdshaderinc"
uniform float heat_refraction : hint_range(0.,1.) = 1.;

// Keep in step with burner_light.gd. Compute once per vertex, never per
// ray sample. The air clock survives a stop or district origin change.
float burner_pulse(float t, float phase){
	return .51*sin(6.4*t+phase)+.31*sin(12.61*t+3.*phase)+.18*sin(21.79*t-phase);
}

vec2 furnace_hash(vec2 p){
	// Shared lattice corners must be bit-identical on either side of a
	// cell. Floating multiply-add rounding is visible in the curled gas.
	uvec2 v = uvec2(ivec2(p))*1664525u+1013904223u;
	v.x += v.y*2246822519u;
	v.y += v.x*3266489917u;
	v = v ^ (v >> uvec2(16u));
	v.x += v.y*1664525u;
	v.y += v.x*1664525u;
	return vec2(v)*(1./4294967296.);
}

// A thin layer of rising air. Rays turn towards denser, cooler gas.
// Differentiate a smooth temperature field analytically, once per ray.
// Elongate the cells vertically and rotate the lattice off the grate.
vec2 burner_bend(vec2 p, float time){
	mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
	vec2 q = turn*vec2(p.x+.31*sin(p.y*.71-time*.53),p.y*.52-time);
	vec2 a = floor(q);
	vec2 f = fract(q);
	vec2 w = f*f*f*(f*(f*6.-15.)+10.);
	vec2 dw = 30.*f*f*(1.-f)*(1.-f);
	float lo = furnace_hash(a).x;
	float east = furnace_hash(a+vec2(1.,0.)).x;
	float north = furnace_hash(a+vec2(0.,1.)).x;
	float hi = furnace_hash(a+vec2(1.)).x;
	vec2 g = dw*vec2(mix(east-lo,hi-north,w.y),mix(north-lo,hi-east,w.x));
	g = transpose(turn)*g;
	g.y = .52*g.y+.22*g.x*cos(p.y*.71-time*.53);
	return -g*inversesqrt(1.+dot(g,g))*heat_refraction;
}
