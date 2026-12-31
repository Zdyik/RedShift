// Two populations in nozzle coordinates: entrained plasma filaments and
// slower, expanding patches of ionised mist. No gravity or world-space lag.
shader_type particles;
render_mode disable_force, disable_velocity;

uniform float throttle = .6;
uniform float spark_gain = 1.;
uniform float r0;
uniform float plume_len;
uniform float seed;

float random01(float k){
	return fract(sin(k*34.73+seed)*4375.89);
}
void start(){
	float id=mod(float(NUMBER),8192.)+seed*141.;
	CUSTOM=vec4(0.,random01(id),random01(id+6.),random01(id+79.));
}
void process(){
	CUSTOM.x+=DELTA/LIFETIME;
	float age = clamp(CUSTOM.x,0.,1.);
	float k = CUSTOM.y;
	bool vapor = k<.36;
	float speed = .66+.42*CUSTOM.z;
	float angle = 6.283*CUSTOM.w+age*(k-.5)*1.16;
	float span = plume_len*min(1.,.12+throttle*.84);
	float fraction = age*speed;
	float radius = (.42+.54*CUSTOM.z+age*(vapor?1.65:2.35))*r0;
	vec2 axis = vec2(cos(angle),sin(angle));
	vec2 wobble = sin(vec2(7.,5.)*age+vec2(12.,21.)*k);
	vec2 xy = axis*radius + wobble*r0*(vapor?.37:.13)*age;
	TRANSFORM[3]=vec4(xy,span*fraction,1.);
	float fade = smoothstep(.0,.085,age)*(1.-smoothstep(.25,1.,age));
	float intensity = fade*min(throttle,1.3);
	if(vapor){
		COLOR=vec4(.043,.19,.92,intensity*.085);
	} else {
		COLOR=vec4(mix(vec3(.52,.84,1.),vec3(.21,.38,.98),age),intensity*(.78+.92*k)*spark_gain);
	}
}
