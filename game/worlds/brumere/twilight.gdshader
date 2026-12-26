shader_type sky;
// Two overlapping banks of low stratus. Only a silver break to the north.
float noise(vec2 p) {
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	vec2 i = floor(p);
	vec4 n = vec4(0.,1.,97.,98.) + i.x+i.y*97.;
	vec4 h = fract(sin(n)*3571.7);
	return mix(mix(h.x,h.y,u.x),mix(h.z,h.w,u.x),u.y);
}
float field(vec2 p){
	float v = 0.;
	float a = .5;
	for(int i=0;i<6;i++) {
		v += noise(p)*a;
		p = mat2(vec2(1.65,1.31),vec2(-1.31,1.65))*p+19.;
		a *= .51;
	}
	return v;
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(0.,d.y);
	float light = max(0.,dot(d,normalize(vec3(-.58,.56,-.68))));
	vec2 p = d.xz*vec2(1.42,1.97)/(y+.093);
	float mist = field(p*.51);
	float cloud = field(p*1.61+mist*1.13);
	float ice = field(p*3.7+mist+cloud);
	float shadow = smoothstep(.31,.71,.63*mist+.34*cloud+.18*ice);
	vec3 bank = mix(vec3(.26,.286,.286),vec3(.025,.037,.055),shadow);
	bank *= 1.-.32*smoothstep(.23,.88,y);
	bank += vec3(.23,.216,.185)*pow(light,14.)*(1.-.75*shadow);
	COLOR = mix(vec3(.118,.143,.153),bank,smoothstep(.012,.34,y));
}
