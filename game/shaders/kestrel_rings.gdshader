shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/kestrel_world.gdshaderinc"
uniform vec3 sun_dir;
varying vec3 relative;
void vertex(){relative=mat3(MODEL_MATRIX)*vec3(UV.x-.5,0.,UV.y-.5)*4.;}
void fragment(){
	float r=length(relative);
	float dust=sampled_dust(r,fwidth(r));
	float shadow=smoothstep(.96,1.06,length(relative-min(0.,dot(relative,sun_dir))*sun_dir));
	ALBEDO=mix(vec3(.10,.19,.32),vec3(.98,.93,.83),smoothstep(.28,.83,dust))*(.06+shadow*.93);
	ALPHA=dust;
}
