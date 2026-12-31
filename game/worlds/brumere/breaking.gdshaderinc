// Bulk wave height and upward impulse in the first metre of the surf.
// Use the time derivative of swell_height before its distance fade.
// The second harmonic sharpens only the upstroke of a breaking crest.
vec2 breaker_state(vec4 phase,float salt){
	vec4 s=sin(phase);
	float h=dot(AMPLITUDE,s+.29*(s*s-.5));
	float climb=dot(AMPLITUDE*OMEGA,cos(phase)*(1.+.58*s));
	float steep=dot(vec4(.07,.19,.34,.40),s);
	float strike=smoothstep(.026,.46,climb+.74*h+.12*steep);
	return vec2(h*mix(.083,1.,salt),strike*smoothstep(.32,.77,salt));
}

// Evaluate the wake along the incoming flow. The main lobe represents a
// recent collapse. Entrained bubbles travel on after the leading edge.
float spent_surf(vec4 phase,vec2 velocity){
	vec4 rate=OMEGA+velocity.x*KX+velocity.y*KZ;
	vec4 a=sin(phase-rate*.34);
	vec4 b=sin(phase-rate*.87);
	vec4 weight=vec4(.28,.28,.25,.19);
	return smoothstep(-.27,.48,dot(weight,a+.46*b));
}
