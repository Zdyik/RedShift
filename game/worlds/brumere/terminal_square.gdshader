shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "setts.gdshaderinc"
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 plan;
varying vec2 absolute_plan;
uniform vec2 origin;

void vertex(){
	plan = VERTEX.xz * 68.;
	absolute_plan = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
}

void fragment(){
	vec2 p = plan + vec2(0., 10.);
	float r = length(p);
	float a = atan(p.x, p.y + .00001);
	float px = max(.001, length(fwidth(plan)) * .6);
	float patina = texture(weather,plan*.42).r;
	float soot = fbm2(plan*1.33,4);
	float grit = texture(aggregate,plan*.467).r;
	float silt = texture(scour,plan*.116).r;
	float basin = vnoise2(plan*.46)*.46+vnoise2(plan*.135)*.34+soot*.29+patina*.14-.083;
	float close = 1.-smoothstep(5.,14.,-VERTEX.z);
	Paving scan = cobbles(plan,mat3(INV_VIEW_MATRIX)*VIEW,4.45,close,basin,soot);
	float shelter = 1.-smoothstep(.13,1.36,min(abs(abs(plan.x)-12.5),abs(abs(plan.x)-31.)));
	drift_leaves(scan,plan,shelter,1.-smoothstep(6.,24.,-VERTEX.z));
	float wet = scan.water;
	float border = min(abs(r-10.83),abs(r-9.82));
	float trim = min(abs(abs(p.x)-7.),abs(abs(p.x)-7.56));
	float brass = 1.-smoothstep(.049,.068+px, min(border,min(abs(r-1.8),trim)));
	float ticks = (1.-smoothstep(.032,.05+px,abs(sin(30.*a))*.34)) * step(10.,r)*step(r,10.61);
	float needle = abs(sin(a*4.))*r*1.8+r;
	float star = 1.-smoothstep(7.99,8.11+px,needle);
	float inner = step(needle,8.65)*step(8.1,needle);
	brass = max(brass,max(ticks,inner));
	vec3 limestone = scan.colour*clamp(.74+grit*1.75+silt*1.42,.65,1.31);
	limestone *= mix(1.,1.46,step(10.,r)*step(r,10.72));
	limestone *= mix(1.,.81,step(r,9.82));
	limestone = mix(limestone,vec3(.23,.171,.083)*(.66+.41*sign(sin(a*8.))),star*.73);
	limestone *= (.65+patina*1.78)*(.65+.78*soot);
	vec3 copper = vec3(.39,.244,.114)*(.39+patina*1.78);
	// Broken edges on the inlay and an oxide seam where it meets wet stone.
	float pit = texture(weather, plan*2.9).g;
	float verdigris = smoothstep(.17,.44,patina+.75*pit)*wet;
	copper = mix(copper,vec3(.042,.098,.086),verdigris*.77);
	brass *= 1.-.67*smoothstep(.21,.39,pit);
	ALBEDO = mix(limestone,copper,brass);
	float relief = .0024*brass+.001*patina+.002*soot+.002*grit;
	relief *= (1.-smoothstep(.015,.12,px))*(1.-wet*.95);
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.94);
	vec2 relief_xy = texture(grain,plan*.59).rg*2.-1.;
	float proximity = 1.-smoothstep(.012,.07,px);
	vec2 slope = scan.slope*(1.-.74*brass)+relief_xy*proximity*(.091-.086*wet);
	if(parallax && close>0.) slope += disturbance(plan,TIME)*wet*close;
	slope -= wake_slope(absolute_plan)*wet*close;
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
	ROUGHNESS = mix(scan.rough,.236+.13*verdigris,brass)+.097*pit;
	AO = mix(scan.ao,1.,brass);
	AO_LIGHT_AFFECT = .48;
	METALLIC = brass*.65;
}
