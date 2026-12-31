// Coordinates match Gorge.local. RG metres/second across and downstream,
// B surface head in metres, A decaying entrained air, one cell per 12.5 cm.
uniform sampler2D rapid_field : filter_linear, repeat_disable, hint_default_black;
const vec2 RAPID_CENTER=vec2(-11529.,76.);
const vec2 ACROSS=vec2(.96,-.28);
const vec2 DOWNSTREAM=vec2(.28,.96);
vec2 chute_coord(vec2 p){
	vec2 q=p-RAPID_CENTER;
	return vec2(dot(q,ACROSS),dot(q,DOWNSTREAM));
}
float chute_weight(vec2 q){
	return (1.-smoothstep(4.3,9.6,abs(q.x)))*(1.-smoothstep(15.,23.5,abs(q.y)));
}
vec4 chute_sample(vec2 q){
	return textureLod(rapid_field,q/vec2(20.,48.)+.5,0.);
}
float chute_height(vec2 q,float t,vec4 stream){
	// Stationary head plus shorter gravity waves travelling over it.
	// Let the broken surfaces intermittently climb the upstream face.
	float speed=length(stream.xy);
	vec3 phi=vec3(q.y*4.73+q.x*1.3,q.y*6.64-q.x*3.33,q.y*9.74+q.x*6.17);
	phi-=vec3(9.4,15.3,24.9)*t;
	vec2 s=sin(q*vec2(1.68,.89)-vec2(.82,2.74)*t);
	vec3 wave=sin(phi+vec3(s.y,s.x,s.y-s.x));
	float chop=dot(wave+.33*(wave*wave-.5),vec3(.044,.032,.017));
	return stream.z+chop*(.24+.26*speed+.67*stream.a)+stream.a*.042*sin(4.6*t+q.y*2.68+1.61*s.x);
}
