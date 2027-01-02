// Reconstruct the same drop at its three stages: incoming streak, ballistic
// spray, expanding waves. No extra depth camera or per-drop CPU raycasts.
// Like three.js' WebGPU rain example (MIT), the impact has a fixed world
// pivot and its own age, independent of the next falling particle.
// https://threejs.org/examples/webgpu_compute_particles_rain.html
const float RAIN_GRID = 1.5; // primary events per metre along each axis

#include "res://shaders/drop_timing.gdshaderinc"

// Periodic in 192 m, so a Vesper rebase changes neither phase nor pivot.
// XY is the offset *within* a cell, Z is seconds since contact (negative
// in flight), W controls both speed and the energy of the outgoing train.
vec4 rain_event(vec2 cell, float now, bool in_air) {
	vec2 key = mod(cell, 192.*RAIN_GRID);
	vec2 seed = hash22(key + vec2(36.,71.));
	float rate = .91 + .37*seed.x;
	float cycle = now*rate + seed.y;
	float tick = floor(cycle);
	float age = fract(cycle)/rate;
	if(in_air && age>.212) {
		tick += 1.;
		age -= 1./rate;
	}
	vec3 impact = hash33(vec3(key, tick));
	return vec4(.075 + .85*impact.xy, age, .43 + .57*impact.z);
}

// A compact, signed slope instead of a bright ring. Advect both packets,
// widening their support as they disperse. The support is measured from
// the original impact, so the grid stays invisible even in fast currents.
vec3 rain_packet(vec2 grid, vec2 cell, float now, float pixels, float tail_weight, vec2 current) {
	vec4 hit = rain_event(cell, now, false);
	float t = hit.z;
	vec2 offset = ((grid-cell)-hit.xy)/RAIN_GRID;
	float r2 = dot(offset,offset);
	if(t>=.765 || r2>=.38*.38) return vec3(0.);
	offset -= current*t;
	float d = length(offset);
#ifdef VARIABLE_RAIN_EVENTS
	// In a squall a new crest crosses shorter waves. Vary the phase
	// around its circumference, keeping both the source and support.
	float steep=smoothstep(.36,.96,planet_weather.x)*smoothstep(.027,.166,t);
	d+=steep*.0056*sin(dot(offset,vec2(74.,-63.))+hit.z*13.+hit.w*26.)
		*sin(dot(offset,vec2(51.,94.))-hit.z*8.);
#endif
	float distance_m = t*(.359 + .083*hit.w);
	float crest = d - .011 - distance_m;
	if(crest>.072 || d<.65*distance_m-.078) return vec3(0.);
	float tail = d - .007 - .72*distance_m;
	float front = sin((156.-24.*t)*crest)*(1.-smoothstep(.0,.047+.048*t,abs(crest+.014)));
	float backwash = sin(235.*tail)*(1.-smoothstep(.0,.046,abs(tail+.012)));
	float envelope = hit.w*(1.-smoothstep(.305*.305,.38*.38,r2))*(1.-smoothstep(.035,.765,t));
#ifdef VARIABLE_RAIN_EVENTS
	envelope *= rain_event_weight(hit);
	// A thin film damps the later crests. Keep the short trough at the
	// impact but avoid coherent perfect rings following all large drops.
	float dispersed = smoothstep(.026,.39,t);
	envelope *= 1.-dispersed*(.49-.26*hit.w);
	envelope *= 1.-smoothstep(.009,.026,pixels);
#endif
	float train = front + .41*tail_weight*backwash;
	float crown = (1.-smoothstep(.002,.009+pixels,abs(d-.006-t*.22)))
			*(1.-smoothstep(.012,.092,t));
	return vec3(offset/max(d,.004)*train, crown)*envelope;
}

// At a cell centre the nearest omitted drop is (.5+.075)/1.5 = .383 m
// away. A continuous .38 m support therefore needs only four candidates.
// Add gradients before evaluating lighting so opposing faces cancel.
vec3 rain_wave_flow(vec2 pos, float now, float pixels, float film, vec2 current) {
	if(pixels>=.036) return vec3(0.);
	vec2 grid = pos*RAIN_GRID;
	vec2 corner = floor(grid+.5);
	float tail = film*(1.-smoothstep(.005,.015,pixels));
	vec3 sum = vec3(0.);
	for(int i=0;i<4;i++){
		vec2 cell = corner-vec2(float(i%2),float(i/2));
		sum += rain_packet(grid,cell,now,pixels,tail,current);
	}
	return sum*(1.-smoothstep(.009,.036,pixels));
}

#ifdef VARIABLE_RAIN_EVENTS
// 34 cells per square metre. Both the fragment slope and the airborne
// spray need the exact same contact coordinates, age and strength.
const mat2 RAIN_BASIS=mat2(vec2(5.,3.),vec2(-3.,5.));
vec4 fine_event(vec2 cell,float now){
	vec2 key=mod(cell,192.);
	vec2 bursts=hash22(key+vec2(103.,19.));
	float rate=2.6+1.42*bursts.x;
	float cycle=now*rate+bursts.y;
	float age=fract(cycle)/rate;
	if(age>=.236)return vec4(.5,.5,age,0.);
	vec3 seed=hash33(vec3(key,floor(cycle)));
	return vec4(.5+.79*(seed.xy-.5),age,seed.z);
}
// A wider range of landing sites breaks up the regular array of jolts.
// Fade only the part of a small wave reaching an untested neighbour.
float cell_window(vec2 grid){
	vec2 margin=.5-abs(fract(grid)-.5);
	return smoothstep(.0,.097,min(margin.x,margin.y));
}
float fine_weight(float seed){
	return smoothstep(.0,.068,shower_density()-.932*fract(seed*13.7));
}
#endif

// Each burst dies before its cell edge, so only one candidate is needed.
vec2 fine_rain(vec2 pos,float now,float pixels,float film,vec2 current) {
#ifdef VARIABLE_RAIN_EVENTS
	if(pixels>=.012 || planet_weather.x<=.001)return vec2(0.);
	vec2 impact_grid=RAIN_BASIS*mod(pos,192.);
	vec4 hit=fine_event(floor(impact_grid),now);
	float age=hit.z;
	if(age>=.236)return vec2(0.);
	float active_drop=fine_weight(hit.w);
	vec2 radial=fract(impact_grid)-hit.xy;
	float r2=dot(radial,radial);
	if(r2>=.1444 || active_drop<=.0)return vec2(0.);
	vec2 delta=transpose(RAIN_BASIS)*radial/34.;
	// Carry the ripple slightly downwind without moving its initial pivot.
	delta-=age*(current*.29+planet_wind.xy*.0017);
	float d=length(delta);
	float crest=d-.003-age*(.216+.089*hit.w);
	float width=.011+.048*age;
	float lobe=sin(crest*(320.-317.*age))*(1.-smoothstep(.0,width,abs(crest+.004)));
	float dent=(1.-smoothstep(.0,.047,age))*(1.-smoothstep(.002,.009,abs(crest)));
	float amplitude=active_drop*(.46+.54*hit.w)*(.43+.57*film);
	amplitude*=1.-smoothstep(.027,.236,age);
	amplitude*=1.-smoothstep(.003,.012,pixels);
	amplitude*=cell_window(impact_grid)*(1.-smoothstep(.079,.1444,r2));
	return delta/max(.0025,d)*(lobe+.86*dent)*amplitude;
#else
	return rain_wave_flow(pos.yx*2.+vec2(19.,7.),now*1.82+12.,pixels*2.,film,current.yx*(2./1.82)).yx;
#endif
}

vec3 rain_wave(vec2 pos, float now, float pixels, float film) {
	return rain_wave_flow(pos,now,pixels,film,vec2(0.));
}
