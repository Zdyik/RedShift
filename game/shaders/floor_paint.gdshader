// Line marking on a deck: a film of paint with a masked edge, not a slab lying on it.
// For one metre boxes that a transform scales into place (Kit.multi), a few millimetres proud of the floor.
shader_type spatial;
render_mode depth_prepass_alpha;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform vec3 colour : source_color = vec3(.8,.5,.12);
uniform float glow = 0.;             // stored light: what the pigment gives back in a dark hall
uniform float worn = 0.;             // how much paler and duller than new, evenly
varying vec3 at;
varying vec2 q;
varying vec2 half_;
void vertex(){
	half_=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz))*.5;
	q=VERTEX.xz*2.*half_;
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=at.xz;
	float px=max(length(dFdx(p)),length(dFdy(p)));
	float edge=min(half_.x-abs(q.x),half_.y-abs(q.y));
	ALPHA=smoothstep(-px*.5,px*.5,edge);
	ALBEDO=mix(colour,vec3(dot(colour,vec3(.3,.5,.2)))*.7,worn*.25);
	ROUGHNESS=.55;
	METALLIC=0.;
	EMISSION=colour*glow;
}
