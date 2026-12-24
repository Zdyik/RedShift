shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 light_dir;
varying vec3 pos;
void vertex(){
	pos = mat3(MODEL_MATRIX)*VERTEX;
}
void fragment(){
	float r = length(UV-.5)*4.54;
	float t = (r-1.24)/.9;
	float band = fbm2(vec2(t*62.,5.),5)*.72+.28*vnoise2(vec2(t*13.,7.));
	float shadow = smoothstep(.91,1.13,length(pos-min(dot(pos,light_dir),0.)*light_dir)/1.69);
	float a = smoothstep(0.,.14,t)*(1.-smoothstep(.87,1.,t));
	a *= 1.-.95*smoothstep(.49,.51,t)*(1.-smoothstep(.54,.55,t));
	a *= 1.-.81*smoothstep(.71,.72,t)*(1.-smoothstep(.74,.75,t));
	ALBEDO = mix(vec3(.18,.24,.34),vec3(1.,.86,.69),band)*(.11+shadow*.81);
	ALPHA = clamp(a*(band+.19),0.,1.);
}
