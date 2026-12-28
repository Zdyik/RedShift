// Shared optics for the bonded pane and broken glass. The atlas is local
// to this street. Keep its colours and recover narrow highlights from the
// brightest architectural lights without lifting the blacks.
#include "res://shaders/relay_reflect.gdshaderinc"

const float GLASS_IOR=1.52;
const float AIR_TO_GLASS=1./GLASS_IOR;

// Unpolarized Fresnel, with the second glass/air boundary of a clear sheet.
float sheet_fresnel(float cosine){
	float c=clamp(cosine,0.,1.);
	float t=sqrt(1.-AIR_TO_GLASS*AIR_TO_GLASS*(1.-c*c));
	vec2 a=vec2(c,GLASS_IOR*c);
	vec2 b=vec2(GLASS_IOR*t,t);
	vec2 f=(a-b)/(a+b);
	float power=.5*dot(f,f);
	return 2.*power/(1.+power);
}

vec3 glass_light(vec3 direction,float lod){
	vec3 radiance=max(precinct(direction,lod)-vec3(.004,.006,.009),vec3(0.));
	float energy=dot(radiance,vec3(.2126,.7152,.0722));
	return mix(vec3(energy),radiance,.63)*(.86+3.1*energy*energy);
}

// Offset on the image plane for travel through parallel polished faces.
// Removing the along-view component keeps the optical axis stationary.
vec2 glass_offset(vec3 view,vec3 normal,float thickness){
	vec3 inside=refract(-view,normal,AIR_TO_GLASS);
	vec3 travel=inside*(thickness/max(.33,-dot(normal,inside)));
	return travel.xy-travel.z*view.xy/max(.2,view.z);
}

// Fractures transmit an image of the room or trap the ray between the
// broad faces. Smooth the critical angle a little for subpixel facets.
float internal_return(vec3 ray,vec3 axis){
	float c=abs(dot(ray,axis));
	return 1.-smoothstep(.71,.79,c);
}

vec3 cut_extinction(float distance_m){
	return exp(-vec3(8.8,1.68,3.24)*distance_m);
}
