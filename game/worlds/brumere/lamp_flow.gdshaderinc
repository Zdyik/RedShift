// The outer rim of each lantern sheds water 3.396 m above a single
// plank. Share the arrival clock between the airborne drop and the film.
const float SHED_HEIGHT=3.396;
vec2 arrival_clock(vec2 p,float t){
	float index=clamp(round((p.y-1.)*.05),.0,4.);
	float code=fract(index*.71+sign(p.x)*.39);
	float period=2.04+code*1.74;
	return vec2(mod(t+period*fract(index*.381+code),period),period);
}
