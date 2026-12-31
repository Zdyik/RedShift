// The probe volume moves with each furnished unit, even when the ring rotates.
// One trilinear lookup for bounce RGB and static area-light accessibility.
// A normal offset selects free space instead of the inside of a worktop.
uniform sampler3D suite_field : filter_linear, repeat_disable;
uniform bool use_suite_field=false;
// The side diffuser in relay_floorplate._room ends 50 cm short of each
// corner. Integrate a thin downward emitter over its visible length. For
// the perpendicular planes the integrand is inset * drop / distance^4.
vec3 suite_wall_wash(float inset, float height, float along, float half_run) {
	float drop=max(3.436-height,0.);
	float r2=inset*inset+drop*drop;
	vec2 ends=vec2(half_run-.5)+vec2(along,-along);
	vec2 u=ends*inversesqrt(ends*ends+vec2(r2));
	// Approximate the normalised antiderivative 2*(asin(u)+u*sqrt(1-u*u))/pi.
	vec2 coverage=u*(1.27324-.27324*u*u);
	float extent=.5*(coverage.x+coverage.y);
	float direct=inset*drop*inversesqrt(r2)/r2*extent;
	// Timber trim masks grazing rays. Reflected light from the lower
	// panelling is warmer and loses sky access at the two returns.
	float reveal=smoothstep(.045,.21,drop);
	float corner=smoothstep(.025,.53,half_run-abs(along));
	float bounce=exp2(-1.31*max(height-.92,0.))*(.49+.51*corner);
	return vec3(1.,.74,.49)*(.48*direct*reveal)+vec3(.084,.042,.021)*bounce;
}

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
