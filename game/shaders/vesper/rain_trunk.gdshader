shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 weights=pow(abs(normalize(axis)),vec3(5.));
	weights/=max(dot(weights,vec3(1.)),.001);
	vec2 u=p.zy*vec2(.96,.68);
	vec2 v=p.xy*vec2(.96,.68);
	vec3 tex=weights.x*texture(bark,u).rgb+weights.z*texture(bark,v).rgb+weights.y*texture(bark,p.xz*.87).rgb;
	vec2 chart=local_chart(p,axis)*vec2(.96,.68);
	float ridge=texture(bark_r,chart).r;
	float pine=1.-smoothstep(.71,.79,COLOR.r);
	float moss=1.-smoothstep(.05,.93,p.y+.66*tex.g);
	vec3 pigment=mix(vec3(.92,.73,.53),vec3(2.,2.,1.91),smoothstep(.31,.59,COLOR.r));
	vec3 wood=(tex*1.71+vec3(.029,.022,.016))*pigment;
	wood=mix(wood,wood*vec3(.48,.96,.33),moss);
	ALBEDO=mix(pow(COLOR.rgb,vec3(2.2)),wood,pine);
	AO=1.-.54*moss;
	AO_LIGHT_AFFECT=.51;
	float detail=1.-smoothstep(.025,.11,length(fwidth(chart)));
	NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(bark_n,chart).rg,.83*detail*pine);
	ROUGHNESS=filtered_roughness(clamp(.49+.67*(ridge-.71)+.11*moss,.29,.72),NORMAL);
	EMISSION=ALBEDO*vec3(.055,.087,.099);
}
