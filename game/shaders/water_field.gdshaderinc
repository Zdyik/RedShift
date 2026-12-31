// World (or station) metres. Height, positive dh/dx and dh/dz, vertical speed.
uniform sampler2D wake_map : hint_default_black, filter_linear, repeat_disable;
uniform vec4 wake_domain = vec4(0.); // centre x,z, reciprocal span, tail fade
vec4 wake_sample(vec2 metres){
	vec2 d=(metres-wake_domain.xy)*wake_domain.z;
	if(wake_domain.z<=0. || max(abs(d.x),abs(d.y))>=.5) return vec4(0.);
	return textureLod(wake_map,d+.5,0.)*wake_domain.w;
}
float wake_height(vec2 metres){ return wake_sample(metres).x; }
vec2 wake_slope(vec2 metres){ return wake_sample(metres).yz; }
