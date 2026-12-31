shader_type spatial;
#include "res://shaders/relay_readout.gdshaderinc"

// A matte antiglare cover in front of the illuminated graphic. Keep the
// map independent of the metal case's sharp response to street lighting.
void fragment(){
	vec2 q=UV*4.;
	vec2 face=fract(q);
	float ndv=clamp(dot(NORMAL,VIEW),.0,1.);
	vec3 route=relay_readout(floor(q),face,dFdx(q),dFdy(q),ndv,.17);
	vec2 edge=min(face,1.-face)*vec2(1.128,.536);
	float seal=1.-smoothstep(.001,.013,min(edge.x,edge.y));
	float rim=pow(1.-ndv,4.);
	ALBEDO=vec3(.004,.007,.011)+.011*route;
	METALLIC=.0;
	ROUGHNESS=.54+.18*seal;
	SPECULAR=.067+.075*rim;
	EMISSION=route*(1.33-.34*rim)*(1.-.47*seal);
}
