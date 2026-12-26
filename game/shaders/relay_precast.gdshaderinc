#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_r : repeat_enable, filter_linear_mipmap;
// Continuous projection across adjacent units. Window openings and
// denser skirting keep their own finish.
void precast(vec2 metres, float coverage, vec3 pos, inout vec3 c, inout vec3 n, inout float roughness) {
	vec2 uv=metres*vec2(.44,-.44);
	float sand=texture(concrete_d,uv).g-.149;
	float tooth=texture(concrete_r,uv).r-.51;
	c*=1.+clamp(2.39*sand,-.36,.35)*coverage;
	n=relief_normal(pos,n,uv,texture(concrete_n,uv).rg,1.47*coverage);
	roughness=filtered_roughness(mix(roughness,clamp(.446+.44*roughness+tooth*1.44,.5,.94),coverage),n);
}
