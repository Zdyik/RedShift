// The evening show: a whale of light that swims the length of the canyon. Model space, nose toward +x, 64 m.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float power = 1.;
uniform float fade = 1.;
varying vec3 q;
varying vec3 nn;
void vertex(){
	q=VERTEX;
	nn=NORMAL;
	// One slow stroke travels tailward and grows toward the flukes.
	float s=(32.-VERTEX.x)/64.;
	float w=TIME*.85;
	float amp=.5+6.2*s*s;
	VERTEX.y+=sin(w-s*3.4)*amp;
	float fin=smoothstep(4.6,15.,abs(VERTEX.z))*smoothstep(-16.,-4.,VERTEX.x);
	VERTEX.y+=sin(w*.9+.8)*fin*5.;
	VERTEX.x-=cos(w-s*3.4)*s*1.2;
}
void fragment(){
	float s=(32.-q.x)/64.;
	float rim=pow(clamp(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.),1.7);
	vec3 a=vec3(.06,.62,1.);
	vec3 b=vec3(1.,.10,.62);
	vec3 tint=mix(a,b,smoothstep(.15,1.,s+.10*sin(q.y*.5+TIME*.4)));
	// Pleats under the jaw, a lattice of points over the back, and light that runs nose to tail.
	float under=smoothstep(.2,-.5,normalize(nn).y);
	float pw=max(fwidth(q.z*1.15),.001);
	float pleat=(1.-smoothstep(.05,.05+pw,abs(fract(q.z*1.15)-.5)))*under*smoothstep(.62,.30,s)*min(1.,.12/pw+.15);
	vec2 g=vec2(q.x*.62,atan(q.z,q.y)*5.2);
	vec2 cell=floor(g);
	vec2 f=fract(g)-.5+(hash22(cell)-.5)*.5;
	float lod=max(fwidth(g.x),fwidth(g.y));
	float star=(1.-smoothstep(.06,.10+lod,length(f)))*min(1.,.16/lod+.1)*(.4+.6*hash12(cell))*(.6+.4*sin(TIME*2.+hash12(cell)*40.));
	float fin=smoothstep(5.6,7.,abs(q.z));
	star*=1.-fin;
	float vane=fin*(1.-smoothstep(.04,.04+fwidth(q.z*.7),abs(fract(q.z*.7)-.5)))*.5;
	float run=pow(fract(s*1.2-TIME*.16),9.)+.6*pow(fract(s*2.1-TIME*.11+.4),14.);
	float scan=.86+.14*sin(SCREEN_UV.y*900.);
	float cloud=vnoise2(vec2(q.x*.22+TIME*.2,q.y*.4+q.z*.3));
	vec3 c=tint*(.012+.045*cloud+rim*mix(.95,.42,fin)+pleat*.34+vane)+mix(tint,vec3(1.),.35)*star*.62+mix(tint,vec3(1.),.2)*run*(.10+.8*rim);
	float eye_d=length(vec3(q.x-19.2,q.y+1.2,abs(q.z)-3.75));
	c+=vec3(1.)*(1.-smoothstep(.30,.42,eye_d))*1.6+tint*exp(-eye_d*1.6)*.8;
	ALBEDO=c*power*fade*scan*(FRONT_FACING?1.:.30);
}
