shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 p=vec2(atan(pos.x,3760.-pos.y)*3570.,pos.z-430.);
	vec2 slab=vec2(3.18,1.59);
	float width=max(length(fwidth(p)),.0001);
	float line=abs(mod(p.y+6.36,12.72)-6.36);
	float metal=(1.-smoothstep(.012,.022+width,abs(line-.15)))*.048/(.048+width);
	vec3 shade=mix(vec3(.092,.108,.121),vec3(.143,.147,.149),smoothstep(.14,.16+width,line));
	Mineral m=stone_face(p,slab,shade,.51);
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	NORMAL=bump_dd(VERTEX,NORMAL,m.relief,1.);
	ALBEDO=mix(m.base,vec3(.652,.441,.241),metal);
	ROUGHNESS=m.polish;
	METALLIC=mix(m.metal,.82,metal);
	EMISSION=m.base*.035+skylight(reflected,3.13)*(.025+.129*fres);

	vec2 scan_uv=p*.31;
	float response=clamp(1.-metal,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(concrete_floor_d,scan_uv).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.7,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(concrete_floor_n,scan_uv).rg,response*.43);
	float micro_r=texture(concrete_floor_r,scan_uv).r-0.834;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.6*micro_r,NORMAL);
}
