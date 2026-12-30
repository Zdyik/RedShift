// The probe volume moves with each furnished unit, even when the ring rotates.
// One trilinear lookup for bounce RGB and static area-light accessibility.
// A normal offset selects free space instead of the inside of a worktop.
uniform sampler3D suite_field : filter_linear, repeat_disable;
uniform bool use_suite_field=false;
vec4 suite_probe(vec3 p, vec3 n) {
	vec3 uv=(p+.079*n+vec3(3.42,0.,2.7))/vec3(6.84,3.6,5.4);
	return textureLod(suite_field,uv,0.);
}
vec3 suite_return(vec4 sample_, vec3 albedo, float metal, vec3 n) {
	// Restore linear units and weight floor bounce more on a downward
	// facing surface. A broad, cool fill balances the warm lamps.
	vec3 bounce=sample_.rgb*(1./2.25);
	vec3 incident=bounce*vec3(1.,.864,.708)*(.83-.34*n.y);
	incident+=vec3(.009,.015,.024)*sample_.a;
	return albedo*(1.-metal)*incident;
}
// Box projection in the room's own axes. The capture is 1.57 m above floor.
vec3 suite_ray(vec3 p, vec3 r){
	vec3 dir=mix(vec3(-1.),vec3(1.),step(vec3(0.),r))*max(abs(r),vec3(.0001));
	vec3 half_span=vec3(3.38,1.79,2.63);
	vec3 dist=(sign(dir)*half_span-clamp(p-vec3(0.,1.79,0.),-half_span,half_span))/dir;
	vec3 hit=p+min(dist.x,min(dist.y,dist.z))*r;
	return normalize(hit-vec3(0.,1.57,1.15)+vec3(.00001));
}
