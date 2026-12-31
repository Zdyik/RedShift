// Row of encapsulated dies. A broad phosphor halo and a smaller rectangular
// package image have different cutoffs; converge to the mean in the distance.
float relay_dies(vec2 point_m, vec2 width, float pitch, float diffuser_half){
	float transverse=abs(point_m.y)/diffuser_half;
	float along=point_m.x/max(.0001,pitch);
	float fx=width.x/pitch;
	float fy=width.y/diffuser_half;
	float u=2.*abs(fract(along+.5)-.5);
	float cell=fract((floor(along+.5)+.42)*.75487766);
	float broad=exp2(-3.78*u*u);
	float fine=1.-smoothstep(.061,.235,max(fx,.48*fy));
	float sharp=1.-smoothstep(.13,.37+fx,max(u,transverse*1.18));
	float binder=exp2(-4.2*transverse*transverse);
	float opal_spread=(broad-.536)*(.29+.36*binder)*(1.-smoothstep(.15,.51,fx));
	float dies=(sharp*.96+(.27*cell-.19)*binder)*fine;
	float pitch_y=clamp(diffuser_half*.18,.00078,.006);
	float flutes=cos(6.2831853*point_m.y/pitch_y)*(1.-smoothstep(.16,.49,width.y/pitch_y));
	return 1.+opal_spread+dies+.106*flutes;
}

// Return the emitted fraction and the visible fraction of the retaining
// channel. UV from Forge is measured from the centre of each face.
vec2 relay_lens_plane(vec2 point_m, vec2 half_size, vec2 width, float ndv, vec2 ray){
	if(half_size.y>half_size.x){
		point_m=point_m.yx;
		half_size=half_size.yx;
		width=width.yx;
		ray=ray.yx;
	}
	width=max(width,vec2(.000001));
	float h=max(half_size.y,.0001);
	float length_m=max(2.*half_size.x,.0002);
	float joints=max(1.,round(length_m/clamp(31.*h,.84,4.5)));
	float section=length_m/joints;
	float x=point_m.x+half_size.x;
	float gap=abs(fract(x/section+.5)-.5)*section;
	float y=h-abs(point_m.y);
	float w=min(.026,h*.19);
	float end_stop=min(.065,min(h*.32,section*.069));
	float join=(1.-smoothstep(.36*end_stop,end_stop+.52*width.x,gap))*min(1.,end_stop*1.37/width.x);
	float seal=(1.-smoothstep(w*.21,w+.51*width.y,y))*min(1.,w*1.35/width.y);
	float occlusion=max(seal,join);
	// Snell refraction into polycarbonate. Keep the seal in the front
	// plane; only the board and the inner reflector move with the eye.
	vec2 board=point_m-min(.018,h*.53)*ray*inversesqrt(1.46+ndv*ndv);
	float roll=smoothstep(.0,.82*h,h-abs(board.y));
	float pitch=section/max(1.,round(section/clamp(h*1.42,.005,.136)));
	float dies=relay_dies(vec2(board.x+half_size.x-.5*pitch,board.y),width,pitch,h);
	float edge=abs(y-1.29*w);
	float lip=(1.-smoothstep(.09*w,.42*w+.67*width.y,edge))*min(1.,.58*w/width.y);
	float bus=smoothstep(.03,h*.63+.034,gap);
	float value=((.29+1.06*roll)*dies+.37*lip)*(.55+.49*bus)*(1.-.993*occlusion);
	// Recessed lips cut off the outer phosphor first at grazing angles.
	value*=1.-.32*(1.-roll)*(1.-ndv*ndv);
	float near=1.-smoothstep(.27,1.43,width.y/h);
	return vec2(mix(1.,value,near),occlusion*near);
}

vec2 relay_diffuser(vec2 point_m, vec2 half_size, vec2 width, float ndv){
	return relay_lens_plane(point_m,half_size,width,ndv,vec2(0.));
}
