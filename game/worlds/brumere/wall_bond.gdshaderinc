// A mortar bed is less red than the fired clay around it. The dressed
// sandstone scan instead has dark saw cuts. Following the actual scans
// preserves irregular beds, pockets, chips and repairs at the returns.
float brume_recess(vec3 sample_rgb,bool sandstone) {
	if(sandstone) return 1.-smoothstep(.047,.329,sample_rgb.g);
	float clay=(sample_rgb.r-sample_rgb.g)/(sample_rgb.r+sample_rgb.g+.009);
	float mortar=1.-smoothstep(.058,.219,clay);
	float broken=1.-smoothstep(.014,.082,sample_rgb.r);
	return max(mortar,broken*.84);
}

// Intersect a shallow bed in the brick chart. The ray points into the
// wall in texture coordinates (+v is down). Preserve the gradients of
// the undisplaced wall, including where a ray crosses a scanned chip.
vec2 brume_bed_uv(sampler2D colour,vec2 uv,vec2 dx,vec2 dy,vec3 ray,
		float px,bool sandstone) {
	float fade=(1.-smoothstep(.002,.011,px))*smoothstep(.085,.38,ray.z);
	if(fade<=0.)return uv;
	// Do not cross a complete perp joint in one step at grazing angles.
	// Filter the height estimate a little wider than the visible grain.
	vec2 sweep=ray.xy*(fade*(sandstone ? .0056 : .0069)/max(.52,ray.z));
	dx*=1.59;
	dy*=1.59;
	float previous=brume_recess(textureGrad(colour,uv,dx,dy).rgb,sandstone);
	float contact=0.;
	for(int i=1;i<=4;i++) {
		if(previous<=.004)break;
		float t=.25*float(i);
		float gap=brume_recess(textureGrad(colour,uv+t*sweep,dx,dy).rgb,sandstone)-t;
		contact=t-.25*clamp(-gap/max(previous-gap,.001),0.,1.);
		if(gap<=0.)break;
		previous=gap;
	}
	return uv+sweep*contact;
}

struct BrumeBond {
	vec3 tint;
	vec2 tilt;
	float cavity;
	float porosity;
	float height;
};

// Red brick survey = five stretchers by fourteen courses. The ashlar is
// random length, so keep a continuous quarry grain there. No extra line
// pattern is drawn across either scan. Colour varies only inside faces.
BrumeBond brume_bond(vec2 uv,vec3 sample_rgb,bool sandstone,float site,float px,
		float grit,float stain) {
	float resolved=1.-smoothstep(.014,.067,px);
	float cut=brume_recess(sample_rgb,sandstone);
	vec2 stock;
	float face;
	if(sandstone) {
		stock=vec2(stain,clamp(3.2*grit,0.,1.));
		face=resolved*(1.-cut);
	} else {
		vec2 course=uv*vec2(5.,14.)+vec2(.042,-.148);
		course.x+=.5*mod(floor(course.y)+1.,2.);
		stock=hash22(floor(course)+site*17.);
		vec2 edge=abs(fract(course+.5)-.5);
		face=smoothstep(.059,.197,min(edge.x*2.76,edge.y))*(1.-cut)*resolved;
	}
	BrumeBond bond;
	bond.cavity=cut*resolved;
	bond.porosity=clamp(.53*stock.x+.31*stain+.87*grit,0.,1.)*face;
	bond.tilt=(stock-.5)*vec2(.063,.091)*face;
	bond.tint=mix(vec3(1.),mix(vec3(.58,.74,.88),vec3(1.56,1.39,1.26),stock.y),face);
	bond.tint*=mix(vec3(1.),sandstone ? vec3(.77,.78,.82) : vec3(.55,.65,.71),bond.cavity);
	bond.height=(stock.x-.5)*.004*face-.0031*bond.cavity;
	return bond;
}
