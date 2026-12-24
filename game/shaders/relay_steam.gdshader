// Steam from a pan, a vent or a waterfall: one upright card that always faces you, torn by noise as it rises.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(.62,.66,.74);
uniform float power = .34;
uniform float rise = .32;
varying flat vec2 mine;
void vertex(){
	mine=INSTANCE_CUSTOM.xy;
	vec3 at=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	vec3 up=normalize(MODEL_MATRIX[1].xyz);
	vec3 to=CAMERA_POSITION_WORLD-at;
	vec3 side=normalize(cross(up,to-up*dot(to,up)));
	float size=length(MODEL_MATRIX[1].xyz);
	vec3 p=at+(side*VERTEX.x*(.6+.7*(1.-UV.y))+up*VERTEX.y)*size;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	vec2 q=vec2(UV.x-.5,1.-UV.y);
	float t=TIME*rise+mine.x*17.;
	vec2 n=vec2(q.x*2.2+.35*sin(q.y*3.-t*2.+mine.x*9.)*q.y,q.y*1.5-t*2.2);
	float body=fbm2(n*2.3+mine.x*31.,4);
	float edge=smoothstep(.5,.12,abs(q.x))*smoothstep(0.,.10,q.y)*smoothstep(1.,.45,q.y);
	float a=smoothstep(.36,.78,body)*edge;
	float near=smoothstep(.4,2.2,-VERTEX.z);
	ALBEDO=tint*(.55+.5*body);
	ALPHA=clamp(a*power*mine.y*near*2.,0.,.75);
}
