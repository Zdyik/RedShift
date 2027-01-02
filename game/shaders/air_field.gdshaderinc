#ifndef AIR_FIELD_INCLUDED
#define AIR_FIELD_INCLUDED
#include "res://shaders/planet_weather.gdshaderinc"
// Spatial phases use integer harmonics of each map's floating-origin
// stride. The same fronts drive the primary bend, cloth and airborne mist.
vec2 prevailing_wind(float region){
	if(region<.5)return vec2(.895,.446);
	if(region<1.5)return vec2(.819,.574);
	if(region<2.5)return vec2(.964,-.266);
	return vec2(.926,.378);
}
vec2 air_current(float region){
	if ((region<1.5 || region>2.5) && planet_wind.w>.001)
		return planet_wind.xy / max(.001,length(planet_wind.xy));
	return prevailing_wind(region);
}
vec3 air_wind(vec2 xz,float t,float region){
	float period=region>2.5?192.:512.;
	vec2 uv=mod(xz,vec2(period))*(6.28318530718/period);
	// Keep spatial frequencies fixed as the wind veers. Rounding a moving
	// vector to the rebase lattice would make the entire canopy jump.
	vec2 axis=prevailing_wind(region);
	vec2 perp=vec2(-axis.y,axis.x);
	vec2 wave=floor(axis*(period/38.)+.5);
	vec2 detail=floor(axis*(period/14.)+perp*(period/41.)+.5);
	vec2 side=floor(perp*(period/53.)+.5);
	float slow=sin(dot(side,uv)-.427605667*t+region*1.53);
	float drift=sin(dot(wave,uv)-t*.836012711+.63*slow);
	float crest=sin(dot(detail,uv)-2.206096175*t+1.1*drift);
	float surge=smoothstep(-.84,1.06,drift*.72+crest*.28+.18*slow);
	float speed=.18+.76*surge+.10*crest;
	float twist=.23*slow+.16*crest;
	if((region<1.5 || region>2.5) && (planet_weather.z>.0 || planet_wind.w>.001)){
		axis = air_current(region);
		perp = vec2(-axis.y,axis.x);
		speed = speed*(.5+.82*planet_wind.w) + .32*planet_wind.w;
		surge = mix(surge,planet_wind.w,.46);
		float breeze=smoothstep(.0,1.45,length(planet_wind.xy));
		speed*=breeze;
		surge*=breeze;
	}else if(region>2.5){
		// Keep the prevailing direction of Vesper's ballistic rain.
		vec2 rain=vec2(.088,.036)+vec2(.056,.028)*sin(t*1.47)+vec2(.013,-.035)*cos(t*.57);
		axis=mix(axis,rain*10.4,.57);
	}else if(region>1.5){
		speed*=.57;
		twist*=.62;
	}else if(region>.5){
		speed*=1.13;
	}
	return vec3((axis+perp*twist)*speed,surge);
}
#endif
