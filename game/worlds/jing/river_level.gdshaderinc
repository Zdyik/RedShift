// The same displacements drive the mesh and the stain on the object.
// Atlas metres, even on a moving or instanced mesh after an origin shift.
#include "res://shaders/water_field.gdshaderinc"
uniform vec4 river_grid; // render origin xy, snapped atlas centre zw

float surface_swell(vec2 p,out vec2 slope) {
	// A second harmonic steepens short windward faces while retaining
	// broad rounded troughs. dh is the derivative of the same elevation
	// seen by the hull, the waterline and the underwater camera.
	vec3 kx=vec3(.87,-.39,2.37);
	vec3 kz=vec3(.45,1.37,-1.84);
	vec3 phase=p.x*kx+p.y*kz-TIME*vec3(3.1,3.74,5.42);
	vec3 a=vec3(.034,.021,.011);
	vec3 y=sin(phase);
	vec3 dh=a*cos(phase)*(1.+.45*y);
	slope=-vec2(dot(kx,dh),dot(kz,dh));
	return dot(y+.225*(y*y-.5),a);
}

float wave_train(float r,float width,float strength,vec2 dir,inout vec2 tilt) {
	float u = r/width;
	float envelope = strength*exp(-.86*u*u);
	float shape = cos(3.48*u);
	tilt += dir*envelope/width*(1.72*u*shape+3.48*sin(3.48*u));
	return envelope*shape;
}
// Alternate releases from the two sides of the downstream point. Each
// compact core travels slower than the trunk flow. Its influence dies
// before the longitudinal coordinate wraps, including the derivatives.
vec4 shed_eddy(float aft,float lane,float side) {
	float downstream = mod(aft-TIME*1.18+1.48*side+2.96,5.92)-2.96;
	float drift = 1.12+.19*sin(aft*.68+side*TIME*.81);
	vec2 d = vec2(downstream*.78,lane-side*drift);
	float r2 = dot(d,d);
	float vortex_edge = 1.-smoothstep(.4,3.47,r2);
	float core = exp(-2.64*r2)*vortex_edge;
	vec2 orbit = side*vec2(-d.y,d.x)*(1.54*vortex_edge/(1.+r2));
	return vec4(orbit,core,vortex_edge);
}

float wake_span(float aft) {
	return smoothstep(-2.34,.45,aft)*(1.-smoothstep(7.,18.,aft));
}

// Available head at 1.45 m/s is about 11 cm. The upstream ridge is
// stationary. Wavelets and bubbles peel off downstream along its crest.
float pier_shape(vec2 q,inout vec2 tilt,out vec2 white) {
	white = vec2(0.);
	if (q.x< -13. || q.x>27. || abs(q.y)>42.) return 0.;
	float lateral = q.y-(q.y<0. ? -1. : 1.)*(abs(q.y)<24.5 ? 13.5 : 35.5);
	if (abs(lateral)>5.) return 0.;
	float feed = abs(q.y)<24.5 ? 1. : .54;
	if (q.x>6.5) {
		float aft = q.x-8.84;
		float span = wake_span(aft)*feed;
		vec4 whirl = shed_eddy(aft,lateral,1.)+shed_eddy(aft,lateral,-1.);
		float r = abs(lateral)-1.48+.36*aft;
		float surge = sin(aft*3.41-TIME*4.9+sign(lateral));
		float join = r+.15*surge-.38*whirl.x;
		vec2 direction = normalize(vec2(.36,sign(lateral)));
		float h = wave_train(join,.79,span*(.078+.027*surge),direction,tilt);
		float ripple = sin(4.47*aft+2.27*lateral-5.7*TIME);
		float seam = exp(-2.1*abs(join));
		white = span*(vec2(.51,.62)*seam+vec2(.33,.28)*(whirl.w-whirl.z));
		tilt += span*(vec2(.13,.06)*ripple*whirl.w-.14*whirl.xy*whirl.z);
		return h-span*(.055*whirl.z+.024*whirl.w*cos(4.47*aft+2.27*lateral-5.7*TIME));
	}
	if (q.x>-.5) return 0.;
	vec2 edge = vec2(q.x+8.84,abs(lateral));
	vec2 n = normalize(vec2(-1.5,2.34));
	float face = dot(edge,n);
	float run = dot(edge,vec2(n.y,-n.x));
	float sep = max(face,edge.y-1.5);
	vec2 direction = (sep>face ? vec2(0.,1.) : n)*vec2(1.,sign(lateral));
	float beat = sin(run*4.16-TIME*6.87+.83*sin(run*1.62-TIME*2.41));
	float envelope = smoothstep(-1.36,-.16,run)*(1.-smoothstep(1.6,7.,run))*feed;
	float hold = envelope*exp(-max(0.,sep)*3.22)*(.103+.019*beat);
	tilt += 2.73*direction*hold;
	float phase = sep-.386-.118*max(0.,run)-beat*.071;
	float h = wave_train(phase,.71,.086*envelope,direction,tilt);
	h += wave_train(phase-.99-.13*beat,.68,.032*envelope,direction,tilt);
	float crest = exp(-2.51*abs(phase))*(.85+.15*beat);
	white = vec2(.82,.71)*envelope*(crest+.28*exp(-4.2*abs(sep)));
	return hold+h;
}

float level_at(vec2 render_xz,float additional) {
	vec2 p = render_xz+river_grid.xy;
	vec2 r = abs(p-river_grid.zw);
	float fade = 1.-smoothstep(16.,23.,max(r.x,r.y));
	vec2 slope;
	return fade*(surface_swell(p,slope)+additional)+wake_height(p);
}

// Red: darkening of porous surfaces above the saturated line.
// Green: connected liquid film. Blue: thin shadow where it grips the wall.
vec3 dampness(float above,float cavities,float spread) {
	float a = clamp(cavities,0.,1.);
	float seep = (.061+.154*a)*spread;
	float soaked = 1.-smoothstep(.011,seep,above);
	float film = 1.-smoothstep(.002,.025+.026*a,above);
	float seat = 1.-smoothstep(.001,.024,abs(above));
	return vec3(soaked,film,seat);
}
