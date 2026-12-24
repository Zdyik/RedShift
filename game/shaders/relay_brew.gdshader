// Tea under field: a column or a ball of lit liquid with slow convection and bubbles rising through it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.,.45,.12);
uniform float power = 1.;
uniform float bob = 0.;                  // metres of float for balls
varying vec3 q;
void vertex(){
	q=VERTEX;
	float phase=MODEL_MATRIX[3].x*1.7+MODEL_MATRIX[3].z*2.3;
	VERTEX.y+=bob*sin(TIME*1.2+phase);
	VERTEX+=NORMAL*bob*.12*sin(TIME*3.1+q.y*30.+phase);
}
void fragment(){
	float a=atan(q.x,q.z);
	float r=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float n=vnoise2(vec2(a*1.6+sin(q.y*3.-TIME*.7),q.y*2.6-TIME*.42));
	float m=vnoise2(vec2(a*3.-TIME*.2,q.y*7.-TIME*.9));
	vec2 g=vec2(a*3.2,q.y*5.-TIME*(.8+.5*hash11(floor(a*3.2))));
	vec2 id=floor(g);
	float bubble=step(.72,hash12(id))*(1.-smoothstep(.07,.11,length((fract(g)-.5)*vec2(.32,.2))));
	vec3 c=tint*(.30+.75*n*n+.35*m*n)+mix(tint,vec3(1.),.6)*bubble*.8;
	ALBEDO=tint*.12;
	ROUGHNESS=.06;
	SPECULAR=.7;
	EMISSION=(c*(1.-.45*r)+mix(tint,vec3(1.),.35)*pow(r,3.)*.9)*power;
}
