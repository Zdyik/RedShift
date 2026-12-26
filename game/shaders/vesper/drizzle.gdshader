shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform bool courtyard;
// A camera-following volume, sampled in world coordinates so rain stays
// anchored while turning or walking. Each instance is one slanted streak.
void vertex(){
	float i = float(INSTANCE_ID);
	vec3 s = hash33(vec3(i,51.,311.))*vec3(32.,20.,32.);
	vec3 span = vec3(32.,20.,32.);
	float rate = 8.+s.x*.16;
	vec3 drift = vec3(.087,-1.,.036);
	vec3 p = mod(s+TIME*rate*drift-CAMERA_POSITION_WORLD,span)-span*.5;
	float dist = length(p);
	float cover = min(abs(mod(p.x+CAMERA_POSITION_WORLD.x+96.,192.)-96.),abs(mod(p.z+CAMERA_POSITION_WORLD.z+96.,192.)-96.));
	vec3 axis = normalize(cross(drift,p));
	vec3 rel = drift*VERTEX.y*(.14+s.z*.007)+axis*VERTEX.x*(.004+.0015*dist);
	VERTEX = (VIEW_MATRIX * vec4(p+rel+CAMERA_POSITION_WORLD,1.)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX,1.);
	float roof = courtyard ? 1. : 1.-smoothstep(11.,13.,cover);
	COLOR.a = smoothstep(.65,2.,dist)*(1.-smoothstep(8.,16.,dist))*roof;
}
void fragment(){
	float drop = (1.-abs(UV.x*2.-1.))*smoothstep(.0,.86,UV.y);
	ALBEDO = vec3(.35,.66,.91)*.4;
	ALPHA = drop * COLOR.a;
}
