// Initial horizontal velocity in metres per second (cross, down-channel).
// All three populations sample the same surveyed lip, even in a side view.
// The low-frequency lobes depend on release time, never on current height.
vec2 spill_velocity(float tongue, float phase, float departure, vec4 flow){
	float rib=sin(tongue*5.7+phase+.32*sin(departure*2.47));
	float family=sin(tongue*3.25+.23*phase+rib*.57);
	float packet=sin(3.11*departure+phase+2.42*tongue+.54*family);
	float fan=.32*family+.21*rib+tongue*(.71+.18*sin(phase));
	fan+=.145*packet+.073*sin(7.11*departure+tongue*5.74+phase);
	float roll=clamp(flow.y,-.33,.33)+fan;
	float run=lip_speed(flow.z)+.26*family+.16*rib+.145*packet;
	return vec2(roll,max(1.42,run));
}
float spill_edge(float x, float phase){
	return .071*sin(8.7*x+phase)+.036*sin(18.2*x);
}
