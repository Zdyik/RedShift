// Lumen trees: leaves that keep the light they were given. Cut out of soft shells, brighter toward the tips.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 inner : source_color = vec3(.01,.10,.12);
uniform vec3 tip : source_color = vec3(.12,.95,.80);
uniform float power = .8;
varying vec3 q;
varying float seed;
void vertex(){
	q=normalize(VERTEX);
	seed=fract(MODEL_MATRIX[3].x*.171+MODEL_MATRIX[3].z*.313);
	VERTEX+=NORMAL*.03*sin(TIME*.9+seed*20.+q.x*6.);
}
void fragment(){
	vec2 g=vec2(atan(q.x,q.z)*5.,q.y*7.)+seed*31.;
	vec3 v=voronoi2(g);
	float leaf=v.y-v.x;
	if(leaf<.10+.10*sin(v.z*40.)) discard;
	float edge=1.-smoothstep(.1,.42,leaf);
	float shade=.45+.55*smoothstep(-1.,1.,q.y);
	ALBEDO=mix(inner,tip*.5,.35*shade);
	ROUGHNESS=.5;
	EMISSION=(tip*(edge*.9+.10)+tip*.35*v.z*step(.8,v.z))*shade*power*(.85+.15*sin(TIME*.8+v.z*30.));
	BACKLIGHT=tip*.2;
}
