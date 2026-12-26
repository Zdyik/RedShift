shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"

void vertex() {
	mat4 card = mat4(INV_VIEW_MATRIX[0],vec4(0.,1.,0.,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX*card;
}

void fragment() {
	float t = TIME * .58;
	float y = 1.-UV.y;
	float swirl = vnoise2(vec2(y*3.-t,t*.56))-.5;
	float x = UV.x-.5+swirl*(.08+.73*y)+.058*sin(y*10.-t*3.);
	float mist = fbm2(vec2(x*6.+17.,y*5.-t*2.),3);
	float density = 1.-smoothstep(.0,.067+y*.33,abs(x));
	float alpha = smoothstep(0.,.13,y)*(1.-smoothstep(.27,.94,y));
	ALBEDO = vec3(.65,.72,.74);
	ALPHA = alpha*density*smoothstep(.26,.74,mist)*.14*(1.-smoothstep(5.,16.,-VERTEX.z));
}
