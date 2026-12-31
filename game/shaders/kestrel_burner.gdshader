shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Normalized engine coordinates. The existing hull casts through the
// apertures, so enclosure light comes from the injector and reflected sky.
uniform float throttle=.5;
uniform float trim=1.;
uniform float phase=0.;
varying vec3 position;
varying vec3 axis;
void vertex(){
	position=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec2 p=position.xy;
	float r=length(p);
	float z=position.z;
	float a=atan(p.y,p.x+.000001);
	float px=length(fwidth(p));
	float near=1.-smoothstep(.017,.086,px);
	float t=clamp(throttle*trim,0.,1.25);
	float pulse=.97+.03*sin(phase+TIME*17.);
	float cavity=1.-smoothstep(.39,.432,r);
	float throat=exp(-146.*(r-.393)*(r-.393));
	float jet=exp(-19.*r*r);
	float petals=.5+.5*cos(a*24.+.06*sin(phase*5.));
	float gap=smoothstep(.83,.999,petals)*near;
	float jets=.46+.54*smoothstep(.15,.84,petals);
	float fuel=exp(-510.*(r-.313)*(r-.313))*mix(.72,jets,near);
	float bore=1.-smoothstep(.42,.845,r);
	vec3 axis_n=normalize(axis);
	float grazing=1.-abs(dot(normalize(NORMAL),VIEW));
	float sky=.5+.5*dot(axis_n,normalize(vec3(-.34,.81,.29)));
	float machining=sin(390.*z+5.*sin(a*4.))*(1.-smoothstep(.002,.009,px));
	float steel=.068+.10*sky+.115*grazing+.027*machining;
	float edge=smoothstep(.931,1.,r);
	vec3 metal=mix(vec3(.20,.263,.33),vec3(.59,.55,.48),edge);
	metal*=steel*(1.-.6*gap)*(.37+.63*smoothstep(-.45,.0,z));
	metal+=vec3(.061,.037,.021)*smoothstep(.64,.92,r)*(1.-edge)*sky;
	float slot=exp(-980.*(r-.566)*(r-.566))+.49*exp(-1250.*(r-.846)*(r-.846));
	vec3 spill=vec3(.034,.209,.72)*(.32+bore*1.94+slot*2.55)*(1.-.81*gap);
	spill*=.34+.66*clamp(abs(axis_n.z)+.1,0.,1.);
	vec3 core=vec3(.43,.79,1.)*(jet*2.91+throat*.38+fuel*1.19)*cavity;
	core+=vec3(.113,.411,.93)*throat*(.25+.34*jets);
	ALBEDO=metal+(core*(.8+t)+spill*(1.-.77*edge))*t*pulse;
}
