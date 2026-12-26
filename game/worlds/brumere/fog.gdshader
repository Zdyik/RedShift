shader_type fog;
uniform vec2 origin;
uniform float level;
uniform vec3 haze : source_color = vec3(.53,.59,.62);
float hash(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float layer(vec2 p){
	vec2 q = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),u.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),u.x),u.y);
}
void fog(){
	vec2 p = WORLD_POSITION.xz + origin;
	float h = WORLD_POSITION.y - level;
	vec2 q = (p - TIME*vec2(.76,.21))*.024;
	float n = layer(q)+.44*layer(q*2.8+h*.065)+.19*layer(q*6.9-h*.16);
	float ground = exp(-.061*abs(h-3.8));
	float banks = smoothstep(.34,.85,layer(q*.41-19.+h*.038));
	DENSITY = (.008+.007*banks)*smoothstep(.39,1.19,n)*ground;
	ALBEDO = mix(vec3(.57,.68,.74),haze*2.15,.46);
	EMISSION = haze*.103;
}
