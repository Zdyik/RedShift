shader_type fog;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
uniform vec3 aerosol : source_color = vec3(.89,.93,.96);
uniform float concentration=.012;
uniform float region=0.;
uniform float seed_value=0.;
float mist_hash(vec3 p){
	vec3 q=fract(p*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float mist_field(vec3 p){
	vec3 c=floor(p);
	vec3 d=fract(p);
	d=d*d*(3.-2.*d);
	vec3 x=vec3(1.,0.,0.),y=x.zxy,z=x.yzx;
	vec4 lo=vec4(mist_hash(c),mist_hash(c+y),mist_hash(c+z),mist_hash(c+y+z));
	vec4 hi=vec4(mist_hash(c+x),mist_hash(c+x+y),mist_hash(c+x+z),mist_hash(c+1.));
	vec4 v=mix(lo,hi,d.x);
	return mix(mix(v.x,v.y,d.y),mix(v.z,v.w,d.y),d.z);
}
void fog(){
	vec3 q=UVW*2.-1.;
	float r2=dot(q,q);
	float veil=1.-smoothstep(.035,.995,r2);
	float mass=0.;
	// The upwind edge gathers moisture and clears first. Keep the front
	// moving in world axes even when the lamp or its street is rotated.
	vec3 p=WORLD_POSITION-OBJECT_POSITION;
	float delay=bank_phase(OBJECT_POSITION.xz,region);
	delay+=.052*tanh(.087*dot(p.xz,air_current(region)))+.017*q.y;
	float humidity=passing_mist(delay);
	if(veil*humidity>.0){
		float t=air_seconds(TIME);
		vec3 velocity=air_wind(WORLD_POSITION.xz,t,region);
		float flow=region<.5?.36:(region<1.5?.59:(region<2.5?.16:.48));
		// Advect two scales through a fixed envelope. A passing gust
		// warps the wisps rather than translating the entire volume.
		p.xz-=prevailing_wind(region)*(t*flow)+.59*velocity.xy;
		p.y+=.23*velocity.z;
		p+=vec3(.39,1.2,-.87)*mod(seed_value,173.);
		float broad=mist_field(p*vec3(.23,.42,.23));
		float wisp=mist_field(p*vec3(.64,1.12,.68)+broad*1.1);
		float cloud=smoothstep(.12,.91,.71*broad+.29*wisp);
		// The least dense wisps evaporate first. No permanent density
		// floor remains once a bank has passed.
		float cover=smoothstep(.0,.95,cloud+.32*humidity-.15);
		mass=veil*humidity*(.105+.98*cover)*(1.-.36*q.y);
	}
	DENSITY=mass*concentration;
	ALBEDO=aerosol;
	// No light is emitted by the aerosol. Godot integrates sun and
	// lamp shadow visibility at each occupied froxel.
	EMISSION=vec3(.0);
}
