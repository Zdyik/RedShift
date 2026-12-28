// Wear is fixed in metres on the finished part. A streak has two ends,
// variable depth and a chipped keeper edge. Footprint suppresses shimmer.
float rub_lines(vec2 p, float px){
	vec2 cells=p*vec2(4.2,22.);
	vec2 id=floor(cells);
	vec2 seed=hash22(id);
	vec2 t=fract(cells)-.5;
	float y=t.y+(seed.y-.5)*t.x*.62;
	float narrow=(1.-smoothstep(.004,.026+px*16.,abs(y)))*.002/(.002+px);
	return narrow*(1.-smoothstep(.12,.44,abs(t.x)))*smoothstep(.53,.85,seed.x);
}
// Broken, overlapping tide marks are in the finish alone. There is no
// persistent static shadow or dark disc when a drink is picked up.
float rubbed_ring(vec2 p, float radius, float px){
	float drying=vnoise2(p*43.+vec2(6.,8.));
	float d=abs(length(p)-radius+.0014*(drying-.5));
	return (1.-smoothstep(.001,.0034+px,d))*smoothstep(.27,.63,drying)*.009/(.009+px);
}
