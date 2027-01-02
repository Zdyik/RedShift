#include "res://shaders/planet_weather.gdshaderinc"

// Thin the stream by event, not by pixel. The same impact coordinates
// identify a drop in flight, its ejecta and its wave on the pavement.
float shower_density(){
	float rate=planet_weather.x;
	return rate*(1.5-.5*rate);
}
float rain_event_weight(vec4 hit){
	float ticket=fract(dot(hit.xy,vec2(11.71,5.83)));
	return smoothstep(.0,.052,shower_density()-.948*ticket);
}

// When a pixel spans a short capillary wave, transfer its unresolved
// slope to the reflection lobe instead of sparkling or going mirror-flat.
float rain_blur(float pixels) {
	float coverage=smoothstep(.18,.96,planet_weather.x);
	return coverage*(.018+.039*smoothstep(.003,.014,pixels)+.023*smoothstep(.009,.027,pixels));
}

#define VARIABLE_RAIN_EVENTS
#include "res://shaders/rain_events.gdshaderinc"
#undef VARIABLE_RAIN_EVENTS

// A pressure cavity followed by a returning lip. xy is a signed normal
// perturbation, z occlusion in the short-lived hollow, w the part of the
// lip reflecting the open sky. Never paint an entire bright circumference.
vec4 impact_lip(vec2 radial, float age, float mass, float film, float pixel,
		vec2 current, vec2 sight) {
	float r2=dot(radial,radial);
	if(age>=.182 || r2>=.047*.047)return vec4(0.);
	float life=age/(.59+.41*mass);
	float spread=mix(.64,1.,film);
	float radius=(.005+.009*mass+life*(.275-.55*life))*spread;
	vec2 offset=radial-age*(.33*current+planet_wind.xy*.002);
	float d=length(offset);
	vec2 axis=offset/max(.002,d);
	float width=.006+.006*mass+.44*pixel;
	float edge=(d-radius)/width;
	float lip=1.-smoothstep(.0,1.25,abs(edge));
	float cavity=1.-smoothstep(.16*radius,radius+.4*width,d);
	float recoil=smoothstep(.024,.084,life);
	float slope=(clamp(1.57*edge,-1.,1.)+recoil*.43)*lip;
	slope+=cavity*mix(-.67,.51,recoil);
	// Finite footprint, then fade within the original cell even under
	// wind. The smallest primary-cell margin is 50 mm.
	float power=(.38+.62*mass)*(1.-smoothstep(.028,.182,life));
	power*=1.-smoothstep(.034*.034,.047*.047,r2);
	power*=1.-smoothstep(.006,.021,pixel);
	float facing=dot(axis,sight);
	float glint=smoothstep(.09,.91,abs(facing))*max(.0,facing*slope);
	float hollow=cavity*(1.-smoothstep(.021,.086,life))+.32*max(.0,-facing*slope);
	return vec4(axis*slope,hollow,glint)*power;
}

// Use the same clocks and tickets as the falling drops and the fine spray.
// Even a stone with only a thin wet skin can catch an isolated highlight.
vec4 rain_pressure(vec2 pos,float now,float pixel,float film,vec2 current,vec2 sight){
	if(planet_weather.x<=.001 || pixel>=.021)return vec4(.0);
	vec2 q=mod(pos,192.);
	vec2 grid=q*RAIN_GRID;
	vec4 hit=rain_event(floor(grid),now,false);
	vec2 eye_axis=sight+vec2(.14,-.19);
	eye_axis/=max(.24,length(eye_axis));
	vec4 pulse=impact_lip((fract(grid)-hit.xy)/RAIN_GRID,hit.z,hit.w,film,pixel,current,eye_axis)*rain_event_weight(hit);
	if(planet_weather.x>.26){
		vec2 fine_grid=RAIN_BASIS*q;
		vec4 tiny=fine_event(floor(fine_grid),now);
		vec2 radial=transpose(RAIN_BASIS)*(fract(fine_grid)-tiny.xy)/34.;
		float energy=fine_weight(tiny.w)*smoothstep(.26,.92,planet_weather.x)*cell_window(fine_grid);
		pulse+=impact_lip(radial,tiny.z,.26+.48*tiny.w,film,pixel,current,eye_axis)*energy;
		if(pixel<.012 && tiny.z<.236 && energy>.0){
			// Follow the spray with a weaker, travelling capillary wave.
			vec2 delta=radial-tiny.z*(.29*current+.0017*planet_wind.xy);
			float d=length(delta);
			float crest=d-.003-tiny.z*(.216+.089*tiny.w);
			float lobe=sin(crest*(320.-317.*tiny.z))*(1.-smoothstep(.0,.011+.048*tiny.z,abs(crest+.004)));
			float decay=(1.-smoothstep(.027,.236,tiny.z))*(1.-smoothstep(.003,.012,pixel));
			decay*=1.-smoothstep(.079,.1444,34.*dot(radial,radial));
			pulse.xy+=delta/max(.0025,d)*lobe*energy*decay*(.34+.38*tiny.w)*film;
		}
		// Most impacts during a downpour are too small to warrant a
		// particle. Interleave a second set of short capillary packets
		// at twice the spatial frequency. Their tilt breaks the larger
		// reflections before the waves reach subpixel scale.
		if(pixel<.006 && film>.06 && planet_weather.x>.36){
			vec2 capillary=fine_rain(q.yx*2.+vec2(13.,9.),now*1.67+4.,pixel*2.,film,current.yx*1.19).yx;
			float breaking=smoothstep(.36,.94,planet_weather.x)*film;
			float facing=dot(capillary,eye_axis);
			pulse.xy+=capillary*(.34*breaking);
			pulse.z+=max(.0,-facing)*.43*breaking;
			pulse.w+=max(.0,facing)*.68*breaking;
		}
	}
	pulse.zw=min(pulse.zw,vec2(1.));
	return pulse*(.52+.48*planet_weather.x)*(.52+.48*film);
}

vec4 struck_surface(vec2 pos,float now,float pixel,float film,vec2 current,vec2 sight) {
	if(planet_weather.x<=.001 || pixel>=.026)return vec4(.0);
	vec4 pulse=rain_pressure(pos,now,pixel,film,current,sight);
	vec2 ripple=rain_wave_flow(mod(pos,192.),now,pixel,film,current).xy;
	pulse.xy=pulse.xy*(.38+.24*film)+ripple*(.009+.20*film);
	return pulse;
}

// On a downpour the free surface breaks up between the large, tracked
// splashes. Accumulate signed slopes before any reflection or lighting.
vec2 shower_slope(vec2 pos,float now,float pixel,float film,vec2 current){
	if(planet_weather.x<=.001 || pixel>=.026)return vec2(.0);
	vec2 q=mod(pos,192.);
	vec2 wave=rain_wave_flow(q,now,pixel,film,current).xy;
	if(planet_weather.x>.32 && pixel<.012)
		wave+=.92*smoothstep(.32,.9,planet_weather.x)*fine_rain(q,now,pixel,film,current);
	return wave;
}
