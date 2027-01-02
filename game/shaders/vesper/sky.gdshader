shader_type sky;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/overcast.gdshaderinc"
uniform sampler2D night : filter_linear_mipmap, repeat_enable;

void sky(){
	// A stable environment map for PBR. Only the visible sky samples the
	// existing atmospheric clock, without TIME or per-frame material writes.
	vec3 d = EYEDIR;
	if(AT_CUBEMAP_PASS){
		vec3 city = textureLod(night,vec2(SKY_COORDS.x+.137,SKY_COORDS.y),1.).rgb;
		float peak = max(max(city.r,city.g),city.b);
		city *= vec3(.134,.172,.242)/(1.+.031*peak);
		float horizon = 1.-smoothstep(.25,.83,abs(d.y));
		COLOR = mix(overcast(d,0.,vec4(.38,.8,.72,.0),.38,0.)*.77,city,.81*horizon);
	}else{
		COLOR = overcast(d,air_seconds(0.),planet_weather,air_weather.w,0.);
	}
}
