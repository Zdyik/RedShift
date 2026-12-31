// Float on the same carrier and displaced water surface as Cedar Rise.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/channel_surface.gdshaderinc"
varying vec2 leaf;
void vertex(){
	vec2 turn=INSTANCE_CUSTOM.zw;
	vec2 course=INSTANCE_CUSTOM.xy+mat2(vec2(turn.x,-turn.y),vec2(turn.y,turn.x))*VERTEX.xz*length(MODEL_MATRIX[0].xyz);
	vec3 gravity;
	vec3 point=deck_position(course.x,course.y,3760.,.16,gravity);
	vec3 carrier=swell(course-vec2(.84*TIME,0.),TIME);
	VERTEX.y+=1.16*carrier.x+1.32*wake_height(point.xz)-.009;
	leaf=VERTEX.xz;
}
void fragment(){
	float r=length(leaf);
	float rib=abs(sin(8.*atan(leaf.y,leaf.x+.0001)+r*3.));
	float vein=1.-smoothstep(.03,.12+fwidth(r)*51.,rib);
	float pad=float(COLOR.g>COLOR.r);
	ALBEDO=pow(COLOR.rgb,vec3(2.2))*(1.+pad*(.23*vein-.22*smoothstep(.117,.176,r)));
	ROUGHNESS=.34-.19*pad*smoothstep(.115,.17,r);
	SPECULAR=.39;
}
