#include "res://shaders/planet_weather.gdshaderinc"

// Millimetre droplets in a local, metre-scaled chart. The first two
// components are slopes, the third is coverage and the last is a narrow
// band where the lower edge of a cap concentrates light on the substrate.
vec3 drop_seed(vec2 id){
	vec3 h=fract(id.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.xxy+h.yzz)*h.zyx);
}

vec4 cap_shape(vec2 q,float aa,float fullness){
	float d=dot(q,q);
	float rim=1.-smoothstep(1.-aa,1.+aa,d);
	float focus=max(.0,-.78*q.y+.22*q.x)*smoothstep(.12,.62,d);
	return vec4(q*vec2(1.,-1.)*inversesqrt(max(.19,1.18-d))*fullness,1.,focus)*rim;
}

vec4 pinned_water(vec2 chart,float pitch,float pixel,float density,float gravity){
	// Break the cell alignment while keeping coordinates attached to the
	// same bit of substrate. The offsets vary slowly across each cap.
	chart+=pitch*.54*sin(chart.yx*(.56/pitch)+vec2(7.,2.));
	vec2 cell=chart/pitch;
	vec2 id=floor(cell);
	vec3 seed=drop_seed(id);
	vec2 q=fract(cell)-.5-(seed.xy-.5)*vec2(.54,.49);
	float size=.039+.163*seed.z*seed.z;
	// Clusters broaden on gentle slopes. Contact line pinning keeps the
	// tops attached while gravity pulls the centre of mass downhill.
	q/=size;
	q.y*=1.-.21*gravity;
	q.x*=1.+gravity*.17*clamp(q.y,-1.,1.);
	float aa=clamp(1.17*pixel/(pitch*size),.05,1.);
	float chance=fract(dot(seed,vec3(1.7,4.3,1.24)));
	// Salt spray and condensation persist under cover. Fresh drops
	// nucleate independently and drain faster on the steep panes.
	float age=fract(seed.y+TIME*(.13+.20*seed.x)*(.63+gravity*.68));
	float fresh=smoothstep(.0,.08,age)*(1.-smoothstep(.61,1.,age));
	float load=density*(.55+.45*planet_weather.y)+.27*fresh*planet_weather.x;
	float weight=smoothstep(chance-.14,chance+.14,load)*(1.-smoothstep(.86,2.,pixel/(pitch*size)));
	return cap_shape(q,aa,.77+.49*seed.z)*weight;
}

// Keep the narrow highlight of the sky aperture separate from the broad
// specular response of corroded metal and porous wood.
vec3 bead_glint(vec3 n,vec3 v,mat3 to_world,vec4 bead){
	vec3 ray=to_world*reflect(-v,n);
	float horizon=smoothstep(-.07,.22,ray.y)*(1.-smoothstep(.34,.69,ray.y));
	float light=(.097+.74*horizon+.24*max(.0,ray.y))*(1.-.20*planet_weather.x+.63*planet_weather.w);
	float fresnel=.021+.979*pow(clamp(1.-dot(n,v),.0,1.),5.);
	return vec3(.72,.86,1.)*(light*(.05+.65*fresnel)*bead.z+.081*bead.w);
}
