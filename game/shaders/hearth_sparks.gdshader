shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/air_field.gdshaderinc"
uniform vec3 span;
uniform float phase;
uniform bool enclosed;
uniform vec3 burn;
varying float glow;
float hash(float i){return fract(sin(i*71.314)*614.19);}
void vertex(){
	float id=float(INSTANCE_ID)+phase;
	float t=burn.x*(.32+.55*hash(id+13.))+hash(id);
	float life=fract(t);
	float seed=id+floor(t)*1.739;
	float angle=hash(seed+1.)*6.2832;
	float radius=.14+.19*hash(seed+3.);
	float h=life*(1.85-.54*life)*(.54+.66*hash(seed+4.));
	vec2 flow=air_wind(MODEL_MATRIX[3].xz,TIME-.17,0.).xy;
	vec2 path=radius*vec2(cos(angle),sin(angle))+.24*flow*h*h;
	path+=.053*vec2(sin(8.*h+id),cos(9.*h+id));
	vec3 centre=vec3(path.x,h,path.y)*span;
	vec3 pos=(MODELVIEW_MATRIX*vec4(centre,1.)).xyz;
	float streak=.009+.021*hash(seed+22.);
	pos.xy+=vec2(VERTEX.x*.006+VERTEX.y*.005*sin(h*8.+seed),VERTEX.y*streak);
	POSITION=PROJECTION_MATRIX*vec4(pos,1.);
	glow=smoothstep(.05,.19,life)*(1.-smoothstep(.39,.94,life))*step(.48,hash(seed+17.))*(.72+.28*sin(48.*life+id));
}
void fragment(){
	float intensity=1.-smoothstep(.0,.51,length(UV-.5));
	ALBEDO=mix(vec3(2.4,.11,.0),vec3(9.,2.4,.19),glow);
	ALPHA=intensity*glow;
}
