shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
// Separate print runs stay in a single MultiMesh. Only sample the selected
// plate. Explicit gradients keep the mip level stable across atlas boundaries.
uniform sampler2D sheet0 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet1 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet3 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet4 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet5 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet6 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet7 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stain : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int edition;
varying flat float seed;

void vertex(){
	edition = int(round(COLOR.a * 32.));
	seed = INSTANCE_CUSTOM.z;
}

vec3 print_ink(int page, vec2 p, vec2 dx, vec2 dy){
	if (page == 0) return textureGrad(sheet0,p,dx,dy).rgb;
	if (page == 1) return textureGrad(sheet1,p,dx,dy).rgb;
	if (page == 2) return textureGrad(sheet2,p,dx,dy).rgb;
	if (page == 3) return textureGrad(sheet3,p,dx,dy).rgb;
	if (page == 4) return textureGrad(sheet4,p,dx,dy).rgb;
	if (page == 5) return textureGrad(sheet5,p,dx,dy).rgb;
	if (page == 6) return textureGrad(sheet6,p,dx,dy).rgb;
	return textureGrad(sheet7,p,dx,dy).rgb;
}

void fragment(){
	vec2 span = vec2(1./3.,1.);
	vec2 dx = dFdx(UV)*span;
	vec2 dy = dFdy(UV)*span;
	vec2 guard = clamp(fwidth(UV)*.65, vec2(.019,.006),vec2(.11));
	vec2 q = clamp(UV,guard,1.-guard);
	vec2 plate = (q+vec2(float(edition%3),0.))*span;
	vec3 ink = print_ink(edition/3,plate,dx,dy);
	vec2 at = UV*vec2(1.07,2.)+vec2(seed,seed*.36);
	float tide = texture(stain,at*vec2(1.37,.5)).r;
	float rain = smoothstep(.52,.99,UV.y+.21*tide+.045*sin(31.*at.x));
	float density = 1.-smoothstep(.06,.42,dot(ink,vec3(.25,.65,.1)));
	// The damp lower edge of the pasted sheet lifts between tacks.
	// Pull the ink back where the exposed paper fibres have frayed.
	vec2 pulp = texture(paper,at*1.86).rg;
	float scuff = smoothstep(.10,.26,length(pulp-.5));
	float loss = density*scuff*(.065+.23*rain);
	float crease = texture(stain,at*vec2(1.8,.23)+seed).r;
	float warp = .0019*rain*crease-.000078*density;
	ALBEDO = mix(ink,vec3(.48,.316,.169),loss)*(.94-.14*rain-.09*tide);
	vec3 n = bump_dd(VERTEX,NORMAL,warp,1.);
	NORMAL = relief_normal(VERTEX,n,at,pulp,.24-.09*rain-.046*density);
	ROUGHNESS = filtered_roughness(clamp(.87-.13*density-.32*rain+.08*tide,.34,.94),NORMAL);
}
