shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying float seed;
varying float fade;
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz;
	seed = fract((base.x+base.z)*.125)*11.;
	float d = distance(CAMERA_POSITION_WORLD,base);
	fade = smoothstep(1.,3.,d)*(1.-smoothstep(24.,46.,d));
	VERTEX = (MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz+VERTEX;
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float y = 1.-UV.y;
	float x = UV.x-.5;
	vec2 p = vec2(x*6.+seed,y*4.-TIME*.7);
	float curl = vnoise2(p*.77);
	float body = fbm2(p*vec2(1.3,.95)+curl*2.,4);
	float width = .109+y*.37;
	float wisp = 1.-smoothstep(.017,width,abs(x+(.5-curl)*width+y*.08));
	float veil = wisp*(1.-smoothstep(.15,.94,y))*smoothstep(.026,.11,y);
	ALBEDO = mix(vec3(.28,.41,.58),vec3(.97,.53,.44),step(.6,fract(seed)))*(.61+.64*body);
	ALPHA = fade*veil*clamp(.54*body-.092,0.,.38);
}
