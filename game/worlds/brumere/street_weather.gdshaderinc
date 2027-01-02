#include "res://shaders/planet_weather.gdshaderinc"

// Saturated masonry stays dark after the wind falls. Moving rain forms
// another thin, glossier film only on an exposed face or upward return.
float rain_on_wall(vec3 n) {
	float slant = max(0.,n.y-.068*dot(n.xz,planet_wind.xy));
	float direct = planet_weather.x*min(1.,slant);
	float retained = planet_weather.y*clamp(.37+.61*n.y,0.,1.);
	return min(1.,retained+.73*direct);
}

// Group occupied windows by landing. The sill, glass and recessed room
// all see the same decision, even when crossing between mesh tiers.
float night_watch(vec2 cell,float address_seed,float source){
	float floor_light=hash12(vec2(address_seed,cell.y));
	float lit=smoothstep(.553,.837,source+.32*(floor_light-.55));
	float lamplight=.84+.43*smoothstep(.74,.97,source);
	return lit*lamplight;
}

// Both the recessed masonry and distant wall use the same metre chart.
// x = rain at the drips, y = soot in sheltered beds, z = surface wetness.
vec3 brume_weather(vec2 p, vec2 span, float bay, float stock,
		float grit, float wash, float trails, float px){
	float edge=min(p.x,span.x-p.x);
	float rel=abs(fract(p.x/bay)-.5);
	float threshold=stock==2. ? .351 : .282;
	float turn=abs((rel-threshold)*bay+.093*(grit-.17));
	float above=mod(.631-p.y,4.);
	float stain=smoothstep(.056,.292,trails+.32*wash);
	float spread=.061+.118*wash+.092*stain;
	float drip=(1.-smoothstep(.008,spread+px,turn))*(1.-smoothstep(.16,.67+1.12*stain,above));
	float pipe=(1.-smoothstep(.076,.43+px,abs(edge-bay+.12*(grit-.13))));
	float sill=(1.-smoothstep(.015,.334+px,above))*(1.-smoothstep(threshold,threshold+.09,rel));
	float course=1.-smoothstep(.019,.33+px,mod(.024-p.y,4.));
	float lintel=1.-smoothstep(.083,.72+.86*wash,span.y-p.y);
	float resolved=1.-smoothstep(.122,.44,px);
	// Rain runs in narrow strands below the sill. A charcoal bloom
	// remains under protected lips where the rain cannot wash it away.
	float washout=smoothstep(.13,.33,trails+.184*wash);
	float channel=(1.-smoothstep(.0,.23+px,turn))*exp(-above*.97);
	float rain=((.45+.55*stain)*max(drip,pipe*.62)+.56*channel*washout)*resolved;
	float ash=(.55+.45*stain)*(.43*sill+.23*course+.41*lintel)*resolved;
	float liquid = clamp(.32*stain+.64*rain,.0,1.)*(.13+.87*planet_weather.y);
	return vec3(rain*(.69+.31*planet_weather.y),ash,liquid);
}
