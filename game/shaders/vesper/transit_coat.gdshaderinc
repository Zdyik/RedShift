// Three bands of shop windows reflected in a wet surface. Use the block
// width as the period so a floating-origin shift cannot move the highlights.
vec3 night_reflection(vec3 ray, vec3 world, float rough) {
	vec2 grid = fract((world.xz + 96.) / 192.) * 192. - 96.;
	vec2 along = abs(grid.x) < abs(grid.y) ? ray.xz : ray.zx;
	vec2 address = abs(grid.x) < abs(grid.y) ? grid : grid.yx;
	float bank = sign(along.x);
	float run = (13. - bank*address.x) / max(.04,abs(along.x));
	float sky = smoothstep(.02,.85,ray.y);
	vec3 street = vec3(.027,.048,.068) + vec3(.071,.228,.415)*sky;
	// A service alley can lie beyond the avenue's virtual storefront.
	// Discard intersections behind the reflecting point before a negative
	// distance reverses the exponential falloff and overflows HDR.
	if (run <= 0. || run >= 74.) return street;
	vec2 p = vec2(address.y+run*along.y,world.y+run*ray.y);
	float softness = min(1., .056+max(0.,rough)*.58+run*.003);
	// Keep the broad return neutral. The near pass supplies actual shop
	// fronts. A continuous 48 m temperature field survives block rebasing.
	vec3 tint = mix(vec3(.23,.323,.42),vec3(.48,.329,.212),.5+.5*sin(p.x*.13089969+bank));
	float glass = smoothstep(.09,.32,abs(fract(p.x*.32)-.5));
	float floor_band = 1.-smoothstep(.12,.4+softness,abs(fract(p.y*.284)-.5));
	float strip = exp(-abs(p.y-3.49)/(.12+.85*softness));
	float panel = exp(-abs(fract(p.x/12.)-.5)*13./(.47+softness));
	// The closest facade changes at the diagonal of a junction. Let the
	// sky take over there instead of snapping between opposite shop rows.
	float handoff=smoothstep(.0,3.,abs(address.y)-abs(address.x));
	float exposure = handoff*(1.-smoothstep(29.,74.,run));
	float levels = smoothstep(-1.,1.,p.y)*(1.-smoothstep(7.,16.,p.y));
	float detail=1.-smoothstep(.16,.61,softness);
	float shop=.27+.59*mix(.10,panel,detail)+.17*mix(.59,glass,detail)+.97*strip;
	vec3 office=vec3(.295,.288,.267)*mix(.14,floor_band*(.12+.21*glass),detail);
	street += exposure*mix(office,tint*shop,levels);
	return street;
}
