shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cut : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 axis;
varying flat float part;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
	part=round(CUSTOM0.w*32.);
}
void fragment(){
	vec3 a=abs(axis);
	vec2 st=a.y>.55?p.xz:(a.x>a.z?p.zy:p.xy);
	vec2 tile=st*.67;
	vec3 stone=texture(slate,tile).rgb;
	vec3 mud=texture(silt,st*.43+vec2(.19,.7)).rgb;
	float moss=smoothstep(.044,.182,stone.g+.44*mud.g);
	float wet=1.-smoothstep(.302,.369,p.y-.115*(mud.r-.16));
	if(part==5.){
		float radial=length(p.xz);
		float angle=atan(p.x,p.z+.00001);
		float pixel=length(fwidth(p));
		float mortar=abs(fract(angle*12./TAU+.5)-.5)*.49;
		float ring=abs(fract((p.y+.027)/.24+.5)-.5)*.24;
		float gap=min(mortar,p.y<.901?ring:1.);
		float join=(1.-smoothstep(.002,.008+pixel,gap))*(1.-smoothstep(.004,.022,pixel));
		float inner=1.-smoothstep(.73,.84,radial);
		float tide=inner*(1.-smoothstep(.666,.83,p.y-.129*mud.r));
		float streak=(.77+.32*moss)*(.72+.28*sin(5.*angle)*mud.r);
		ALBEDO=(.26+1.32*stone)*COLOR.rgb*streak*(1.-.69*join)*(1.-.71*tide);
		ALBEDO=mix(ALBEDO,vec3(.046,.053,.019),tide*moss*.46);
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(cut,tile).rg,.66);
		ROUGHNESS=.73-.26*tide;
		AO=1.-.71*inner*(1.-smoothstep(.49,1.04,p.y));
	}else if(part==1.){
		vec2 low=st*.123;
		float pool=smoothstep(.043,.161,texture(slate,low).r);
		ALBEDO=mix(mud*vec3(.74,.81,.57),stone*vec3(.84,.8,.59),.32+.5*pool);
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(grit,st*.56).rg,.76);
		ROUGHNESS=.91;
	}else{
		float lum=dot(stone,vec3(.28,.58,.14));
		vec3 pigment=(.12+1.8*lum)*COLOR.rgb;
		if(part==4.)pigment=stone*vec3(.85,.86,.65);
		pigment=mix(pigment,vec3(.071,.092,.039),wet*moss*.86);
		ALBEDO=pigment*(1.-.51*wet);
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(cut,tile).rg,.65);
		ROUGHNESS=clamp(.64+.27*lum-.26*wet,.35,.89);
	}
}
