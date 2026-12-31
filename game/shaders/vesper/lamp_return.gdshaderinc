// Finite line approximation for nearby diffusers.  The direct-light pass
// handles the cast pool on the road. This short-range correction resolves
// details closer to the source than the street lamps' shadow bias.
uniform int strip_count = 0;
uniform vec4 strip_packet[36]; // centre/radius, half-vector/1/L², colour/reach

vec3 strip_return(vec3 point,vec3 eye,vec3 normal,vec3 base,float rough,float metal) {
	vec3 light = vec3(0.);
	vec3 ray = reflect(-eye,normal);
	vec3 specular = mix(vec3(.048),max(vec3(.062),base),metal);
	for(int i=0;i<strip_count;i++) {
		vec4 lamp=strip_packet[3*i];
		vec4 axis=strip_packet[3*i+1];
		vec4 energy=strip_packet[3*i+2];
		vec3 origin = lamp.xyz-point;
		float t = -dot(origin,axis.xyz)*axis.w;
		vec3 l = origin+axis.xyz*clamp(t,-1.,1.);
		float d2 = dot(l,l);
		if(d2>energy.w*energy.w) continue;
		float r = lamp.w;
		float facing = dot(normal,l);
		if(facing < -r) continue;
		float d = sqrt(d2+r*r);
		vec3 lateral = origin+axis.xyz*t;
		float h2 = dot(lateral,lateral)+r*r;
		// Endpoints bound the projected angle even beyond the end caps.
		vec2 ends = vec2(1.-t,1.+t);
		vec2 sines = ends*inversesqrt(ends*ends+h2*axis.w);
		float cover = .5*(sines.x+sines.y)*r*inversesqrt(h2);
		float ndl = clamp((facing+r*.74)/d,.0,1.);
		float reach = 1.-smoothstep(.49,1.,d/energy.w);
		// The highlight slides along the tube as the player moves.
		float slope = dot(ray,axis.xyz);
		float u = (t+dot(ray,origin)*slope*axis.w)/max(.001,1.-slope*slope*axis.w);
		vec3 to_lamp = origin+axis.xyz*clamp(u,-1.,1.);
		float front = max(0.,dot(ray,to_lamp));
		vec3 miss = to_lamp-front*ray;
		float width = r+rough*rough*front;
		float lobe = width*width/(width*width+dot(miss,miss));
		float highlight = lobe*lobe*(r/width)*smoothstep(.0,r,front);
		light += energy.rgb*reach*ndl*(base*(1.55-.82*metal)*cover+
			specular*(2.85*highlight+.43*cover));
	}
	return light;
}

vec3 nearby_strips(vec3 p,vec3 eye,vec3 n,mat4 inv_view,vec3 base,float rough,float metal) {
	if(strip_count==0 || dot(p,p)>400.) return vec3(0.);
	return strip_return((inv_view*vec4(p,1.)).xyz,mat3(inv_view)*eye,
		mat3(inv_view)*n,base,rough,metal);
}
