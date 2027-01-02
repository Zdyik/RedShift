shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 face;
varying flat float seed;
void vertex(){
	local=VERTEX;
	face=NORMAL;
	seed=INSTANCE_CUSTOM.z;
}
void fragment(){
	vec3 normal=normalize(face);
	vec2 p=local_chart(local,normal)+vec2(seed,seed*.39);
	float grit=texture(deposits,p*.73).r;
	float fine=texture(scratches,p*1.51).r;
	float streak=texture(deposits,vec2((local.x+.21*local.z)*1.43,local.y*.193)+seed).r;
	float cavity=smoothstep(.012,.18,COLOR.r);
	float recess=1.-smoothstep(.02,.14,COLOR.r);
	float wash=smoothstep(.22,.61,streak*.76+.51*grit+.13*normal.y);
	float rub=smoothstep(.2,.69,.64*fine+.75*grit+.23*normal.y);
	vec3 alloy=texture(scraped,p*.83).rgb;
	vec3 copper=mix(COLOR.rgb*vec3(.76,.73,.65),vec3(.055,.112,.101)*cavity,wash);
	copper+=vec3(.24,.149,.05)*rub*cavity;
	copper*=vec3(.73)+min(alloy*2.9,vec3(.68));
	float oxide=smoothstep(.192,.53,streak*.49+grit*.63+.15*normal.y);
	copper=mix(copper,copper*vec3(.33,.81,.79)+vec3(.013,.042,.036),oxide*.86);
	ALBEDO=copper*(1.-recess*.77);
	AO=.93-.71*recess;
	AO_LIGHT_AFFECT=.37;
	METALLIC=clamp(.61-.4*wash+.31*rub,.15,.94);
	NORMAL=relief_normal(VERTEX,NORMAL,p,texture(oxide_n,p*.56).rg,.41);
	ROUGHNESS=filtered_roughness(.486+.16*wash+.08*grit-.18*rub,NORMAL);
	SPECULAR=.41*(1.-recess);
}
