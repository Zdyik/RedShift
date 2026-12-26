shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 bed;
uniform vec2 origin;
varying float lateral;
void vertex(){
	bed = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
	lateral = abs(VERTEX.z*8.52);
}
void fragment(){
	float far = smoothstep(11.,39.,-VERTEX.z);
	vec3 facet = voronoi2(bed*17.3);
	float rough = texture(grit,bed*.71).r;
	float lip = smoothstep(0.,.19,facet.y-facet.x);
	float slab = (.32+.87*facet.z)*(.4+lip*.6);
	float oil = 1.-smoothstep(.06,.59,abs(lateral-2.4));
	float ridge = (slab+rough*1.52)*(1.-far);
	vec3 rock = mix(vec3(.057,.063,.069),vec3(.21,.156,.122),vnoise2(bed*.7));
	ALBEDO = rock*(.66+rough*2.23)*mix(slab,.74,far)*(1.-oil*.58);
	vec2 chips = texture(stone,bed*.71).rg*2.-1.;
	vec3 chip_normal = (VIEW_MATRIX*vec4(chips.x,0.,chips.y,0.)).xyz;
	NORMAL = normalize(bump_dd(VERTEX,NORMAL,ridge,.019)+chip_normal*(.38-.31*far));
	ROUGHNESS = .78-.32*oil-.18*rough;
}
