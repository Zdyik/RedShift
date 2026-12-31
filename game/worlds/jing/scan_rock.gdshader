shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/rock_weather.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform float gain = 1.;
uniform bool grounded = false;
varying vec3 local;
varying vec3 wall_n;
varying float foot;

void vertex() {
	// Ignore the rebased world origin. Outcrops share the strike of the main
	// wall while field stones vary by their stable scale and rotation.
	vec3 seed = grounded ? MODEL_MATRIX[0].xyz*13.7 : INSTANCE_CUSTOM.xyz;
	local = mat3(MODEL_MATRIX)*VERTEX+seed;
	wall_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// Fitted terrain plane in metres. The back of a stone on a hillside
	// meets soil higher up than its exposed face downhill.
	vec3 offset = mat3(MODEL_MATRIX)*VERTEX;
	float base = offset.y+dot(offset.xz,INSTANCE_CUSTOM.xy)+INSTANCE_CUSTOM.z;
	foot = grounded ? 1.-smoothstep(.031,.38,base) : 0.;
}

void fragment() {
	vec3 bed, grain;
	float h, ao, r;
	vec3 n = normalize(wall_n);
	float soil = foot*(.73+.41*vnoise3(local*3.1));
	rock_weather(local,n,length(VERTEX),0.,soil,grounded ? 1. : 0.,bed,grain,h,ao,r);
	vec3 scan = texture(stone,UV).rgb*gain;
	vec2 mat = texture(arm,UV).rg;
	// Retain the original scan's pores, cavities and vein changes, but
	// subdue the abrupt colour boundary where a slab enters the parent rock.
	float grey = dot(scan,vec3(.29,.56,.15));
	scan = mix(vec3(grey),scan,grounded ? .66 : .38);
	vec3 mineral = mix(bed,scan,grounded ? .62 : .29);
	mineral *= mix(.62,1.26,smoothstep(.009,.24,grey));
	vec3 lichen = vec3(.049,.068,.028)*(.8+grey*4.);
	float damp = smoothstep(.57,.83,.5*soil+.56*vnoise3(local*2.1)+.21*n.y);
	float seat = smoothstep(.67,1.08,soil+.16*(1.-mat.r));
	vec3 dust = mix(vec3(.146,.089,.037),vec3(.048,.052,.016),damp)*(.26+grey*3.86);
	ALBEDO = mix(mix(mineral,lichen,damp*.52),dust,seat*.58)*(1.-.14*soil);
	AO = ao*mix(.32,1.,mat.r);
	AO_LIGHT_AFFECT = .42;
	ROUGHNESS = clamp(mix(r,mat.g,.43)-soil*.09,.44,.98);
	SPECULAR = .27;
	vec2 fine = texture(pores,UV).rg*2.-1.;
	vec3 scan_n = TANGENT*fine.x+BINORMAL*fine.y;
	vec3 grit = mat3(VIEW_MATRIX)*(grain-n*dot(grain,n));
	vec3 combined = NORMAL + scan_n*.88 + grit*(grounded ? .53 : .72);
	NORMAL = bump_dd(VERTEX,normalize(combined),h,.68);
	if(finish_detail && length(VERTEX)<32.){
		float weight=(1.-smoothstep(9.,32.,length(VERTEX)))*(1.-.76*seat);
		rock_grain(VERTEX,local,n,weight,damp,NORMAL,ROUGHNESS);
	}
	vec3 world = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	if (grounded && abs(world.y)<.59 && length(VERTEX)<58.) {
		vec3 water = dampness(world.y-level_at(world.xz,0.),1.-mat.r*.63+grain.x,1.32);
		ALBEDO *= 1.-.37*water.x-.24*water.y-.11*water.z;
		ROUGHNESS = mix(ROUGHNESS,.12+.17*mat.g,.55*water.x+.45*water.y);
		SPECULAR += .07*water.x;
	}
}
