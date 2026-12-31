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
	float distance_m = t*(.359 + .083*hit.w);
	float crest = d - .011 - distance_m;
	if(crest>.072 || d<.65*distance_m-.078) return vec3(0.);
	float tail = d - .007 - .72*distance_m;
	float front = sin((156.-24.*t)*crest)*(1.-smoothstep(.0,.047+.048*t,abs(crest+.014)));
	float backwash = sin(235.*tail)*(1.-smoothstep(.0,.046,abs(tail+.012)));
	float envelope = hit.w*(1.-smoothstep(.305*.305,.38*.38,r2))*(1.-smoothstep(.035,.765,t));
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

// A second, independent shower. Swap the axes of position, current AND
// gradient. Two complete repeats divide the 192 m streaming period.
vec2 fine_rain(vec2 pos,float now,float pixels,float film,vec2 current) {
	return rain_wave_flow(pos.yx*2.+vec2(19.,7.),now*1.82+12.,pixels*2.,film,current.yx*(2./1.82)).yx;
}

vec3 rain_wave(vec2 pos, float now, float pixels, float film) {
	return rain_wave_flow(pos,now,pixels,film,vec2(0.));
}
