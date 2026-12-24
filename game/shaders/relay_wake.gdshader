// The light a ship leaves behind it. Kept at least a pixel or so wide, so a lane still reads as a lane from
// ten kilometres off, when the ships in it are too small to draw.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/relay_lane.gdshaderinc"
uniform vec3 tint : source_color = vec3(.45,.75,1.);
uniform float power = 1.;
uniform float tail = 60.;                // metres
uniform float wide = 1.6;
uniform float nose = 0.;                 // how far behind the middle of the ship it starts
varying vec2 q;
varying float dim;
void vertex(){
	vec4 me=INSTANCE_CUSTOM;
	vec3 p;
	vec3 dir;
	vec3 up;
	float show=fly(me,TIME,p,dir,up);
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 at=p-dir*(nose+tail*(UV.y));
	float d=distance(eye,at);
	float w=max(wide,d*.0011);
	vec3 side=cross(dir,eye-at);
	side=side/max(length(side),.01);

	VERTEX=at+side*(UV.x*2.-1.)*w*show;
	q=UV;
	dim=min(1.,wide*1.5/w+.12)*show;
}
void fragment(){
	float x=clamp(1.-abs(q.x*2.-1.),0.,1.);
	float body=pow(clamp(1.-q.y,0.,1.),2.2)*smoothstep(0.,.03,q.y);
	ALBEDO=mix(tint,vec3(1.),pow(x,6.)*body*.6)*pow(x,2.)*body*power*dim;
}
