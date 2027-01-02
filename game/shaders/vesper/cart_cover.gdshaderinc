// Centre and footprint of each deployed food cart, in render space.
// All three carts are uploaded together on a block change, including rebases.
uniform vec4 canopies[3];
uniform sampler2D collector_heights : filter_linear, repeat_disable;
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

// InterchangeCourt uses a separate set of covered passages. Keep the
// opening along the ticket hall ridge and the aisles under the skybridges.
float interchange_top(vec2 delta,bool terminal){
	vec2 v=abs(delta);
	bool east=v.x>v.y;
	float run=max(v.x,v.y);
	float side=east ? delta.y*sign(delta.x) : -delta.x*sign(delta.y);
	float cross_m=abs(side);
	bool full=east!=terminal;
	float floors=full ? (terminal || side<.0 ? 2. : 3.) : 1.;
	float half_width=full ? 15.1 : 12.1;
	float along=abs(run-53.);
	if(along<half_width+.303 && abs(cross_m-20.-.61*(floors-1.))<6.425-.61*(floors-1.))
		return .278+4.72*floors;
	if(full && along<3.965 && cross_m<15.303)return 9.1285;
	if(along<half_width+.166 && abs(cross_m-12.367)<1.76)return 3.4165;
	if(!terminal){
		if(abs(v.x-25.4)<4.804 && v.y<12.58)return 6.101;
		if(abs(v.x-25.4)<4.967 && abs(v.y-11.14)<2.437)return 3.7505;
	}else if(v.x<29.08 && v.y<13.5 && v.y>.676){
		if(v.y<1.194)return 11.5795;
		float span=(v.y-.96)/4.18;
		return 11.525-.528*span-.65*max(.0,span-1.)-.65*max(.0,span-2.);
	}
	return .0;
}

// Local and main squares use the same four handed approaches. The base
// of Concourse._place is 12 cm above the asphalt. Resolve each folded wing
// and its raised gutter separately so side views meet the visible mesh.
float shelter_top(vec2 pos,int layout_bits){
	if(layout_bits<=1)return .0;
	vec2 delta=mod(pos,192.)-96.;
	if(layout_bits<16)return interchange_top(delta,layout_bits==3);
	bool east=abs(delta.x)>abs(delta.y);
	int side=east ? (delta.x>0.?1:3) : (delta.y>0.?0:2);
	float hand=(layout_bits & (1<<side))!=0 ? -1. : 1.;
	float across=east ? -delta.y*sign(delta.x) : delta.x*sign(delta.y);
	float run=max(abs(delta.x),abs(delta.y));
	bool outer=layout_bits>=32 && run>52.;
	float width=outer || ((layout_bits+side)&1)!=0 ? 7.2 : 5.4;
	float dx=abs(hand*across-(outer ? -37. : 18.));
	float dz=abs(run-(outer ? 64.8 : 40.));
	if(dx<width+.045 && abs(dz-3.4)<.105)return 4.69;
	if(dx<width && dz<3.4)return max(3.90,3.85235+dz*(.83/3.4));
	if(layout_bits<32 || run>37. || run<20.)return .0;
	// The curved glass varies with the district. Undo each real support's
	// rotation before sampling its triangle heights in the shared atlas.
	vec2 radial=vec2(abs(across)-10.7,run-28.4);
	if(dot(radial,radial)<8.12*8.12){
		int district=layout_bits>>6;
		float s=sign(across);
		float angle=.09*sin(float(side+district)*2.4+s);
		vec2 axis=vec2(cos(angle),sin(angle))*s;
		vec2 point=mat2(axis,vec2(-axis.y,axis.x))*vec2(across-10.7*s,radial.y);
		vec2 tile=vec2(float(district%3),float(district/3));
		vec2 uv=(point/16.5+.5+tile)/vec2(3.,2.);
		float petal=texelFetch(collector_heights,ivec2(uv*vec2(textureSize(collector_heights,0))),0).r;
		if(petal>.0){
			float slope=textureLod(collector_heights,uv,.0).r;
			return abs(slope-petal)<.21 ? slope : petal;
		}
	}
	for(int i=0;i<3;i++){
		vec4 cart=canopies[i];
		vec2 q=abs(pos-cart.xy);
		if(cart.z>.01 && all(lessThan(q,cart.zw))){
			float pitch=cart.z>cart.w ? q.y : q.x;
			return 3.111-.3594*pitch;
		}
	}
	return .0;
}
