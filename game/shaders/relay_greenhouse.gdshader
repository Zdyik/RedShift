shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float grazing=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	float px=max(.0001,length(fwidth(p)));
	float bar=abs(fract(p.z/1.0355)-.5)*1.0355;
	float strip=(1.-smoothstep(.012,.027+px*.5,bar))*min(1.,.044/px);
	float sheen=hash11(floor(p.z/1.0355+.5));
	float drip=vnoise2(vec2(p.z*22.,p.y*.37));
	ALBEDO=mix(vec3(.037,.149,.153),vec3(.398,.227,.079),strip);
	EMISSION=vec3(.103,.273,.259)*(.56+grazing+.41*sheen)+vec3(.47,.31,.118)*strip;
	ROUGHNESS=.119+.12*drip+.23*strip;
	METALLIC=.79*strip;
	ALPHA=min(1.,.31+.26*sheen+.29*grazing+.71*strip);
}
