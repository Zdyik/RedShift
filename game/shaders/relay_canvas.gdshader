// Dyed cotton and ballistic nylon. The weave fades when a pixel spans a thread.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 dye : source_color = vec3(.22);
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float pixel=max(.00001,length(fwidth(p)));
	float close=1.-smoothstep(.00085,.0035,pixel);
	vec2 q=vec2(p.x+p.z*.78,p.y);
	float warp=sin(2220.*q.x+6.*sin(p.y*13.))*sin(2160.*q.y);
	float folds=vnoise3(p*vec3(21.,42.,19.));
	float nap=.8+.32*folds+.13*warp*close;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=dye*nap+vec3(.025,.031,.034)*rim;
	ROUGHNESS=.73+.11*folds;
	SPECULAR=.21;
	NORMAL=bump_dd(VERTEX,NORMAL,folds*.0017+warp*close*.000057,1.);
}
