#include "res://shaders/air_field.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform vec3 bounds;
uniform vec3 span;
uniform float phase;
uniform bool enclosed;
uniform bool grill;
uniform vec3 burn; // seconds, cache frame, integrated power
varying vec3 local;
varying flat vec3 viewer;
varying flat vec2 drift;
void vertex(){
	local=VERTEX;
	viewer=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	drift=enclosed?vec2(0.):air_wind(MODEL_MATRIX[3].xz,TIME-.17,0.).xy*.191;
}
float opaque_distance(vec2 uv,mat4 proj){
	float z=textureLod(depth_tex,uv,0.).r;
	vec4 p=proj*vec4(uv*2.-1.,z,1.);
	return length(p.xyz)/max(.000001,abs(p.w));
}
vec2 limits(vec3 ray,float depth){
	vec3 inv=1./(ray+vec3(.0000001));
	vec3 a=(-bounds*.5-viewer)*inv, b=(bounds*.5-viewer)*inv;
	vec3 lo=min(a,b), hi=max(a,b);
	return vec2(max(0.,max(lo.x,max(lo.y,lo.z))),min(depth,min(hi.x,min(hi.y,hi.z))));
}
float eddy(vec3 p){return textureLod(eddies,p,0.).r-.5;}
vec2 bend(float h,float t){
	return h*min(h*1.4,1.)*(drift+vec2(.032*sin(4.6*t-5.*h),.027*cos(3.8*t-6.*h)));
}
