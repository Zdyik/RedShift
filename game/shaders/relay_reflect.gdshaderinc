// Local-space architectural environment. Layout follows the six 90-degree
// cameras in ch01_materials. Clamp within each face even at coarse mip levels.
uniform sampler2D skyline_map : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_capture = false;
vec3 arch_ray(mat4 mv,vec3 v){
	mat3 axes=mat3(normalize(mv[0].xyz),normalize(mv[1].xyz),normalize(mv[2].xyz));
	return normalize(transpose(axes)*v);
}
vec3 precinct(vec3 r,float blur){
	if(!has_capture){
		return mix(vec3(.048,.073,.095),vec3(.196,.272,.339),smoothstep(-.46,.64,r.y));
	}
	vec3 ar=abs(r);
	vec2 tile,st;
	if(ar.z>=ar.x && ar.z>=ar.y){
		tile=vec2(r.z<0.?0.:1.,0.);
		st=vec2(-r.x*sign(r.z),-r.y)/ar.z;
	}else if(ar.x>=ar.y){
		tile=vec2(r.x>0.?2.:0.,r.x>0.?0.:1.);
		st=vec2(sign(r.x)*r.z,-r.y)/ar.x;
	}else{
		tile=vec2(r.y>0.?1.:2.,1.);
		st=vec2(r.x,-sign(r.y)*r.z)/ar.y;
	}
	vec2 cell=st*.5+.5;
	float pad=min(.075,1.23*exp2(blur)*2./float(textureSize(skyline_map,0).y));
	vec2 tap=(tile+clamp(cell,vec2(pad),vec2(1.-pad)))/vec2(3.,2.);
	vec3 sample_=textureLod(skyline_map,tap,blur).rgb;
	// Captures are display-referred. Keep dark glazing even beneath bright ceilings.
	return sample_*(.44+sample_*.36)+vec3(.005,.008,.012);
}
float arch_fresnel(float facing){
	float f=1.-clamp(facing,0.,1.);
	return f*f*(.32+.68*f*f*f);
}
vec3 skylight(vec3 ray,float blur){
	vec3 lights=precinct(ray,blur);
	return mix(vec3(dot(lights,vec3(.22,.69,.09))),lights,.65);
}
