shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D fabric_leather_01_n : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_d : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 tint;
varying vec4 coat;
varying vec3 piece;
varying vec3 axis;
void vertex(){
	tint=pow(COLOR.rgb,vec3(2.2));
	coat=CUSTOM0;
	piece=VERTEX;
	axis=NORMAL;
}
void fragment(){
	float leather=step(.54,coat.x);
	vec2 uv=local_chart(piece,axis)/.41;
	uv.x+=.44;
	float skin=texture(fabric_leather_01_d,uv).g;
	vec2 d=texture(fabric_leather_01_n,uv).rg;
	float r=texture(fabric_leather_01_r,uv).r;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,d,mix(.028,.44,leather));
	float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 ray=reflect(-VIEW,NORMAL);
	float strip=pow(max(0.,1.-abs(ray.y-.46)),10.);
	vec3 col=tint*mix(1.,.57+skin*4.,leather);
	float ambient=clamp(.52+piece.y*.79,.18,.78);
	float lightwell=.53+.39*smoothstep(-.11,.29,piece.y);
	ALBEDO=col*lightwell*(1.-coat.y*.37);
	METALLIC=coat.y;
	ROUGHNESS=filtered_roughness(coat.x+leather*(r-.72)*.37,NORMAL);
	SPECULAR=.24;
	EMISSION=col*(ambient*.48+coat.z*10.)+vec3(.69,.82,.94)*(.031*edge*edge+.073*strip*coat.y);
}
