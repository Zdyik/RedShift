// Radiator blades. Coolant arrives at the root glowing and fades as it gives up its heat toward the tip.
// UV.y is 0 at the root and 1 at the tip. UV.x is metres across the blade, UV2.x its half width there.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/orbital_surface.gdshaderinc"
uniform float heat = 1.;
void fragment(){
	float t=UV.y;
	float w=max(fwidth(UV.x),.001);
	float tube=mix(1.-smoothstep(.13,.13+w/11.,abs(fract(UV.x/11.)-.5)),.3,smoothstep(3.,9.,w));
	float rung=fwidth(t)*400.;
	float bay=mix(1.-smoothstep(.8,.8+rung,abs(fract(t*4.)-.5)*400./4.),0.,smoothstep(2.,8.,rung));
	float edge=1.-smoothstep(.0,1.8+w,UV2.x-abs(UV.x)-1.5);
	float slug=pow(fract(t*1.3-TIME*.10+floor(UV.x/11.)*.37),6.);       // coolant moving outward in each tube
	float hot=pow(clamp(1.-t,0.,1.),2.4);
	vec3 c=mix(vec3(.42,.02,.62),vec3(1.,.06,.26),smoothstep(.02,.30,hot));
	c=mix(c,vec3(1.,.52,.22),smoothstep(.42,1.,hot));
	vec2 m=vec2(UV.x,t*400.);
	vec2 sheet=m/vec2(42.,63.);
	vec3 foil=texture(yard_heat,sheet).rgb;
	vec3 plumbing=texture(yard_orbital,m/vec2(71.,128.)).rgb;
	float batch=hash12(floor(m/vec2(33.,100.)));
	float braces=max(edge,bay);
	float conduit=max(braces,step(.87,batch)*.88);
	vec3 oxide=mix(foil,plumbing,conduit);
	ALBEDO=oxide*mix(.53,.94,batch)*(.52+.43*conduit+.24*tube);
	METALLIC=.68;
	ROUGHNESS=.36+.19*batch+.053*braces;
	NORMAL=bump_dd(VERTEX,NORMAL,.31*braces+.18*tube+oxide.g*.44,.67);
	EMISSION=c*heat*(1.-braces)*(.46+.47*batch)*(hot*(.21+2.*tube)+tube*slug*(1.-t)*.83);
}
