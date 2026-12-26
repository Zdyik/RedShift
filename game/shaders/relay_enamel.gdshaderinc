#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D rusty_metal_sheet_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rusty_metal_sheet_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rusty_metal_sheet_r : repeat_enable, filter_linear_mipmap;
// Coated sheets stay intact away from joints. The exposed edge follows
// the colour and roughness of the scan, not a uniform rust tint.
void sheet_finish(vec2 metres, float coverage, float joint, vec3 pos, inout vec3 c, inout vec3 n, inout float roughness) {
	vec2 uv=metres*vec2(.385,-.385);
	vec3 scan=texture(rusty_metal_sheet_d,uv).rgb;
	float rough_delta=texture(rusty_metal_sheet_r,uv).r-.819;
	float stain=joint*smoothstep(.008,.105,scan.r-scan.g);
	c*=mix(1.,clamp(.48+3.3*scan.g,.56,1.32),coverage);
	c=mix(c,scan*vec3(.89,.5,.35),stain*coverage*.83);
	n=relief_normal(pos,n,uv,texture(rusty_metal_sheet_n,uv).rg,coverage*(2.15+stain));
	roughness=filtered_roughness(mix(roughness,clamp(roughness*.76+.238+rough_delta+stain*.25,.32,.91),coverage),n);
}
