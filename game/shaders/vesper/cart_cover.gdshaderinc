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
