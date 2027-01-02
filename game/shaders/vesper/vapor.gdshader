shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying float seed;
varying float fade;
uniform vec4 plume=vec4(.0);
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz;
	seed = hash12(mod(base.xz,vec2(192.)))*11.;
	float d = distance(CAMERA_POSITION_WORLD,base);
	fade = smoothstep(1.,3.,d)*(1.-smoothstep(24.,46.,d));
	vec2 facing = CAMERA_POSITION_WORLD.xz-base.xz;
	vec2 right = vec2(facing.y,-facing.x)/max(.001,length(facing));
	vec3 billow = vec3(right.x*VERTEX.x,VERTEX.y,right.y*VERTEX.x);
	billow.xz += vec2(.104,.052)*VERTEX.y*VERTEX.y;
	VERTEX = (VIEW_MATRIX*vec4(base+billow,1.)).xyz;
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
	float veil = wisp*(1.-smoothstep(.26,.94,y))*smoothstep(.0,.08,y);
	ALBEDO = mix(vec3(.28,.41,.58),vec3(.97,.53,.44),step(.6,fract(seed)))*(.61+.64*body);
	if(plume.w>.0){
		// Condensate catches the adjacent service bulb near the nozzle;
		// fine droplets disperse into the cool light of the lane above.
		ALBEDO=mix(plume.rgb,vec3(.215,.33,.406),smoothstep(.08,.74,y))*(.59+.69*body);
	}
	ALPHA = fade*veil*clamp(.76*body-.116,0.,.41)*max(1.,plume.w);
}
