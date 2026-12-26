shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
void fragment(){
	vec2 p = SCREEN_UV-.5;
	float r = dot(p,p);
	vec3 tone = textureLod(frame,SCREEN_UV,0.).rgb;
	tone *= 1.-smoothstep(.03,.57,r)*.32;
	float grain = fract(52.982*fract(dot(floor(FRAGCOORD.xy)+floor(TIME*18.),vec2(.06711056,.00583715))));
	tone += (grain-.5)*.018;
	COLOR = vec4(tone,1.);
}
