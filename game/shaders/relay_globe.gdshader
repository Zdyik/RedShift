// A planet drawn in light: graticule, dotted land, a bright limb. Both faces show, the far one dimmer.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 sea : source_color = vec3(.12,.55,1.);
uniform vec3 land : source_color = vec3(.35,1.,.85);
uniform float power = 1.;
varying vec3 d;
void vertex(){ d=normalize(VERTEX); }
void fragment(){
	float lon=atan(d.x,d.z)+TIME*.06;
	float lat=asin(clamp(d.y,-1.,1.));
	vec3 r=vec3(sin(lon)*cos(lat),d.y,cos(lon)*cos(lat));
	float w=max(fwidth(lat),.0008);
	float gx=abs(fract(lon/.2618+.5)-.5)*.2618*cos(lat);
	float gy=abs(fract(lat/.2618+.5)-.5)*.2618;
	float grid=(1.-smoothstep(.0014,.0014+w,min(gx,gy)))*.5;
	float ground=smoothstep(.50,.53,fbm3(r*2.1+4.,4));
	vec2 dots=vec2(lon*cos(floor(lat*46.)/46.),lat)*46.;
	float dot_=1.-smoothstep(.22,.22+w*46.,length(fract(dots)-.5));
	float limb=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),2.6);
	float scan=.8+.2*sin(d.y*210.-TIME*4.);
	float sweep=pow(fract(lon/6.2832+TIME*.05),14.);
	vec3 c=sea*(grid*.8+.02+limb*.95)+land*ground*(dot_*.62+.03)+sea*sweep*.35;
	ALBEDO=c*power*scan*(FRONT_FACING?1.:.28);
}
