// A screen-reading water material runs after opaque GI. The indirect
// specular stored at that pixel belongs to the bed or pier behind it.
// Resolve only the surface's environment term here. Keep direct lighting,
// shadowing, underwater transmission and atmospheric fog in their own paths.
uniform vec3 water_fill = vec3(.3,.34,.37);

// Fractions of the diffuse hemisphere and the missed reflection covered
// by an upright support. Measure everything relative to the wave height.
uniform float water_contacts : hint_range(0.,1.) = 1.;

vec2 cylinder_cover(vec2 p, float radius, float top, vec3 direction, float footprint) {
	float distance_m = max(radius,length(p));
	float gap = distance_m-radius;
	if (gap>=4.*radius || top<=0.) return vec2(0.);
	float fade = 1.-smoothstep(2.*radius,4.*radius,gap);
	// Half the azimuth occupied by the pile, weighted by the top elevation.
	float angular = asin(min(1.,radius/distance_m));
	float blocked = angular/PI*(top*top)/(top*top+gap*gap);
	// Finite cylinder. Integrate a soft edge only over the ray footprint.
	vec2 dir = direction.xz/max(.0001,length(direction.xz));
	float forward = -dot(p,dir);
	float side = abs(dot(p,vec2(-dir.y,dir.x)));
	float span = max(.0,forward-sqrt(max(.0,radius*radius-side*side)));
	float aa = clamp(footprint,.004,.32*radius);
	float hit = smoothstep(0.,aa,forward)*(1.-smoothstep(radius-aa,radius+aa,side));
	hit *= 1.-smoothstep(top-aa,top+aa,span*direction.y/max(.001,length(direction.xz)));
	return fade*vec2(blocked,hit);
}

vec3 water_environment(vec3 direction, vec3 normal_w, float nv, float rough, float spec, vec3 base, vec4 hit, vec2 cover) {
	float r = clamp(rough, .0, 1.);
	float f0 = .16*spec*spec;
	float f90 = min(1.,50.*f0);
	// Fresnel averaged over an increasingly broad lobe at grazing angles.
	float edge = pow(1.-clamp(nv,0.,1.),5.);
	float fresnel = mix(f0,f90,edge/(1.+r*r*(2.8+6.*edge)));
	vec3 sample_dir = normalize(mix(direction,normal_w,r*r));
	vec3 environment = surface_sky(sample_dir,true);
	// A confirmed screen hit already carries the colour of the support.
	// Occlude the missing-sky term only, allowing for diffuse return.
	cover *= water_contacts;
	environment *= 1.-.78*mix(cover.y,cover.x,r);
	vec3 incoming = mix(environment,hit.rgb,clamp(hit.a,0.,1.));
	return incoming*fresnel + water_fill*base*(1.-fresnel)*(1.-.84*cover.x);
}
