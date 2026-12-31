// Local geometry of one impact. Distances in metres for a large rain drop,
// time in seconds. For larger clumps, scale x by L and t by sqrt(L) so
// detached drops still fall at g. The main sheet and the jet never swap.
#include "res://shaders/drop_timing.gdshaderinc"

vec3 drop_ellipsoid(vec2 axis, float v, float r, float stretch, out vec3 n){
	float lat=PI*(v-.5);
	float side=cos(lat);
	n=normalize(vec3(axis.x*side,sin(lat)/stretch,axis.y*side));
	return vec3(axis.x*side,sin(lat)*stretch,axis.y*side)*r;
}

// xy stores angle and meridian parameter. z selects a disconnected sheet.
// A zero mask collapses the whole part to a single point in the caller.
vec3 drop_shape(vec3 uvw, float t, float seed, float film, out vec3 n, out float mask){
	float a=uvw.x;
	float v=uvw.y;
	float id=uvw.z;
	vec2 dir=vec2(cos(a),sin(a));
	vec2 lean=drop_lean(seed);
	n=vec3(0.,1.,0.);
	mask=0.;
	vec3 p=vec3(0.);
	if(id<.5){
		if(t<0. || t>=.060)return p;
		// Advancing rim with seven uneven fingers and a rolled edge.
		float life=t/.060;
		float rise=smoothstep(.0,.013,t)*(1.-smoothstep(.014,.060,t));
		float phase=7.*(a-seed*TAU);
		float lobe=.5+.5*cos(phase);
		float finger=lobe*lobe*(.74+.26*sin(3.*a+.8));
		float tip=smoothstep(.38,1.,v);
		float roll=smoothstep(.71,1.,v);
		float r=.003+.018*sqrt(life);
		float outer=.0045*v*v-.0015*roll+.0018*finger*tip;
		float h=(.008+.008*finger*tip)*rise*(.57+.43*film);
		p.xz=dir*(r+outer*rise+.0008*sin(4.*a+2.)*v);
		p.y=(h+.0014)*v-.0014;
		float slope=.010*v-.011*roll+.004*finger;
		vec2 bent=dir+vec2(-dir.y,dir.x)*(.22*sin(phase)*tip);
		n=normalize(vec3(bent.x,-slope*rise/max(.001,h),bent.y));
		mask=smoothstep(.0,.002,t)*(1.-smoothstep(.039,.060,t));
	}else if(id<1.5){
		if(t<.026 || t>=.122)return p;
		// The receding crater converges to a broad foot, then a narrow
		// neck. The cap continues upwards after the column recoils.
		float up=smoothstep(.026,.071,t);
		float down=smoothstep(.062,.122,t);
		float h=.0216*up*(1.-down)*mix(.24,1.,smoothstep(.0,.32,film));
		float neck=smoothstep(.047,PINCH,t)*(1.-smoothstep(PINCH,.086,t));
		float foot=1.-v;
		float widening=.012*pow(foot,6.)+.0026*foot*foot;
		float throat=smoothstep(.54,.94,v);
		float r=(.00155+widening-.00125*neck*throat)*(1.-.58*down);
		r*=1.-smoothstep(.916,1.,v);
		r*=1.+(.024+.046*foot)*sin(a*3.+14.*v+seed);
		p.y=(h+.0008)*v-.0008;
		p.xz=dir*r+lean*v*h;
		float slope=.072*pow(foot,5.)+.0052*foot+.0031*neck*throat+.021*smoothstep(.915,1.,v);
		n=normalize(vec3(dir.x,slope/(h+.001)-dot(dir,lean),dir.y));
		mask=smoothstep(.026,.035,t)*(1.-smoothstep(.098,.121,t));
	}else if(id<2.5){
		if(t<.045 || t>TIP_RETURN+.006)return p;
		float flight=max(.0,t-PINCH);
		float pos=TIP_Y+flight*(TIP_V-4.905*flight);
		float size=smoothstep(.045,.062,t);
		float stretch=1.+.44*exp(-flight*49.)*cos(flight*248.);
		p=drop_ellipsoid(dir,v,.00254*size,stretch,n);
		float stem=.0216*smoothstep(.026,.071,t)*(1.-smoothstep(.062,.122,t));
		p.y+=t<PINCH ? stem : pos;
		p.xz+=lean*(t<PINCH ? stem : TIP_Y+.075*flight);
		mask=size*smoothstep(.32,.53,film)*smoothstep(-.002,.001,pos);
	}else if(id>3.5){
		// Each satellite starts at one actual crest of the lip. Stagger
		// the launch rather than emitting a simultaneous spherical burst.
		float theta=(id-4.)*TAU/7.+seed*TAU;
		vec2 radial=vec2(cos(theta),sin(theta));
		float strength=.74+.26*sin(3.*theta+.8);
		float start=.008+.006*(1.-strength);
		float flight=t-start;
		if(flight<.0 || flight>.149)return p;
		float vy=.24+.34*strength;
		float height=(.008+.008*strength)*(.57+.43*film)*smoothstep(.0,.013,start)+flight*(vy-4.905*flight);
		float travel=.006+.018*sqrt(start/.060)+flight*(.31+.27*sin(theta*2.+1.));
		p=drop_ellipsoid(dir,v,.00055+.00078*strength,1.+abs(vy-9.81*flight)*.72,n);
		p.xz+=radial*travel;
		p.y+=height;
		mask=smoothstep(.0,.003,flight)*smoothstep(-.001,.001,height);
	}
	return p;
}
