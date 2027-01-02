// The glass, burner and beam have separate jobs. Everything here is in
// the fitting's own frame, including the view ray through a moving lamp.
// A pixel wider than the detail sees the average transmitted radiance.
vec3 brume_reflector(vec2 p, vec2 sight, float axial, float aa, vec3 tint, float stain) {
	// The reflector, burner and cut face each have a different depth.
	// A moving observer sees the return cross the ridges of the lens.
	float r = length(p);
	float resolve = 1.-smoothstep(.045,.22,aa);
	float fine = 1.-smoothstep(.014,.061,aa);
	float spread = .018+min(.25,aa);
	vec2 back = p-sight*(.49/max(.36,axial));
	vec2 ray = back*vec2(1.,.76);
	float aim = pow(axial,5.);
	float focus = exp(-dot(ray,ray)*10.);
	float fire = exp(-dot(ray,ray)*108.);
	vec2 radial = p/max(r,.012);
	float glint = dot(radial,normalize(vec2(-.85,.49)+sight*.71));
	float phase = (r*(3.63+3.47*r)+.055*stain);
	float facet = fract(phase);
	// Rolled lip on the step, dark return on its inner wall. Defocus
	// the back of the dish progressively as the ray leaves the axis.
	float flute = smoothstep(.22,.39,r)*fine;
	float bevel = exp(-abs(facet-.78)*19.);
	float return_wall = smoothstep(.78,.92,facet)*(1.-smoothstep(.92,1.,facet));
	float profile = 1.+flute*(.21*(facet-.5)+.57*bevel-.73*return_wall);
	float gleam = pow(max(.0,glint),9.)+.55*pow(max(.0,-glint),18.);
	float ring = length(p+sight*.32);
	float dish = .121+.19*aim+.17*radial.y+.23*glint;
	dish += (.24+2.11*gleam)*exp(-abs(ring-.61)*6.);
	dish += (.15+gleam)*exp(-abs(r-.858)*69.)*fine;
	float gasket = smoothstep(.78-spread,.99+spread,r);
	float aperture = 1.-smoothstep(.895-spread,.977+spread,r);
	float power = max(.025,dish)*profile*(1.-.68*gasket);
	power += (1.07+2.66*aim)*focus+(8.+12.*aim)*fire;
	vec3 lamp = tint*power*aperture+vec3(.037,.025,.018);
	lamp += vec3(1.72,1.31,.85)*fire*aim;
	return mix(tint*(.61+1.11*aim),lamp,resolve);
}

vec3 brume_mantle(vec3 q, vec3 eye, float ratio, float aa, float facing, vec3 tint,
		float seed, float stain, float runoff, bool tube, out float opacity, float flow) {
	// Intersect the sightline with the burner axis once, irrespective
	// of how many facets of the chimney the observer can see.
	float horizontal = dot(eye.xz,eye.xz);
	float side = smoothstep(.024,.32,horizontal);
	float travel = dot(q.xz,eye.xz)/max(.058,horizontal);
	float u = (q.x*eye.z-q.z*eye.x)*inversesqrt(max(.058,horizontal));
	float v = q.y-travel*eye.y*ratio;
	float resolve = 1.-smoothstep(.044,.24,aa);
	float fine = 1.-smoothstep(.013,.081,aa);
	float azimuth = atan(q.z,q.x+.00001);
	float wave = sin(azimuth*13.+.52*q.y+seed*4.)+.43*sin(azimuth*29.-q.y);
	float warp = .016*wave+.024*stain-.009;
	u += warp*fine;
	v += .011*wave*fine;
	float x = abs(u);
	float drift = .013*sin(TIME*4.58+seed*37.)+.008*sin(TIME*13.2+seed*82.);
	float draft = drift*smoothstep(-.28,.25,v);
	float chill = max(0.,1.-flow);
	float y = (v+.039-draft+.084*chill)*(1.+.62*chill);
	// A narrow tied crown over the incandescent sleeve. The hollow
	// burner collar screens the foot. Keep the jets below the gauze.
	float width = .159+.034*smoothstep(-.296,-.17,y)-.046*smoothstep(.052,.254,y);
	float body = length(vec2((u-draft)*.19/width,y*.606))-.186;
	float blur = .029+min(.15,aa)+.027*stain;
	float core = side*(1.-smoothstep(-blur,blur,body));
	float mantle = side*exp(-9.4*u*u-4.86*y*y);
	float tie = 1.-smoothstep(.011,.017+aa,abs(y-.194));
	float hem = 1.-smoothstep(.012,.029+aa,abs(y+.225));
	float weave = (1.-smoothstep(.004,.017,aa))*cos(y*167.)*cos(u*132.);
	float stem = 1.-smoothstep(.064,.086+aa,x);
	float band = 1.-smoothstep(.039,.054+aa,abs(v+.389));
	float mount = 1.-smoothstep(.136,.171+aa,x);
	float flange = 1.-smoothstep(.208,.224+aa,x);
	float base = mix(stem,mount,smoothstep(-.584,-.461,v));
	float support = side*mix(base,flange,band)*(1.-smoothstep(-.355,-.298+aa,v));
	float rim = exp(-abs(v+.356)*103.)+exp(-abs(v+.423)*92.);
	float brass = .031+.096*exp(-abs(u+.036)*42.)+.38*rim;
	// Hand-blown glass has broad waviness. Ash darkens the hot shoulder
	// under the cowl and the bottom rebate, leaving a clear middle belt.
	float top = tube ? .81 : .69;
	float h = q.y/top;
	float smoke = smoothstep(.27,1.06,h+.23*stain+.16*runoff);
	float foot = smoothstep(.71,1.12,-h+.083*runoff);
	float hood = smoothstep(.77,1.,abs(h));
	float veil = .098+.18*stain+.067*runoff;
	float halo = exp(-4.02*q.y*q.y)*(.11+.19*facing);
	float scatter = (veil+halo)*(1.-.68*smoke-.37*foot);
	float fresnel = pow(1.-facing,4.);
	float sky = smoothstep(.17,.42,2.*q.y*facing*(tube ? .0 : ratio)-eye.y+.053*wave);
	float polish = pow(.5+.5*cos(azimuth*11.+wave+seed),8.)*fine;
	float catchlight = (.071+.23*sky)*(.22+polish)*(.31+fresnel);
	vec3 reflected = vec3(.37,.54,.74)*catchlight;
	float transmission = (1.-.74*hood)*(1.-.59*fresnel)*(1.-.61*smoke-.41*foot);
	float heat = 4.04+2.83*exp(-31.*y*y)-1.84*tie-2.14*hem+.87*weave;
	vec3 fire = mix(tint,sqrt(tint),.51)*core*heat*(1.+drift);
	fire += tint*(1.41*mantle+.53*exp(-13.*u*u-19.*y*y));
	fire = mix(fire,tint*brass,support);
	// A starved flame contracts and goes amber. Sky reflected in the
	// chimney remains steady even when the burner almost dies out.
	vec3 gas = flow*vec3(1.,1.-.23*chill,1.-.43*chill);
	vec3 glass = ((tint*scatter+fire*transmission)*gas+reflected)*(1.-.27*hood);
	float haze = clamp(.32+.22*stain+.51*fresnel+.32*smoke+.41*foot,.31,.91);
	float dense = max(max(core,support),.94*mantle);
	opacity = mix(1.,mix(haze,.997,dense),resolve);
	return mix(tint*.963*gas,glass,resolve);
}

vec3 brume_coach(vec2 p, vec2 extent, vec2 sight, float aa, vec3 tint, vec2 key) {
	// Narrow strips over bills, the clerestory over a railway coach,
	// and individual window lights have very different apertures.
	float span = extent.x/max(.001,extent.y);
	vec2 edge = max(vec2(0.),1.-abs(p));
	float frame = smoothstep(.0,.124+min(.29,aa),min(edge.x,edge.y));
	if (span>19. || span<.053) {
		vec2 strip = span>1. ? p : p.yx;
		float tip = 1.-smoothstep(.78,1.,abs(strip.x));
		float centre = exp(-8.*strip.y*strip.y);
		float side = 1.-smoothstep(.61,.98,abs(strip.y));
		return tint*(.17+tip*(.63*side+2.73*centre));
	}
	float detail = 1.-smoothstep(.083,.31,aa);
	vec2 behind = p-.25*sight;
	vec2 hot = behind-vec2(.61*key.x-.3,.51);
	float lamp = exp(-dot(hot,hot)*3.66);
	float blind = 1.-smoothstep(.04,.17,abs(behind.x-.55+key.y*1.07));
	float drape = .69+.19*cos(15.*p.x+key.x*5.);
	float curtain = smoothstep(.37,.93,abs(p.x)+key.y*.21);
	float shade = mix(1.,drape,curtain*detail);
	float light = (.31+1.12*(p.y*.5+.5)+2.02*lamp)*(.21+.79*frame);
	light *= shade*(1.-.48*blind*(1.-smoothstep(-.04,.57,behind.y)));
	return tint*mix(1.53,light,detail);
}

vec3 lamp_glass(vec3 p, vec3 half_size, vec3 n, vec3 eye, float facing,
		float form, vec2 key, vec3 tint, out float rough, out float opacity, float flow) {
	opacity = 1.;
	vec3 q = p/max(half_size,vec3(.0001));
	float aa = max(.0003,max(length(dFdx(q)),length(dFdy(q))));
	vec3 face = abs(n);
	bool cap = face.y>max(face.z,face.x);
	bool flank = face.x>face.z;
	vec2 st = cap ? q.xz : (flank ? q.zy : q.xy);
	vec2 extent = cap ? half_size.xz : (flank ? half_size.zy : half_size.xy);
	vec2 ray = cap ? eye.xz : (flank ? eye.zy : eye.xy);
	// Residue collects around joints. Compute an explicit footprint in
	// metres so changing chart at a corner never brings in another mip.
	vec2 glass_uv = st*extent*vec2(2.03,.71)+key;
	bool chimney = form<.0 && half_size.y>1.16*half_size.x && half_size.x>.61*half_size.z;
	if(chimney) {
		// Whole turns of the deposit map meet at the mould join. The u
		// coordinate does not switch projection at the forty-five degree line.
		float turns = max(1.,round(half_size.x*6.));
		glass_uv.x = key.x+turns*atan(q.z,q.x+.00001)/TAU;
		glass_uv.y = key.y+p.y*1.13;
	}
	float pixel = max(length(dFdx(p)),length(dFdy(p)));
	float lod = clamp(log2(max(.0001,pixel*1680.)),0.,9.);
	float deposit = textureLod(deposits,glass_uv,lod).r;
	float soot = textureLod(shop_floor,glass_uv*.71,lod).r;
	float height = smoothstep(.33,1.,abs(q.y));
	vec2 scrape = chimney ? glass_uv*vec2(1.,1.76) : mat2(vec2(.74,.22),vec2(-.22,.74))*glass_uv;
	float score = textureLod(scratches,scrape,lod+.63).r;
	float runoff = textureLod(deposits,glass_uv*vec2(3.,.43),lod+.8).r;
	float stain = smoothstep(.043,.53,deposit+.23*score+.24*soot);
	float film = clamp(.203*stain+.119*score+height*(.078+.21*runoff),0.,.67);
	rough = (chimney ? .46 : .283)+.31*film+.106*smoothstep(.08,.39,aa);
	vec3 light;
	if(form==1.){
		light = brume_coach(st,extent,ray,aa,tint,key);
	}else if(form==-1. && half_size.z<.51*half_size.x){
		light = brume_reflector(q.xy,eye.xy,abs(eye.z),aa,tint,stain);
	}else if(form==-1. && half_size.x<.61*half_size.z){
		light = brume_reflector(q.zy,eye.zy,abs(eye.x),aa,tint,stain);
	}else if(form==-2. && half_size.y<.69*half_size.x){
		light = brume_reflector(q.xz,eye.xz,abs(eye.y),aa,tint,stain);
	}else if(half_size.y>half_size.x*1.16){
		light = brume_mantle(q,eye,half_size.x/half_size.y,aa,facing,tint,key.x,stain,runoff,form==-2.,opacity,flow);
	}else{
		// Coloured navigation bulbs and small pilot lights preserve
		// their original signal hue at all distances.
		float hot = pow(facing,6.);
		light = tint*mix(1.84,.21+1.13*facing+4.01*hot,1.-smoothstep(.12,.63,aa));
	}
	return light*(1.-film)*(.938+.118*key.y);
}
