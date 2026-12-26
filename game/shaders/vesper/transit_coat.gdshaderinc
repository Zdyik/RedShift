// Three bands of shop windows reflected in a wet surface. Use the block
// width as the period so a floating-origin shift cannot move the highlights.
vec3 night_reflection(vec3 ray, vec3 world, float rough) {
	vec2 grid = fract((world.xz + 96.) / 192.) * 192. - 96.;
	vec2 along = abs(grid.x) < abs(grid.y) ? ray.xz : ray.zx;
	vec2 address = abs(grid.x) < abs(grid.y) ? grid : grid.yx;
	float bank = sign(along.x);
	float run = (13. - bank*address.x) / max(.04,abs(along.x));
	vec2 p = vec2(address.y+run*along.y,world.y+run*ray.y);
	float softness = min(1., .056+rough*.58+run*.003);
	float site = floor(p.x / 12.);
	vec3 tint = mix(vec3(.115,.596,1.),vec3(1.,.099,.041),.5+.5*sin(site*5.2+bank));
	float glass = smoothstep(.09,.32,abs(fract(p.x*.32)-.5));
	float floor_band = 1.-smoothstep(.12,.4+softness,abs(fract(p.y*.284)-.5));
	float strip = exp(-abs(p.y-3.49)/(.12+.85*softness));
	float panel = exp(-abs(fract(p.x/12.)-.5)*13./(.47+softness));
	float sky = smoothstep(.02,.85,ray.y);
	float exposure = 1.-smoothstep(29.,74.,run);
	vec3 street = vec3(.027,.048,.068) + vec3(.071,.228,.415)*sky;
	float levels = smoothstep(-1.,1.,p.y)*(1.-smoothstep(7.,16.,p.y));
	street += exposure * tint * (levels * (.27+.59*panel+glass*.17+1.52*strip)
			+ floor_band * (.12 + .21*glass) * (1.-levels));
	return street;
}
