#include "res://shaders/vesper/breakwater.gdshaderinc"
uniform float boundary_m;
uniform vec2 origin_m;

// The dense band follows the seawall. All coordinates remain local so
// the 11 cm grid survives a 36 km change in the city's origin.
vec2 ocean_anchor(vec2 eye){
	vec2 address=eye+origin_m;
	vec2 limit=sign(address)*boundary_m-origin_m;
	vec2 align=1.-smoothstep(vec2(6.),vec2(58.),abs(eye-limit));
	return mix(eye,limit+sign(address)*4.,align);
}

vec2 ocean_spacing(vec2 index){
	vec2 a=abs(index);
	vec2 r=max((a-74.)/45.,vec2(0.));
	return sign(index)*(.11*a+1619.*r*r*r*r*r);
}

// xy is the outward axis, z the distance from the wall and w the
// weight of the reflected train. Shared by surface and immersion.
vec4 ocean_coast(vec2 p,vec2 eye){
	vec2 wall=sign(p+origin_m);
	vec2 shore=wall*(p-(wall*boundary_m-origin_m));
	float reach=max(shore.x,shore.y);
	vec2 axis=wall*(shore.x>shore.y?vec2(1.,0.):vec2(0.,1.));
	float fade=reach>-.9?(1.-smoothstep(22.,60.,reach))*(1.-smoothstep(17.,77.,distance(p,eye))):0.;
	return vec4(axis,max(reach,0.),fade);
}
