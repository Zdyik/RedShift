// Absolute block addresses survive origin shifts. Each row is a real
// foot contact: position, time left, speed; heading, sole moisture, floor Y.
uniform vec4 steps[8];
uniform vec4 stride[8];
uniform bool has_steps=false;
const float FOOT_LIFE=5.2;

// XY are surface slopes, Z is a thin transferred film, W is broken water
// on the leading edge. The tread dries from its outer edges towards the heel.
vec4 disturb_water(vec2 address,float elevation,float pixels,float standing,float coarse){
	vec4 outflow=vec4(0.);
	for(int i=0;i<8;i++){
		vec4 origin=steps[i];
		if(origin.z<=0.) continue;
		vec2 r=address-origin.xy;
		float d2=dot(r,r);
		if(d2>1.17) continue;
		vec4 sole=stride[i];
		if(abs(elevation-sole.w)>.056 || sole.z<.017) continue;
		float t=FOOT_LIFE-origin.z;
		float impulse=origin.w*sole.z;
		vec2 local=vec2(dot(r,vec2(sole.y,-sole.x)),dot(r,sole.xy));
		float radius=sqrt(d2);
		float depth=max(standing,.35*sole.z);
		if(t<1.18 && depth>.045){
			// A fast pressure front and a slower return train. The swept
			// forefoot pushes the leading wave slightly ahead of the heel.
			vec2 u=r-sole.xy*(.084+.025*t);
			float d=length(u);
			// A long sole pushes a bow wave. Patches of exposed grit
			// break up the advancing edge in shallower parts of the pool.
			d-=.047*abs(dot(sole.xy,u))/max(.09,d);
			d+=.035*(coarse-.52)*(1.-.67*standing);
			float front=d-.086-t*(.52+.48*origin.w);
			float broad=sin(56.*front)*exp(-abs(front+.024)*15.);
			float tail=d-.061-t*.51;
			float ring=sin(91.*tail)*exp(-abs(tail+.04)*16.);
			float decay=(1.-smoothstep(.07,1.18,t))*sqrt(depth)*impulse;
			vec2 ray=u/max(.021,length(u));
			outflow.xy+=ray*(.69*broad+.39*ring)*decay;
			outflow.w+=(max(.0,broad)+.32*max(.0,-ring))*decay*(.43+coarse);
		}
		if(radius>.47) continue;
		float dampness=sole.z*(1.-smoothstep(.48,FOOT_LIFE,t));
		float erosion=(1.-dampness)*.013+.008*(coarse-.57);
		float toe=length(vec2(local.x*.95,(local.y-.07)*.57))-.063;
		float heel=length(vec2(local.x,(local.y+.091)*.82))-.058;
		float edge=min(toe,heel)+erosion;
		float outline=1.-smoothstep(-.006,.009+pixels,edge);
		float tread=abs(fract((local.y+.51*abs(local.x))*28.)-.5);
		float grip=smoothstep(.069,.137+pixels*15.,tread);
		float bridge=1.-smoothstep(.019,.04,abs(local.x));
		float mark=outline*(.23+.77*max(grip,bridge));
		float rim=1.-smoothstep(.0,.009+pixels,abs(edge-.009));
		// Detached droplets leave short-lived, irregular specks around
		// the shoe. The footprint itself persists past the last ripple.
		vec2 cell=r*31.;
		vec2 seed=hash22(floor(cell)+sole.xy);
		float spot=length(fract(cell)-.29-.42*seed);
		float fleck=1.-smoothstep(.08,.29+pixels*12.,spot);
		float spray=fleck*smoothstep(.52,.91,seed.x)*smoothstep(.065,.118,radius)
			*(1.-smoothstep(.131,.42,radius))*(1.-smoothstep(.17,2.4,t));
		float bead=max(mark+.47*rim,spray);
		outflow.z=max(outflow.z,dampness*bead);
		vec2 normal=r/max(radius,.016);
		outflow.xy+=normal*rim*sign(edge-.009)*dampness*.12;
		outflow.w+=(.084*rim*max(.0,normal.x+.28*normal.y)+.112*spray)*dampness;
	}
	return outflow*(1.-smoothstep(.009,.036,pixels));
}
