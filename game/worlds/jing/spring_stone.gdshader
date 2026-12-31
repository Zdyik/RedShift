shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "spring_domain.gdshaderinc"
#include "bank_film.gdshaderinc"
instance uniform vec2 outward = vec2(0.,1.);
uniform sampler2D albedo_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D pore_map : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D arm_map : filter_linear_mipmap;
varying vec3 reach;
void vertex() {
	// Custom data is the bed-relative location of this individual scan.
	// Scale and rotation include the actual 3D surface of each stone.
	vec3 world_offset=mat3(MODEL_MATRIX)*VERTEX;
	reach=vec3(dot(world_offset.xz,vec2(outward.y,-outward.x)),world_offset.y,
		dot(world_offset.xz,outward))+INSTANCE_CUSTOM.xyz;
}
void fragment() {
	vec3 patina = texture(albedo_map,UV).rgb;
	vec2 arm = texture(arm_map,UV).rg;
	float grain = vnoise3(reach*9.8);
	vec2 p=site_to_chart(reach.xz);
	vec4 flow=section(p);
	// The obstacle interior is dry in the flow map. Reconstruct the
	// spray reaching the exposed face from nearby moving parcels.
	vec4 air=entrainment(p);
	vec2 side=vec2(p.x>0.?-.17:.17,-.078);
	vec4 lee=section(p+side);
	vec4 churn=entrainment(p+side);
	float splash=max(air.r+.91*air.g,churn.r+churn.g);
	float river=smoothstep(.0,.063,max(flow.w,lee.w));
	float mist=clamp(.21+splash+.31*river,.0,1.);
	float level=spur_height(p+side,lee,churn,TIME);
	float mean=mix(.102-.012*p.y,level,smoothstep(.004,.064,lee.w));
	float wetline=mix(mean,spur_height(p,flow,air,TIME),smoothstep(.002,.04,flow.w));
	float above = reach.y-wetline;
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 axis=vec3(outward.y,.0,-outward.x);
	vec3 face=vec3(dot(n,axis),n.y,dot(n.xz,outward));
	float saturation,coat;
	vec4 bead=rivulets(reach,normalize(face),above,mist,.56*length(fwidth(reach)),saturation,coat);
	saturation=max(saturation,1.-smoothstep(.014,.211,above+.093*(arm.r-grain)));
	coat=max(coat,1.-smoothstep(.0,.085,above));
	vec3 dry = patina*vec3(.84,.9,.78);
	ALBEDO = dry*(1.-.29*saturation-.21*coat-.16*bead.w+1.67*max(.0,-bead.y));
	AO = arm.r;
	AO_LIGHT_AFFECT = .31;
	vec3 cap=axis*bead.x+vec3(outward.x*bead.z,bead.y,outward.y*bead.z);
	vec2 fine=texture(pore_map,UV).xy*2.-1.;
	vec3 detail=TANGENT*fine.x+BINORMAL*fine.y;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*cap*1.51+detail*mix(.95,.13,coat));
	ROUGHNESS = mix(max(.46,arm.g),.059+.071*arm.g,.62*coat+.38*saturation);
	SPECULAR = .24+.17*coat;
	CLEARCOAT = max(.48*saturation,.91*coat);
	CLEARCOAT_ROUGHNESS = .13;
}
