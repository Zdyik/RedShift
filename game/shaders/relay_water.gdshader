// Still and running water. UV.x runs bank to bank, UV.y downstream in metres.
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
uniform float flow = .5;
uniform vec3 deep : source_color = vec3(.053,.126,.112);
uniform vec3 shallow : source_color = vec3(.27,.34,.29);
uniform float lit = 0.;                  // lamps under the surface
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float width=2.4+.9*sin(UV.y*.031+1.)+.5*sin(UV.y*.083);
	float side=(1.-abs(UV.x*2.-1.))*width;
	float edge_noise=vnoise2(p.xz*3.2);
	float bank=1.-smoothstep(.07,1.28,side+.22*(edge_noise-.5));
	float run=TIME*flow;
	vec2 u=vec2(UV.y-run,UV.x*5.);
	float n1=vnoise2(u*vec2(1.67,1.09));
	float n2=vnoise2(u*vec2(4.21,2.87)+vec2(-run*.34,n1));
	float close=1.-smoothstep(.016,.135,length(fwidth(p.xz)));
	float waves=vnoise2(u*vec2(9.5,5.1)+vec2(run*.17,n2*.62));
	float rings=sin(n1*9.+n2*5.+u.y*16.+run*2.5);
	float h=.31*n1+.2*n2+close*((waves-.5)*.091+.018*rings);
	NORMAL=bump_dd(VERTEX,NORMAL,h,.035+.017*bank);
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	vec3 reflection=precinct(ray,1.32+1.87*(1.-close));
	// The bed stays fixed in station space while the caustics drift.
	float gravel=vnoise2(p.xz*13.5)*.63+.37*edge_noise;
	vec3 bed=mix(deep,shallow*(.29+gravel),bank*.76+.069);
	float foam=smoothstep(.57,.76,n2*.64+n1*.36)*bank*bank*close;
	float shade=smoothstep(.08,.58,side+edge_noise*.16);
	ALBEDO=mix(bed*(.48+.52*shade),vec3(.36,.49,.45),foam*.52);
	ROUGHNESS=.085+foam*.24+(1.-close)*.097;
	SPECULAR=.34;
	float caustic=1.-smoothstep(.0,.092,abs(n1-n2+.15*rings));
	// A low sun catches short wave crests at a grazing angle.
	float fleck=smoothstep(.49,.79,n2)*smoothstep(.57,.82,waves)*close;
	reflection+=vec3(1.,.766,.48)*fleck*2.1;
	vec3 body=vec3(.004,.022,.026)*(.84+.34*n1)*(1.-bank);
	EMISSION=(body+bed*caustic*lit*.65*close+reflection*(.069+.76*fresnel))*(.39+.61*shade);
}
