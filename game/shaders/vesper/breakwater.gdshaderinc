// Local metres along the quay and out to sea. Keep the phase periodic
// over one city block so rebasing cannot restart a run of breaking waves.
const float QUAY_K = TAU/192.;
const float BREAKER_RATE = 2.76;

vec3 swell(vec2 p, float t){
	vec2 k = vec2(2.,1.)*QUAY_K;
	vec2 l = vec2(4.,-1.)*QUAY_K;
	float a = dot(p,k)-.847*t;
	float b = dot(p,l)-1.151*t;
	return vec3(.26*k*cos(a)+.16*l*cos(b),.26*sin(a)+.16*sin(b));
}

// The crest moves along the wall. Each column knows when that crest
// made contact, even after the sheet has torn away and become spray.
float quay_phase(float s,float t){
	float x=s*QUAY_K;
	return BREAKER_RATE*t+7.*x+.53*sin(15.*x)+.14*sin(41.*x);
}
float quay_age(float phase){
	return (mod(phase+.72,TAU)-.72)/BREAKER_RATE;
}
float quay_energy(float s,float contact){
	float x=s*QUAY_K;
	float beat=.59*cos(13.*x+3.23*contact)+.37*sin(39.*x-1.81*contact)+.23*sin(87.*x+.79*contact);
	return .36+.64*smoothstep(-.75,.79,beat);
}

// Mean flight of the dense outer lip. The air sheet, rebound, entrained
// bubbles and secondary spray all use the same local impact clock.
float quay_landing(float force){return .54+.43*force;}
float quay_throw(float force){return .26+.64*force;}

// Successive parts of a train peel from the wall at slightly different
// times. Sample once at impact so a detached lip never changes lobes.
vec2 quay_fan(float s,float contact){
	float x=s*QUAY_K;
	float a=sin(96.*x-2.4*contact);
	float b=sin(173.*x+3.1*contact+.74*a);
	float c=cos(319.*x-4.6*contact+.65*b);
	return vec2(.52*a+.31*b+.17*c,.61*b+.39*c);
}

// Effective travel time and footprint for the first collision of the
// dense outer rim. The bore follows the average of these trajectories.
vec2 quay_hit(float force,vec2 fan){
	return vec2(quay_landing(force)+.054*fan.x,
		quay_throw(force)*(.99+.14*fan.y+.088*fan.x));
}

// Return height and both directional derivatives (along, outward, up).
// Age and force change *along* the wall. Derivatives are zero when the
// caller only needs the level, e.g. tracing the waterline at the lens.
vec3 quay_charge(float d,float age,float force,float da,float df){
	vec3 h=vec3(0.);
	if(d>5.)return h;
	// A broad ridge steepens as it comes ashore. The water takes longer
	// to drain down the face than it did to compress against the wall.
	float clock=age-.143+.114*d;
	float rate=clock<0.?2.53:1.74;
	float u=clock*rate;
	if(abs(u)<1.){
		float shoulder=1.-u*u;
		float pulse=shoulder*shoulder;
		float slope=-4.*u*rate*shoulder;
		float lift=.81*exp(-d*2.36);
		float build=clamp((age+.26)*5.,.0,1.);
		h=lift*vec3(df*pulse+force*da*slope,force*(.114*slope-2.36*pulse),force*pulse);
		h*=build*build*(3.-2.*build);
		h.x+=lift*force*pulse*da*30.*build*(1.-build);
	}
	// The falling curtain excavates a short trough behind its travelling
	// bow. The packet starts at the landing line, not at the wall.
	float post=age-quay_landing(force);
	if(post>-.15 && post<.98){
		float travel=d-quay_throw(force)-1.54*post;
		float q=travel-.145;
		float ridge=.183*exp(-10.*q*q);
		float hole=-.132*exp(-14.*(q+.35)*(q+.35));
		float y=ridge+hole;
		float slope=-20.*q*ridge-28.*(q+.35)*hole;
		float tick=post-.112;
		float rate2=tick<0.?3.86:1.19;
		float j=clamp(tick*rate2,-1.,1.);
		float envelope=1.-j*j;
		float decay=envelope*envelope;
		float dt=da-.43*df;
		float drift=-.64*df-1.54*dt;
		h.x+=decay*(force*slope*drift+df*y)-force*y*4.*j*rate2*envelope*dt;
		h.yz+=force*decay*vec2(slope,y);
	}
	return h;
}

// Short-crested wind sea. Evaluate an inverse horizontal phase shift
// instead of moving vertices through the quay. Crest compression is
// positive. x/y are exact slopes, z is the displaced surface level.
vec4 wind_sea(float s,float d,float t){
	if(d<=.12 || d>=49.)return vec4(0.);
	vec4 k=QUAY_K*vec4(4.,21.,-38.,71.);
	vec4 l=QUAY_K*vec4(15.,31.,58.,101.);
	vec4 theta=k*s+l*d+vec4(2.24,3.47,4.72,6.29)*t+vec4(.5,2.4,1.56,4.13);
	vec4 compression=cos(theta);
	vec4 phase=theta+.46*sin(theta);
	// Taper the high frequencies first on the sparse outer mesh.
	vec4 width=vec4(26.,12.,8.,8.);
	vec4 u=clamp((vec4(d)-vec4(23.,17.,13.,10.))/width,.0,1.);
	vec4 fade=1.-u*u*(3.-2.*u);
	vec4 amplitude=vec4(.187,.147,.076,.045);
	vec4 slope=-amplitude*fade*sin(phase)*(1.+.46*compression);
	vec4 h=amplitude*(cos(phase)+.224);
	float gate=clamp((d-.12)/2.48,.0,1.);
	float scale=gate*gate*(3.-2.*gate);
	float level=dot(h,fade);
	float across=dot(slope,l)-dot(h,6.*u*(1.-u)/width);
	float squeeze=dot(vec4(.16,.22,.24,.19)*fade,compression);
	return vec4(dot(slope,k),across,level,squeeze)*scale
		+vec4(0.,level*6.*gate*(1.-gate)/2.48,0.,0.);
}

// Incoming, obliquely reflected and cross seas. Omega^2/g sets the
// incoming wave number. Compression at the wall raises a narrow bore.
float quay_level(float s,float d,float t){
	float phase=quay_phase(s,t);
	float age=quay_age(phase);
	float front=phase+.742*d;
	float reflected=phase-.742*d-.27;
	float cross_wave=13.*QUAY_K*s+3.23*t+.973*d;
	float water=.307*cos(front)+.063*cos(2.*front)+.179*cos(reflected)+.108*cos(cross_wave);
	water+=.051*cos(34.*QUAY_K*s-1.63*d+4.36*t)+.042*cos(57.*QUAY_K*s+2.94*d-5.84*t);
	return water+quay_charge(d,age,quay_energy(s,t-age),.0,.0).z+wind_sea(s,d,t).z;
}

// A shared moving ridge for the dense roll and its airborne parcels.
const vec2 SEA_RIDGE=vec2(-38.,58.)*QUAY_K;
const float SEA_RATE=4.72;
const float SEA_OFFSET=1.56;

const vec2 FOAM_DRIFT=vec2(.48,-1.24);

float crest_strength(vec2 sd,float h,float t){
	float compression=wind_sea(sd.x,sd.y,t).w;
	return smoothstep(.065,.54,compression+.18*h)*smoothstep(-.41,.22,h)
		*smoothstep(.62,2.54,sd.y)*(1.-smoothstep(13.,15.8,sd.y));
}

// A single phase line is too straight. Follow the local slope of the
// intersecting shorter trains to find the raised side of this ridge.
// Sample the same displaced line at launch for detached parcels.
vec2 breaking_site(vec2 sd,float t){
	float phase=sd.x*QUAY_K;
	float front=quay_phase(sd.x,t)+.742*sd.y;
	// Follow the maximum of the crossed wave trains. The local curvature
	// of the short ridge limits the distance to the neighbouring shoulder.
	vec2 slope=wind_sea(sd.x,sd.y,t).xy;
	float drift=dot(slope,-normalize(SEA_RIDGE))+.18*sin(front);
	float shift=.27*drift*inversesqrt(.27+drift*drift);
	shift+=.039*sin(phase*176.-t*3.16)+.016*sin(phase*411.+t*5.12);
	return sd+normalize(-SEA_RIDGE)*shift;
}
