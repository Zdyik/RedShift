// Refract a view ray onto the local bed. The footprint moves with the
// observer and the normal, not with the current. Index of water is 1.333.
vec2 bed_ray(vec3 local_view,vec3 local_normal,float depth){
	vec3 ray=refract(-local_view,local_normal,.7502);
	return ray.xz*(depth/max(.39,-ray.y));
}

// A pair of wind-driven folds focus sunlight at different scales.
// Widen and then suppress the narrow lines as the pixel footprint grows.
float water_focus(vec2 bed,float time,float pixel){
	vec2 w=bed*vec2(5.7,7.4);
	vec2 phase=w+sin(w.yx*1.32+vec2(.7,-.31)*time)*.82;
	float u=sin(phase.x+.76*time)+.56*cos(phase.y*1.21-time*.5);
	float v=sin(phase.y-time*.87)+.48*cos(phase.x*1.36+time*.39);
	float edge=min(abs(u+.45*v),abs(v-.34*u));
	return (1.-smoothstep(.015,.14+pixel*4.,edge))*(1.-smoothstep(.014,.095,pixel));
}
