// Still and running water. UV.x runs bank to bank, UV.y downstream in metres.
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform float flow = .5;
uniform vec3 deep : source_color = vec3(.045,.115,.120);
uniform vec3 shallow : source_color = vec3(.27,.34,.29);
uniform float lit = 0.;                  // lamps under the surface
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec2 u=vec2(UV.x*3.,UV.y*.55-TIME*flow);
	float n1=vnoise2(u*2.1);
	float n2=vnoise2(u*5.7+vec2(TIME*.21,3.));
	float n3=vnoise2(p.xz*2.7+vec2(TIME*.33,-TIME*.27));
	float h=n1*.5+n2*.3+n3*.35;
	float close=1.-smoothstep(.05,.25,length(fwidth(u)));
	float ripples=vnoise2(u*vec2(14.,26.)+vec2(.6*TIME,.7*TIME));
	NORMAL=bump_dd(VERTEX,NORMAL,h+close*(ripples-.5)*.083,.035);
	float side=1.-abs(UV.x*2.-1.);
	float bank=smoothstep(.34,.0,side);
	float stones=vnoise2(vec2(UV.x*9.,UV.y*2.3))*.6+.4*vnoise2(vec2(UV.x*21.,UV.y*6.1));
	vec3 bed=mix(deep,shallow*(.6+.7*stones),bank*.8+.12);
	float foam=smoothstep(.66,.80,n2*.6+n1*.4+bank*.16)*min(1.,flow*1.4);
	ALBEDO=mix(bed,vec3(.62,.68,.66),foam*.45);
	ROUGHNESS=mix(.055,.4,foam);
	METALLIC=0.;
	SPECULAR=.62;
	float caustic=pow(clamp(1.-abs(n1-n2)*4.2,0.,1.),12.);
	EMISSION=bed*caustic*.46+vec3(.012,.044,.047)*(1.-bank)*(.78+.5*n1)+vec3(1.,.72,.42)*lit*.035*caustic*side;
}
