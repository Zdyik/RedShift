// Defaults match Atlas.VIADUCT and Terrain.RIVER_SPEED for spray, soil
// and water. Stay in the stream's curved chart to avoid shearing over time.
uniform float river_x = -11440.;
uniform float river_speed = 1.24;
#include "gorge.gdshaderinc"

// Integrate travel time in the main channel. The derivative sets the
// local rate used by Terrain.current_at, without ever shearing long runs.
float travel_coordinate(float z){
	return z+3.81*(cos(.073*z)-1.)+.44*(cos(.27*z)-1.);
}

vec4 current_ridges(vec2 p,float t,float fade){
	if(abs(p.x-river_x)>788.) return vec4(0.);
	vec2 theta=vec2(.00094,.0031)*p.y;
	float bank=p.x-river_x-dot(sin(theta),vec2(535.,98.));
	float stream=1.-smoothstep(54.,148.,abs(bank));
	if(stream<.001) return vec4(0.);
	float bend=dot(cos(theta),vec2(.5029,.3038));
	float run=travel_coordinate(p.y)-river_speed*t;
	float rate=1.-.27813*sin(.073*p.y)-.1188*sin(.27*p.y);
	// Low, irregular ridges aligned across the current, modulated by a
	// longer patch of converging flow. Wind ripples can cross them.
	vec3 x=vec3(.95,-.76,2.46);
	vec3 z=vec3(1.93,2.74,1.39);
	vec2 patch=sin(vec2(.46*bank+.53*run,.73*bank-.38*run));
	vec3 phase=bank*x+run*z+vec3(.84*patch.x,1.27*patch.y,patch.x-patch.y);
	vec3 amplitude=vec3(.046,.029,.018)*fade*stream*(.73+.43*patch.x+.19*patch.y)/sqrt(rate);
	vec3 h=sin(phase);
	vec3 slope=cos(phase)*(1.+.54*h)*amplitude;
	float dx=dot(x,slope), dz=dot(z,slope);
	return vec4(dot(h+.27*(h*h-.5),amplitude),dx,dz*rate-dx*bend,-river_speed*dz);
}

// Short wind ridges travelling in packets. Include the gradient of both
// the packet and its phase distortion in the normal and vertical speed.
// Output height, both spatial derivatives and upward speed (SI). The signed
// derivative distinguishes the uprush from backwash at the same depth.
vec4 ordinary_waves(vec2 p, float t, float fade) {
	if(fade<=.0) return vec4(0.);
	const vec4 x=vec4(.91,1.52,-.73,2.94);
	const vec4 z=vec4(2.03,2.18,3.36,1.31);
	const vec4 w=vec4(4.67,5.11,5.81,5.62);
	vec2 packet = vec2(dot(p,vec2(.33,.53)),dot(p,vec2(-.39,.14)))+t*vec2(.58,.23);
	vec2 s=sin(packet);
	float wind=.64+.32*s.x+.17*s.y;
	vec4 bend=vec4(.34,-.15,.91,1.55);
	vec4 phase=x*p.x+z*p.y+w*t+bend*s.y;
	vec4 h=sin(phase);
	vec4 a=vec4(.036,.026,.018,.012)*fade;
	float shape=dot(a,h+.24*(h*h-.5));
	vec4 slope=wind*a*cos(phase)*(1.+.48*h);
	vec3 g=vec3(dot(slope,x),dot(slope,z),dot(slope,w));
	g+=vec3(.33,.53,.58)*(.32*shape*cos(packet.x))
		+vec3(-.39,.14,.23)*((.17*shape+dot(slope,bend))*cos(packet.y));
	// The wide lift and the much shorter leading ridges have separate
	// speeds. All are geometric displacements, including at the lens.
	const vec4 kx=vec4(.43,-.65,3.42,-6.91);
	const vec4 kz=vec4(.84,1.18,4.28,3.34);
	const vec4 omega=vec4(3.042,3.635,7.331,8.677);
	vec4 train=kx*p.x+kz*p.y+omega*t;
	vec4 y=sin(train);
	vec4 weight=vec4(.039,.021,.009,.005)*fade;
	vec4 dk=weight*cos(train)*(1.+.60*y);
	g+=vec3(dot(dk,kx),dot(dk,kz),dot(dk,omega));
	return vec4(shape*wind+dot(weight,y+.30*(y*y-.5)),g)+current_ridges(p,t,fade);
}
vec4 inland_waves(vec2 p,float t,float fade){
	vec4 wave=ordinary_waves(p,t,fade);
	if(abs(p.x-RAPID_CENTER.x)<18. && abs(p.y-RAPID_CENTER.y)<27.){
		vec2 q=chute_coord(p);
		float influence=chute_weight(q);
		if(influence>.0) wave.x=mix(wave.x,chute_height(q,t,chute_sample(q)),influence);
	}
	return wave;
}
float lake_fade(float salt,float dist) {
	return (1.-smoothstep(.0,.56,salt))*(1.-smoothstep(24.,48.,dist));
}
