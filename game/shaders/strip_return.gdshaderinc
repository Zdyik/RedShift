// Light reflected FROM the socket and its neighbouring surfaces. Positions
// are in the receiver's rigid frame. No screen-space halo, no per-chip lights.
uniform int strip_count = 0;
uniform vec4 strip_start[6]; // start, source radius
uniform vec4 strip_end[6];   // end, receiver range
uniform vec3 strip_rgb[6];   // linear

// Integral of max(0, N.(D + tU)) / (D² + t² + radius²)^(3/2) along a
// finite segment. D is perpendicular to U. Clip the integral to the horizon.
float strip_irradiance(vec2 t, float normal_d, float normal_u, float d2) {
	if (abs(normal_u) > .0001) {
		float edge = clamp(-normal_d/normal_u,t.x,t.y);
		if (normal_u > .0) t.x = edge;
		else t.y = edge;
	}
	vec2 area = (normal_d*t/d2-normal_u)*inversesqrt(t*t+d2);
	return max(.0,area.y-area.x);
}
vec3 strip_return(vec3 p, vec3 n, vec3 eye, vec3 base, float metal, float rough) {
	vec3 total=vec3(0.);
	vec3 ray=reflect(-eye,n);
	vec3 f0=mix(vec3(.038),base,metal);
	vec3 fresnel=mix(f0,vec3(1.),pow(1.-clamp(dot(n,eye),0.,1.),5.));
	for(int i=0;i<strip_count;i++){
		vec3 dir=strip_end[i].xyz-strip_start[i].xyz;
		float len=max(length(dir),.0005);
		dir/=len;
		vec3 a=strip_start[i].xyz-p;
		float lo=dot(a,dir);
		vec2 t=vec2(lo,lo+len);
		vec3 d=a-lo*dir;
		float rho=strip_start[i].w;
		float reach=strip_end[i].w;
		float dist2=dot(d,d);
		float end_distance=clamp(.0,t.x,t.y);
		float r2=dist2+end_distance*end_distance;
		if(r2>=reach*reach) continue;
		float cut=1.-smoothstep(.23*reach,reach,sqrt(r2));
		float area=rho*strip_irradiance(t,dot(n,d),dot(n,dir),dist2+rho*rho);
		// Closest point on the finite tube to the ideal reflection ray.
		// Include apparent angular width, so the highlight broadens near
		// the lens and tapers at its physical ends.
		float c=dot(dir,ray);
		float hit=clamp(c*dot(ray,d)/max(.0001,1.-c*c),t.x,t.y);
		vec3 from_surface=d+hit*dir;
		float inv=inversesqrt(max(.0000001,dot(from_surface,from_surface)));
		vec3 l=from_surface*inv;
		float angle2=max(.0,2.-2.*dot(l,ray));
		float apparent=min(1.,rho*inv);
		float alpha=max(.026,rough*rough);
		float w2=alpha*alpha*2.+apparent*apparent;
		float response=w2/(angle2+w2);
		float spec=response*response*min(1.,apparent*inversesqrt(w2))*smoothstep(.0,.26,dot(n,l));
		total+=strip_rgb[i]*cut*(base*(1.-.87*metal)*area+spec*fresnel*1.55);
	}
	return total;
}
