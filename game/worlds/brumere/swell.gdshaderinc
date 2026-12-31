// Dispersion, crossed wave trains and crest sharpening, following Finch,
// GPU Gems ch. 1. Frequencies use sqrt(g * |k|). The surface, its normal
// and the wash on exposed ground share phases across world rebases.
uniform vec2 jetty;
uniform vec2 tide;
const vec4 KX = vec4(.154,.366,-.572,.734);
const vec4 KZ = vec4(.259,.562,.873,1.535);
const vec4 OMEGA = vec4(1.72,2.565,3.20,4.086);
const vec4 AMPLITUDE = vec4(.148,.109,.063,.041);
vec4 swell_phase(vec2 q, float t){
	vec2 group = sin(vec2(dot(q,vec2(.057,.086)),dot(q,vec2(-.12,.059)))+vec2(.31,.19)*t);
	return q.x*KX+q.y*KZ+OMEGA*t+vec4(group,group.yx)*vec4(.61,1.12,1.52,2.05);
}
float swell_height(vec2 q,float t,float distance_m,float salt){
	vec4 scale = 1.-smoothstep(vec4(28.,24.,20.,17.),vec4(40.,33.,29.,25.),vec4(distance_m));
	vec4 wave = sin(swell_phase(q,t));
	return dot(wave+.29*(wave*wave-.5),AMPLITUDE*scale)*mix(.083,1.,salt);
}

// Coordinates of the closest row of 850 mm piles, including the gallery.
vec2 pile_offset(vec2 q){
	float post=clamp(round(q.y*.125),0.,16.);
	float x=mix(4.64,14.8,step(11.5,post));
	return q-vec2(q.x<0.?-x:x,8.*post);
}

// Upstroke of the sharpened surface. A high but falling wave cannot
// energise a second jet. Suppress positive velocities in deep troughs.
float impact_pressure(vec4 phase){
	vec4 s=sin(phase);
	float h=dot(AMPLITUDE,s+.29*(s*s-.5));
	float up=dot(AMPLITUDE*OMEGA,cos(phase)*(1.+.58*s));
	return smoothstep(-.185,.102,h)*smoothstep(.046,.745,up+.47*h);
}

// Travel from the stagnation point to either shoulder, then back out
// across the water at ~2 m/s. Sample the *incident* wave on the cylinder
// even at the leading edge of a reflected packet. x = head, y = return.
vec2 pile_impulse(vec2 centre,vec2 dir,float d,float t){
	vec2 axis=-tide/max(.01,length(tide));
	float bow=dot(dir,axis);
	float delay=.205*(1.-bow)+.49*d;
	vec4 incident=swell_phase(centre+.425*mix(axis,dir,.41),t-delay);
	float force=.12+.88*smoothstep(-.75,.92,bow);
	return vec2(impact_pressure(incident),impact_pressure(incident-OMEGA*.31))*force;
}

// Opaque metal, water mesh, camera crossing and spray share this head.
float pile_runup(vec2 q,float t){
	if(abs(q.x)>17. || abs(q.y-64.)>66.) return .0;
	vec2 r=pile_offset(q);
	float d=length(r)-.425;
	if(d>1.52) return .0;
	d=max(.0,d);
	vec2 dir=r/max(.01,length(r));
	vec2 pulse=pile_impulse(q-r,dir,d,t);
	float lift=(.012+.139*pulse.x+.054*pulse.y)*exp(-8.3*d);
	float rebound=(.052*pulse.x-.037*pulse.y)*exp(-1.38*d);
	// Dense fragments fall in a curved strip beyond the collar. Send
	// a shorter packet away from that strip on both sides. Its clock
	// starts at the delayed crest on each shoulder, never on calm water.
	vec2 axis=-tide/max(.01,length(tide));
	float bow=dot(dir,axis);
	float lateral=dot(dir,vec2(axis.y,-axis.x));
	float rim=.354+.175*abs(lateral)+.087*lateral;
	float travel=abs(d-rim);
	float stamp=t-.45-.225*(1.-bow)-travel*.73;
	vec4 source=swell_phase(q-r+axis*.425,stamp);
	float landing=impact_pressure(source);
	float outwave=(landing-.88*impact_pressure(source-OMEGA*.155))
		*(.014+.023*abs(lateral))*smoothstep(-.81,.45,bow)*exp(-1.8*travel);
	return (lift+rebound+outwave)*(1.-smoothstep(1.06,1.52,d));
}
