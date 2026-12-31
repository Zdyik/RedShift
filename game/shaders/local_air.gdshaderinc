#include "res://shaders/air_field.gdshaderinc"
// Feet in the current render origin. W is the signed, damped response of
// each sample. Pressure is evaluated along a segment, never a series of dots.
global uniform vec4 air_track_0;
global uniform vec4 air_track_1;
global uniform vec4 air_track_2;
global uniform vec4 air_track_3;
global uniform vec4 air_track_4;
global uniform vec4 air_track_5;
global uniform vec4 air_track_6;

vec3 air_sweep(vec3 p,vec4 a,vec4 b,float flat_floor,vec3 previous){
	vec3 edge=b.xyz-a.xyz;
	vec3 q=p-a.xyz;
	edge.y*=flat_floor;
	q.y*=flat_floor;
	float u=clamp(dot(q,edge)/max(.00001,dot(edge,edge)),0.,1.);
	vec3 radial=q-u*edge;
	float reach=1.-smoothstep(.008,.415,dot(radial,radial));
	float load_at=mix(a.w,b.w,u)*reach;
	// A little push in the direction of travel keeps the exact centre
	// from sticking straight up. The newest end is always a.
	vec3 away=radial-.23*edge;
	vec3 response=away*(load_at*inversesqrt(.0064+dot(away,away)));
	return dot(response,response)>dot(previous,previous)?response:previous;
}
vec3 air_path(vec3 p,float height_mask){
	vec3 d=p-air_track_0.xyz;
	d.y*=height_mask;
	if(dot(d,d)>58.||air_track_0.w==0.)return vec3(0.);
	vec3 v=air_sweep(p,air_track_0,air_track_1,height_mask,vec3(0.));
	v=air_sweep(p,air_track_1,air_track_2,height_mask,v);
	v=air_sweep(p,air_track_2,air_track_3,height_mask,v);
	v=air_sweep(p,air_track_3,air_track_4,height_mask,v);
	v=air_sweep(p,air_track_4,air_track_5,height_mask,v);
	return air_sweep(p,air_track_5,air_track_6,height_mask,v);
}
vec3 air_wake3(vec3 xyz,float t){
	return air_path(xyz,1.)*(.975+.025*sin(t*6.1));
}
vec2 air_wake(vec2 xz,float t){
	return air_path(vec3(xz.x,0.,xz.y),0.).xz*(.975+.025*sin(t*6.1));
}
