global uniform vec4 jing_cloud_eye;
uniform sampler3D high_billows : filter_linear, repeat_enable;

vec2 cloud_sample(vec3 p){
	return textureLod(high_billows,p,0.).rg;
}

// Shared high-altitude density, sampled by the sky, indirect water
// reflections and projected cloud shade. In atlas metres, including after
// crossing a local origin boundary. The fourth eye component is time.
vec2 cloud_origin(vec2 point,float t){
	return point-vec2(.895,.446)*t*6.3;
}
float cloud_body(vec3 p,float h,float cover,float t){
	vec2 weather=cloud_sample(vec3(p.xz*.000078+vec2(1.34,3.18),1.906+.00026*t));
	vec3 r=p*vec3(.000263,.000301,.000263)+vec3(.627,.16,.35);
	r.xz-=h*vec2(.031,.009);
	vec2 bumps=cloud_sample(r);
	vec2 crest=cloud_sample(r.yzx*2.67+vec3(-.00043*t,0.,0.));
	float roll=weather.r*.617+weather.g*.105+bumps.r*.42+bumps.g*.102+crest.x*.203;
	float plume=.53*weather.r+.32*bumps.r+.15*crest.y;
	float ceiling=.237+.68*smoothstep(.28,.79,plume);
	float floor_h=.067+.039*weather.g+.052*bumps.r;
	float stack=smoothstep(floor_h,floor_h+.13,h)*(1.-smoothstep(ceiling*.51,ceiling+.036,h));
	return roll+.294*stack+.254*cover-1.087;
}
