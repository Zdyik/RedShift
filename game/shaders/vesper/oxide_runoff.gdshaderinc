uniform sampler2D flow_field : hint_default_black,filter_linear,repeat_disable;

// Profiles are advected at 24 Hz in surface_water.gd. Each receiver uses
// the same physical path length, including the vertical return of the kerb.
vec4 stream_at(float path,float seed,float mask){
	if(mask<.002 || path<-.012 || path>1.535) return vec4(0.);
	vec2 uv=vec2((path/.032+.5)/48.,(floor(fract(seed)*8.)+.5)/8.);
	vec4 state=textureLod(flow_field,uv,0.);
	return vec4(smoothstep(.043,.62,state.r),state.g,(1.-state.b)*smoothstep(.0,.11,state.g),
		smoothstep(.513,.627,state.a)*smoothstep(.024,.2,state.r))*mask;
}

void wet_return(vec4 pulse,inout vec3 colour,inout float roughness){
	float live=clamp(pulse.x+.19*pulse.y,0.,1.);
	colour*=1.-.26*live-.12*pulse.y;
	roughness=mix(roughness,min(roughness,.103),live);
}

// Runoff is faster in the scoured groove than in the wider deposit.
// Keep the specular crest narrow, while seepage wets the whole margin.
vec4 seep_at(float path,float seed,vec3 stain,float grain){
	float groove=smoothstep(.071,.68,stain.x);
	vec4 pulse=stream_at(path+.061*(1.-groove)+.038*(grain-.51),seed,stain.y);
	pulse.w*=mix(.047,.79,groove)*(.47+grain);
	pulse.x*=.43+.57*groove;
	return pulse;
}

// Distances along the draining surface in metres. Keep the dark washed
// centre distinct from the patchy mineral deposit at the drying front.
// Inputs are the grain and cavities of the receiver, not a world dirt mask.
vec3 leach_trace(float offset,float run,float length_m,float width,float aa,
		float grain,float pores,float seed){
	if(run<-.026 || run>length_m+.12 || abs(offset)>width*4.+.12) return vec3(0.);
	float t=clamp(run/length_m,0.,1.);
	float spread=width*(.66+.68*t+.29*grain);
	float bend=(sin(seed*22.+run*9.)+.61*sin(run*24.+seed*31.))*.023;
	float path=offset-bend*smoothstep(.0,.28,t)-(.017+.062*t)*(grain-.57);
	float reach=t+.097*(grain-.52)+.116*(.5-pores);
	float feather=(1.-smoothstep(.62,1.07,reach))*smoothstep(-.025,.0,run);
	float d=abs(path);
	float channel=1.-smoothstep(.07*spread,spread+aa,d);
	float plume=1.-smoothstep(.44*spread,spread*2.16+aa,d);
	float crust=max(0.,plume-channel)*smoothstep(.24,.87,pores+.18*grain);
	float secondary=1.-smoothstep(.0,.28*spread+aa,abs(path+spread*(1.13+.36*seed)));
	float stain=channel*(.56+.44*grain)+.56*crust+secondary*.36;
	return clamp(vec3(stain,plume,crust)*feather,vec3(0.),vec3(1.));
}

// Lamp and guard foot bolts lie 29 mm in from a 534 or 284 mm plate.
// The road and vertical kerb continue the path from the same hardware.
vec3 curb_leach(float x,float z,float height_m,float aa,float grain,float pores,inout vec4 pulse){
	if(z<18.7 || z>73.4 || x<7.48 || x>9.66) return vec3(0.);
	float lamp=z<32.?20.:(z<58.?44.:72.);
	float guard=24.+3.1*clamp(round((z-24.)/3.1),-1.,1.);
	bool post=abs(z-lamp)<abs(z-guard);
	float along=z-(post?lamp:guard);
	float width=post?.238:.113;
	float salt=fract((post?lamp:guard)*.29271+step(.0,along)*.583);
	float dx=abs(along)-width;
	float flow=9.-width-x+max(.0,.123-height_m);
	float reach=post?.72+.83*salt:.3+.35*salt;
	vec3 rust=leach_trace(dx,flow,reach,post?.054:.032,aa,grain,pores,salt);
	pulse=seep_at(flow,salt,rust,grain);
	// A shorter, capillary halo on the uphill side of the same anchor.
	vec3 heel=leach_trace(dx,x-9.-width,.17+.15*salt,.054,aa,grain,pores,1.-salt);
	return max(rust,heel*.71)*(.39+.88*salt);
}

void deposit_oxide(vec3 flow,float grit,float water,float weight,
		inout vec3 colour,inout float roughness){
	vec3 f=clamp(flow*weight,vec3(0.),vec3(1.));
	// The stain remains under standing water. Fine salts dissolve there,
	// while the glossy film softens the roughness of the dry residue.
	vec3 iron=mix(vec3(.074,.016,.005),vec3(.266,.079,.016),grit);
	iron*=1.-.48*water;
	colour*=1.-.39*f.y;
	colour=mix(colour,iron,.72*f.x);
	colour+=vec3(.09,.057,.029)*f.z*(1.-water);
	roughness=mix(roughness,.67+.15*grit,.67*f.x*(1.-water));
	roughness=mix(roughness,min(.21,roughness),water*f.y*.66);
}
