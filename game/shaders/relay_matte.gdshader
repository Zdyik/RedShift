// Plain surfaces on the street that still sit in its air: piers, deck tops, the wall behind the shops.
shader_type spatial;
#include "res://shaders/relay_air.gdshaderinc"
uniform vec3 paint : source_color = vec3(.19,.205,.235);
uniform float rough = .4;
uniform float metal = .3;
uniform float axis_y = 3760.;
#include "res://shaders/relay_enamel.gdshaderinc"
varying vec3 side;
varying vec3 p;
void vertex(){ p=VERTEX; side=NORMAL; }
void fragment(){
	vec2 off=vec2(p.x,axis_y-p.y);
	float thick=air_thick(length(VERTEX));
	vec2 m=local_chart(p,side);
	vec2 half_size=vec2(1.35,.75);
	vec2 inset=half_size-abs(mod(m,2.*half_size)-half_size);
	float gap=min(inset.x,inset.y);
	float px=max(.0001,length(fwidth(m)));
	float cut=(1.-smoothstep(.005,.012+px*.53,gap))*min(1.,.017/px);
	float bolt=(1.-smoothstep(.012,.017+px*.53,length(inset-.074)))*min(1.,.024/px);
	vec3 c=paint*(1.-.53*cut-.41*bolt);
	float r=rough;
	sheet_finish(m,1.-thick,1.-smoothstep(.02,.19,gap),VERTEX,c,NORMAL,r);
	ALBEDO=c*(1.-thick);
	ROUGHNESS=r;
	METALLIC=metal*(.74-.45*cut);
	EMISSION=air_tint(3810.-length(off),atan(off.x,off.y)*4000.)*thick;
}
