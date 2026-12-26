shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 plan;

void vertex(){
	plan = VERTEX.xz * 68.;
}

void fragment(){
	vec2 p = plan + vec2(0., 10.);
	float r = length(p);
	float a = atan(p.x, p.y + .00001);
	float px = max(.001, length(fwidth(plan)) * .6);
	float patina = texture(weather,plan*.42).r;
	float soot = fbm2(plan*1.33,4);
	float wet = smoothstep(.44,.62,vnoise2(plan*.46)*.73+soot*.28+patina*.21);
	vec2 tiles = plan*vec2(1.87,3.34)+.093*(soot-.5);
	tiles.x += floor(tiles.y)*.5;
	vec2 edge = min(fract(tiles),1.-fract(tiles));
	float seam = smoothstep(.006,.042+px, min(edge.x,edge.y*.58));
	float border = min(abs(r-10.83),abs(r-9.82));
	float trim = min(abs(abs(p.x)-7.),abs(abs(p.x)-7.56));
	float brass = 1.-smoothstep(.049,.068+px, min(border,min(abs(r-1.8),trim)));
	float ticks = (1.-smoothstep(.032,.05+px,abs(sin(30.*a))*.34)) * step(10.,r)*step(r,10.61);
	float needle = abs(sin(a*4.))*r*1.8+r;
	float star = 1.-smoothstep(7.99,8.11+px,needle);
	float inner = step(needle,8.65)*step(8.1,needle);
	brass = max(brass,max(ticks,inner));
	vec3 limestone = mix(vec3(.047,.044,.041),vec3(.17,.15,.138),hash12(floor(tiles)));
	limestone *= mix(.37,1.,seam);
	limestone *= mix(1.,1.46,step(10.,r)*step(r,10.72));
	limestone *= mix(1.,.81,step(r,9.82));
	limestone = mix(limestone,vec3(.23,.171,.083)*(.66+.41*sign(sin(a*8.))),star*.73);
	limestone *= (.44+patina*2.38)*(1.-wet*.46)*(.41+1.03*soot);
	vec3 copper = vec3(.39,.244,.114)*(.39+patina*1.78);
	// Broken edges on the inlay and an oxide seam where it meets wet stone.
	float pit = texture(weather, plan*2.9).g;
	float verdigris = smoothstep(.17,.44,patina+.75*pit)*wet;
	copper = mix(copper,vec3(.042,.098,.086),verdigris*.77);
	brass *= 1.-.67*smoothstep(.21,.39,pit);
	ALBEDO = mix(limestone,copper,brass);
	float relief = (.008*seam+.006*patina+.005*soot)*(1.-smoothstep(.015,.12,px))*(1.-wet*.84);
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.94);
	vec2 relief_xy = texture(grain,plan*.59).rg*2.-1.;
	float proximity = 1.-smoothstep(.012,.07,px);
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(relief_xy.x,0.,relief_xy.y,0.)).xyz*
		proximity*mix(.39,.029,wet)*(1.-.6*brass));
	ROUGHNESS = mix(.64,.132,max(wet,brass))+.087*pit+.13*verdigris*brass;
	METALLIC = brass*.65;
}
