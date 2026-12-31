// Single building used beyond the last streamed storey group.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_skyline.gdshaderinc"
varying flat vec2 span;
varying flat vec3 code;
varying flat float side;
varying vec2 metres;

void vertex(){
	bool lateral=abs(NORMAL.x)>.5;
	float width=length(lateral?MODEL_MATRIX[2].xyz:MODEL_MATRIX[0].xyz);
	float height=floor(INSTANCE_CUSTOM.w/64.)*3.8;
	span=vec2(width,height);
	code=vec3(mod(INSTANCE_CUSTOM.w,8.)-1.,mod(floor(INSTANCE_CUSTOM.w/8.),8.),NORMAL.x+2.*NORMAL.z);
	side=1.-abs(NORMAL.y);
	metres=(vec2(lateral?VERTEX.z:VERTEX.x,VERTEX.y)+.5)*span;
}
void fragment(){
	vec3 base=vec3(.065,.072,.079);
	vec3 glow=base*.09;
	float gloss=.72;
	float spec=.18;
	if(side>.5)skyline_wall(metres,span,fwidth(metres),code.x,code.y,code.z,base,glow,gloss,spec);
	float trans=terrace_transmission(length(VERTEX));
	ALBEDO=base*trans;
	EMISSION=glow*trans+terrace_scatter(trans);
	ROUGHNESS=gloss;
	SPECULAR=spec*trans;
	METALLIC=.004;
}
