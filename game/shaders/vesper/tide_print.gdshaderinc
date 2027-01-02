uniform sampler2D tidal : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D culture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Preserve the addresses of all 24 installations and the six district
// pairs. Negative entries are archival prints with an art-directed crop.
const int REPRINT[24]=int[24](6,0,-1,2,5,7,10,12,-1,8,-1,9,1,3,-1,-1,4,-1,15,-1,11,14,13,-1);
const vec2 GRID = vec2(6.,4.);
// The 24 photographs have no baked atlas gutters. Keep a complete filter
// footprint inside this picture even at oblique angles and in coarse mips.
vec3 display_print(sampler2D archive, float page_id, vec2 uv,vec2 dx,vec2 dy){
	int edition=REPRINT[clamp(int(page_id),0,23)];
	if(edition>=0){
		vec2 layout=vec2(4.,2.);
		vec2 cell=vec2(float(edition%4),float((edition/4)%2));
		vec2 margin=clamp(1.6*(abs(dx)+abs(dy)),vec2(.009),vec2(.11));
		vec2 origin=(cell+clamp(uv,margin,1.-margin))/layout;
		vec2 scale=min(vec2(1.),.047/max(abs(dx)+abs(dy),vec2(.0001)))/layout;
		if(edition<8)return textureGrad(tidal,origin,dx*scale,dy*scale).rgb;
		return textureGrad(culture,origin,dx*scale,dy*scale).rgb;
	}
	// Keep the portrait, watch or machinery in frame. The old garden
	// print has its caption across the centre, so use a sister portrait.
	float frame=page_id==14.?13.:page_id;
	float zoom=(frame==2.?.54:(frame==13.?.64:(frame==10.?.68:.702)));
	float shift=(frame==8. || frame==17.)?.98:.02;
	uv=uv*zoom+(1.-zoom)*vec2(.5,shift);
	dx*=zoom;
	dy*=zoom;
	vec2 limit = vec2(.042,.021);
	vec2 px = GRID/vec2(textureSize(archive,0));
	vec2 margin = min(limit*1.75,px*1.5+1.42*(abs(dx)+abs(dy)));
	vec2 origin = vec2(mod(frame,GRID.x),floor(frame/GRID.x));
	vec2 sample_at = (origin+clamp(uv,margin,1.-margin))/GRID;
	return textureGrad(archive,sample_at,clamp(dx,-limit,limit)/GRID,clamp(dy,-limit,limit)/GRID).rgb;
}
