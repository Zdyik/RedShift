shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/cart_cover.gdshaderinc"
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
	vec3 rel = drift*VERTEX.y*(.076+s.z*.005)+axis*VERTEX.x*(.004+.0012*dist);
	VERTEX = (VIEW_MATRIX * vec4(p+rel+CAMERA_POSITION_WORLD,1.)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX,1.);
	float roof = courtyard ? 1. : 1.-smoothstep(11.,13.,cover);
	vec3 wp = p+CAMERA_POSITION_WORLD;
	vec2 q = abs(mod(wp.xz+96.,192.)-96.);
	float z = max(q.x,q.y);
	float bulb = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
	float lamp = exp(-.072*dot(vec2(bulb,cover-7.),vec2(bulb,cover-7.)));
	if(courtyard){
		vec2 xy = 96.-vec2(max(q.x,q.y),min(q.x,q.y));
		float d = length(xy-vec2(10.7,28.4));
		roof *= max(smoothstep(4.9,6.5,d),smoothstep(6.,12.,wp.y));
		roof *= 1.-cart_shelter(wp.xz)*(1.-smoothstep(2.65,2.94,wp.y));
	} else {
		roof = max(roof,smoothstep(4.7,5.2,wp.y));
	}
	COLOR.rgb = mix(vec3(.21,.33,.46),vec3(.25,.58,.63),smoothstep(5.,12.,cover));
	COLOR.rgb += lamp*vec3(1.16,.96,.83);
	float flash = .65+.86*hash12(s.xz);
	COLOR.a = flash*smoothstep(.8,2.6,dist)*(1.-smoothstep(8.,16.,dist))*roof*smoothstep(-.06,.53,wp.y);
}
void fragment(){
	float drop = (1.-abs(UV.x*2.-1.))*smoothstep(.0,.86,UV.y);
	ALBEDO = COLOR.rgb;
	ALPHA = drop * COLOR.a*.91;
}
