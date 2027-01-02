#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
uniform float baked_cover = 0.;

vec3 nimbus_light(vec3 clear_sky, vec3 d, int period, float sun, float density, bool bake) {
	float cover = bake ? baked_cover : smoothstep(.22,.99,planet_weather.z);
	if (cover<=.0) return clear_sky;
	// As a bank moves in, fill gaps in the thinner vapour before
	// extinguishing the direct disc. Preserve a warm edge at dusk.
	float thickness = clamp(.56+.73*(density-.5),.08,1.);
	float amount = smoothstep(.04,1.0,cover+(thickness-.5)*.92);
	amount = mix(cover,amount,.8)*smoothstep(.0,.1,cover);
	amount = mix(amount,1.,smoothstep(.82,.99,cover));
	float horizon = exp(-6.8*max(.0,d.y));
	vec3 veil = vec3(.34,.41,.48);
	if (period==1) veil = mix(vec3(.146,.148,.184),vec3(.39,.234,.169),pow(sun,4.));
	if (period==2) veil = vec3(.013,.023,.039);
	if (period==3) veil = vec3(.34,.378,.397);
	float downpour = planet_weather.x;
	veil *= (1.38-.79*thickness+.29*horizon+.26*pow(sun,6.))*(1.-.50*downpour+.16*planet_wind.z);
	clear_sky = mix(clear_sky,min(clear_sky,vec3(1.45)),smoothstep(.44,.87,cover));
	// A buried discharge illuminates cloud from within, without baking
	// a flash into the prefiltered sky seen after the storm.
	float lobe = pow(max(.0,dot(d,vec3(.72,.6,.35))),5.);
	if (!bake) veil += vec3(.61,.80,1.)*(.35+1.76*lobe)*planet_weather.w*(.38+thickness);
	return mix(clear_sky,veil,amount);
}
