// Centre and footprint of each deployed food cart, in render space.
// All three carts are uploaded together on a block change, including rebases.
uniform vec4 canopies[3];
float cart_shelter(vec2 point){
	float cover = 0.;
	for(int i=0; i<3; i++){
		if(canopies[i].z<.01) continue;
		vec2 q = abs(point-canopies[i].xy)-canopies[i].zw;
		cover = max(cover,1.-smoothstep(-.24,.17,max(q.x,q.y)));
	}
	return cover;
}

// Both the ground receiver and falling drops use the real handedness of
// the four approaches. Smaller squares have only paired inner roofs.
float canopy_distance(vec2 delta, vec2 octant, int layout_bits){
	if(layout_bits<32) {
		return length(max(abs(octant-vec2(18.,40.))-vec2(5.,2.),vec2(0.)));
	}
	bool east = abs(delta.x)>abs(delta.y);
	int side = east ? (delta.x>0.?1:3) : (delta.y>0.?0:2);
	float hand = (layout_bits & (1<<side))!=0 ? -1. : 1.;
	float across = hand*(east ? -delta.y*sign(delta.x) : delta.x*sign(delta.y));
	vec2 local = vec2(across,octant.y);
	vec2 inner = abs(local-vec2(18.,40.));
	vec2 outer = abs(local-vec2(-37.,64.8));
	return min(length(max(inner-vec2(5.,2.),vec2(0.))),
			length(max(outer-vec2(6.8,2.85),vec2(0.))));
}
