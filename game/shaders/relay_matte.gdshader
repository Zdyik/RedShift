// Plain surfaces on the street that still sit in its air: piers, deck tops, the wall behind the shops.
shader_type spatial;
#include "res://shaders/relay_air.gdshaderinc"
uniform vec3 paint : source_color = vec3(.19,.205,.235);
uniform float rough = .4;
uniform float metal = .3;
uniform float axis_y = 3760.;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec2 off=vec2(p.x,axis_y-p.y);
	float thick=air_thick(length(VERTEX));
	ALBEDO=paint*(1.-thick);
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=air_tint(3810.-length(off),atan(off.x,off.y)*4000.)*thick;
}
