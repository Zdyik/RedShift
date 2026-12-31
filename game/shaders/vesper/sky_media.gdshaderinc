// Use a second full-bleed spot on a short ribbon instead of letterboxing.
// The two lanes advance together and never use the same atlas cell.
float sky_slot(float spot,float slot){
	return mod(slot+floor(spot*.5),3.)+3.*mod(spot,2.);
}

vec3 sky_frame(vec2 film,vec2 grid,vec2 dx,vec2 dy,float slot){
	float t=broadcast+cabinet.w;
	float spot=floor(t/20.);
	// Latch the next frame over a short scan; long cross-fades look
	// translucent where two different silhouettes overlap.
	float scan=.11*(film.y-.5);
	float fade=smoothstep(19.71,19.94,mod(t,20.)-scan);
	vec3 image=sky_print(reel,grid,sky_slot(spot,slot),film,dx,dy);
	if(fade>0.){
		vec3 next=sky_print(reel,grid,sky_slot(spot+1.,slot),film,dx,dy);
		image=mix(image,next,fade);
	}
	return image;
}

