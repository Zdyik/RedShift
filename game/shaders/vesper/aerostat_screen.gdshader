shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/vesper/sky_print.gdshaderinc"

uniform sampler2D reel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float delay=0.;

void fragment() {
	// Two contiguous full-colour films move along the flexible matrix;
	// quantise only subpixel LEDs, never the running time of the print.
	vec2 flow=vec2(UV.x*2.+mod((TIME+delay)/12.,6.),UV.y);
	vec2 dx=dFdx(flow),dy=dFdy(flow);
	vec2 footprint=abs(dx)+abs(dy);
	vec2 local=vec2(fract(flow.x),flow.y);
	vec3 rgb=sky_print(reel,vec2(2.,3.),mod(floor(flow.x),6.),local,dx,dy);
	float pixel=max(.00001,max(footprint.x*16.2,footprint.y*10.3));
	vec2 rim=min(UV,1.-UV)*vec2(32.4,10.3);
	float border=min(rim.x,rim.y);
	float seal=smoothstep(.19-pixel*.4,.24+pixel*.4,border);
	float chrome=1.-smoothstep(.036,.079+pixel*.21,border);
	float trim=exp2(-abs(border-.126)*37.)*(1.-smoothstep(.043,.22,pixel));
	float face=smoothstep(.0,.53,dot(NORMAL,VIEW));
	float column=1.-smoothstep(.0,.05+pixel*.3,min(local.x,1.-local.x)*16.2);
	float mesh=.5+.5*cos(UV.y*TAU*156.);
	float scan=.44*mesh*(1.-smoothstep(.02,.045,pixel));
	float luma=dot(rgb,vec3(.2126,.7152,.0722));
	float gain=(1.84-.79*smoothstep(.23,.82,luma))*(.33+.67*face)*(1.-scan);
	ALBEDO=vec3(.018,.031,.055)*(1.-seal)+vec3(.23,.27,.32)*chrome;
	ROUGHNESS=.33;
	METALLIC=.64*chrome;
	EMISSION=sky_drive(rgb)*gain*seal*(1.-column*.71)+trim*vec3(.62,.82,1.23);
}
