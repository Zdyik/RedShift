shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// UV follows each bracket's bent rim. Fine growth arcs die out before
// they fall below the footprint of a pixel.
void fragment(){
	float rim = vnoise2(UV*vec2(5.,1.3));
	float streak = vnoise2(UV*vec2(29.,3.7));
	float band = UV.y+.041*rim+.016*streak;
	float freq = band*62.+UV2.y*6.4;
	float arc = sin(freq)*(.52+.48*sin(freq*.37))*(1.-smoothstep(.86,3.,fwidth(freq)));
	vec2 q = UV*vec2(107.,89.);
	float pores = (vnoise2(q)-.5)*(1.-smoothstep(.43,1.65,length(fwidth(q))));
	float lip = smoothstep(.926,.985,band)*(.8+.2*streak);
	float underside = smoothstep(.1,.97,UV2.x);
	vec3 cap = mix(COLOR.rgb,vec3(.48,.32,.16),lip*.36);
	cap *= (.68+.55*streak+.23*arc+.44*pores)*vec3(1.,.94+.14*UV2.y,.91+.14*UV2.y);
	ALBEDO = mix(cap,vec3(.24,.154,.087)*(.54+.52*rim+.52*pores),underside);
	NORMAL = bump_dd(VERTEX,NORMAL,.0007*arc+.001*streak+.00039*pores,.49);
	ROUGHNESS = clamp(.79+.08*arc-.19*rim+.21*underside,.49,.95);
	AO = .53+.44*smoothstep(.06,.77,UV.y);
	SPECULAR = .19;
}
