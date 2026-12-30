shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D bark_willow_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D bark_willow_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 axis;
varying vec3 tone;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
	tone=COLOR.rgb;
}
void fragment(){
	vec3 w=pow(abs(normalize(axis)),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 wood=texture(bark,p.zy*vec2(.91,.52)).rgb*w.x+
		texture(bark,p.xy*vec2(.91,.52)).rgb*w.z+texture(bark,p.xz*.76).rgb*w.y;
	float l=dot(wood,vec3(.37,.47,.16));
	vec3 c=pow(tone,vec3(2.2));
	float fruit=step(.76,tone.r);
	vec3 warm=wood*vec3(1.18,.98,.89)+vec3(.018,.014,.011);
	c=mix(mix(c*clamp(.45+l*15.,.41,2.56),warm,.56),c,fruit);
	NORMAL=bump_dd(VERTEX,NORMAL,(1.-fruit)*l,.03);
	float soil=(1.-smoothstep(.05,.95,p.y+l*.81))*(1.-fruit);
	float birch=smoothstep(.4,.65,tone.r)*(1.-fruit);
	float scar=smoothstep(.57,.79,vnoise3(p*vec3(4.9,25.,5.2))+.16*l);
	c=mix(c,vec3(.49,.453,.38)*(.48+l*5.4)*(1.-.74*scar),birch*.93);
	float colony=smoothstep(.37,.71,vnoise3(p*4.9)+.25*(wood.g-wood.r)+.12*axis.z);
	c=mix(c,vec3(.094,.115,.041)*(.42+l*7.6),soil*colony*.73);
	ALBEDO=c;
	AO=1.-.38*soil;
	AO_LIGHT_AFFECT=.58;
	ROUGHNESS=.89;
	SPECULAR=.16;
	EMISSION=c*vec3(.049,.062,.078);

	vec2 scan_uv=local_chart(p,axis)*(w.y>.5?vec2(.76):vec2(.91,.52));
	float response=clamp(1.-fruit,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(bark_willow_n,scan_uv).rg,response*.77);
	float micro_r=texture(bark_willow_r,scan_uv).r-0.761;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.*micro_r,NORMAL);
}
