// Use a second full-bleed spot on a short ribbon instead of letterboxing.
// The two lanes advance together and never use the same atlas cell.
float sky_slot(float spot,float slot){
	return mod(slot+floor(spot*.5),3.)+3.*mod(spot,2.);
}

// Signed magnification per original campaign. Use the photograph below
// a masthead (+) or above a footer (-). Keep a few actual brand spots.
const float EDIT[60]=float[60](
	1.,1.,1.,1.,1.,1.,
	.79,-.78,.74,-.78,.73,-.78,
	.74,.74,.76,.76,-.78,.76,
	-.75,1.,.65,1.,.7,.78,
	-.74,.75,-.74,.78,-.75,-.74,
	.79,.74,.75,.74,.72,.75,
	.7,-.57,.62,.58,.68,.64,
	.61,.63,1.,-.59,.63,-.59,
	1.,1.,1.,1.,1.,1.,
	.61,-.65,1.,.62,-.52,1.);
vec3 sky_edit(float cell,vec2 film,vec2 grid,vec2 dx,vec2 dy){
	float window=EDIT[framing*6+int(cell)];
	float span=abs(window);
	vec2 anchor=vec2(.5,window>.0?.99:.01);
	return sky_print(reel,grid,cell,film*span+anchor*(1.-span),dx*span,dy*span);
}
vec3 sky_frame(vec2 film,vec2 grid,vec2 dx,vec2 dy,float slot){
	float t=broadcast+cabinet.w;
	float spot=floor(t/20.);
	// Latch the next frame over a short scan; long cross-fades look
	// translucent where two different silhouettes overlap.
	float scan=.11*(film.y-.5);
	float fade=smoothstep(19.71,19.94,mod(t,20.)-scan);
	vec3 image=sky_edit(sky_slot(spot,slot),film,grid,dx,dy);
	if(fade>0.){
		vec3 next=sky_edit(sky_slot(spot+1.,slot),film,grid,dx,dy);
		image=mix(image,next,fade);
	}
	return image;
}

