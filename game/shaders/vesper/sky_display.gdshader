shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/vesper/sky_print.gdshaderinc"

uniform sampler2D reel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float broadcast = 0.;
uniform int framing = 0;
instance uniform vec4 cabinet = vec4(24.,36.,0.,0.);
instance uniform float radius = 0.;

void vertex(){
	if(radius>0.){
		float angle=VERTEX.x/radius;
		NORMAL=vec3(sin(angle),0.,cos(angle));
		TANGENT=vec3(NORMAL.z,0.,-NORMAL.x);
		VERTEX.xz=radius*(NORMAL.xz-vec2(0.,1.));
	}
}

float noise_at(vec2 p){
	vec3 p3=fract(p.xyx*vec3(.1031,.103,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}

#include "res://shaders/vesper/sky_media.gdshaderinc"

void fragment(){
	vec2 span=cabinet.xy;
	vec2 grid=span.x>span.y?vec2(2.,3.):vec2(3.,2.);
	vec2 metres=UV*span;
	vec2 dx=dFdx(UV);
	vec2 dy=dFdy(UV);
	vec2 px=max(vec2(.0001),span*(abs(dx)+abs(dy)));
	float footprint=max(px.x,px.y);
	vec2 pitch=vec2(.05);
	vec2 dp=metres/pitch;
	vec2 local=fract(dp)-.5;
	float near_led=1.-smoothstep(.012,.044,footprint);
	vec2 film=UV-pitch*local*near_led/span;

	float split=step(2.55,span.x/span.y);
	float right=split*step(.5,film.x);
	vec2 repeats=vec2(1.+split,1.);
	film=film*repeats-vec2(right,0.);
	vec3 image=sky_frame(film,grid,dx*repeats,dy*repeats,cabinet.z+right);
	// Separate frame rake, glass, cabinet joints and the physical diode array.
	// Suppress high frequencies before they can alias at street distances.
	vec2 tile=metres/1.5;
	vec2 margin=(.5-abs(fract(tile)-.5))*1.5;
	vec2 gaps=1.-smoothstep(vec2(.012)-px*.53,vec2(.012)+px*.53,margin);
	float joints=1.-.69*max(gaps.x,gaps.y)*(1.-smoothstep(.04,.31,footprint));
	float module=noise_at(floor(tile)+cabinet.w);
	float driver=mix(.928,1.047,module)-.13*step(.989,module);
	driver=mix(driver,.984,smoothstep(.43,1.7,footprint));
	float d=length(local*vec2(.93,1.06));
	float aa=max(.012,footprint*10.);
	float diode=1.-smoothstep(.355-aa,.355+aa,d);
	float fill=mix(1.,.24+1.93*diode,near_led);
	float rain=texture(grime,metres*vec2(.103,.034)).r;
	float soil=texture(grime,metres*vec2(.066,.203)+.3).r;
	float dirt=clamp((rain-.57)*.87+(soil-.43)*.5,.0,.65);
	float glass=clamp(dot(NORMAL,VIEW),.0,1.);
	float falloff=smoothstep(.01,.47,glass);
	float rim=min(min(UV.x,1.-UV.x)*span.x,min(UV.y,1.-UV.y)*span.y);
	float seal=smoothstep(.01,.106,rim+footprint*.32);
	float white=dot(image,vec3(.2126,.7152,.0722));
	float gain=(2.24-.91*smoothstep(.25,.95,white))*mix(.38,1.,falloff)*joints*fill*driver*seal*(1.-dirt*.32);
	ALBEDO=vec3(.003,.004,.007)*(1.+dirt);
	ROUGHNESS=.24+dirt*.5;
	SPECULAR=.12;
	EMISSION=sky_drive(image)*gain+vec3(.007,.012,.022)*(.12+pow(1.-glass,3.));
}
