shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/air_weather.gdshaderinc"
uniform vec3 ink : source_color;
instance uniform float delay = 0.;
varying vec3 local;
varying flat float fade;
void vertex(){
	local=VERTEX;
	vec3 away=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	float d=length(away);
	float facing=dot(normalize(away),normalize(MODEL_MATRIX[2].xyz));
	if(facing<0.)VERTEX.x=-VERTEX.x;
	fade=smoothstep(2.,14.,d)*(1.-smoothstep(41.,83.,d))*smoothstep(.16,.62,abs(facing));
}
void fragment(){
	// The die is lit by the same emitter, with a softer, short-lived return.
	float tick=air_seconds(TIME)+delay;
	float beat=fract(tick/6.+.5)-.5;
	float sweep=exp2(-8.*abs(beat-.055*local.x));
	float line=local.y*32.;
	float rows=1.-smoothstep(.2,.48,fwidth(line));
	float lamp=.92+.08*cos(local.x*8.+tick*.9)+.08*rows*sin(TAU*line-tick);
	ALBEDO=mix(ink,vec3(1.),.16)*lamp;
	ALPHA=fade*(.31+.24*sweep)*mix(.94,.76,air_weather.w);
}
