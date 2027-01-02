// One neighbourhood, shared by the falling drops, their rebounds and
// the pavement. Indices are render-space blocks after each origin shift.
uniform int roofs[9];
uniform int road_cover[9];
uniform sampler2D ramp_heights : filter_linear, repeat_disable;
uniform vec2 rain_block;

int street_at(vec2 p){
	ivec2 index=ivec2(clamp(floor(p/192.)-rain_block+1.,vec2(0.),vec2(2.)));
	return roofs[index.y*3+index.x];
}

int road_at(vec2 block_pos){
	vec2 id=block_pos-rain_block+1.;
	if(any(lessThan(id,vec2(.0))) || any(greaterThan(id,vec2(2.))))return 0;
	return road_cover[int(id.y)*3+int(id.x)];
}

// The low crossing follows the same two-metre chords as motor_bridge.
float bridge_knot(float s){
	if(s<=16.)return 6.4;
	if(s<48.)return 6.4-.00125*(s-16.)*(s-16.);
	if(s<=96.)return 1.28+.08*(96.-s);
	return .00125*(128.-s)*(128.-s);
}

// Meridian's two 60 degree curves enclose a straight tangent.
float rail_offset(vec2 q,int kind){
	if(kind==0)return 192.;
	if(kind==1)return abs(q.y);
	if(kind==2)return abs(192.-q.y);
	if(kind==4)q.y=192.-q.y;
	float r=96.*(sqrt(3.)-1.);
	vec2 t=vec2(.5,.8660254);
	vec2 u=q-r*t.yx;
	float station=dot(u,t);
	if(station<.0)return abs(length(q-vec2(.0,r))-r);
	if(station>2.*r)return abs(length(q-vec2(192.,192.-r))-r);
	return abs(dot(u,vec2(t.y,-t.x)));
}

float ramp_height(vec2 q,int slot,bool interpolate){
	ivec2 tile=ivec2(slot%3,slot/3);
	vec2 uv=(q/192.+vec2(tile))/vec2(3.,5.);
	// Use the original footprint even on the last texel of a flyover.
	// Interpolate centimetre-scale slopes, never across a split level.
	ivec2 grid=textureSize(ramp_heights,0);
	float h=texelFetch(ramp_heights,min(ivec2(uv*vec2(grid)),grid-ivec2(1)),0).r;
	if(h<=.0 || !interpolate)return h;
	float slope=textureLod(ramp_heights,uv,.0).r;
	return abs(slope-h)<.06 ? slope : h;
}

float road_top(vec2 pos,bool interpolate){
	vec2 block_pos=floor(pos/192.);
	vec2 q=mod(pos,192.);
	int own=road_at(block_pos);
	float track=rail_offset(q,(own>>8)&7);
	if(q.y<6.4)track=min(track,rail_offset(q+vec2(.0,192.),(road_at(block_pos-vec2(.0,1.))>>8)&7));
	if(q.y>185.6)track=min(track,rail_offset(q-vec2(.0,192.),(road_at(block_pos+vec2(.0,1.))>>8)&7));
	if(track<6.4){
		// SkyrailSpan._girder: bare slab, twin beds and their metal rails.
		float bed=abs(track-2.96);
		if(abs(bed-1.18)<.095)return 58.296;
		if(abs(bed-1.18)<.22)return 58.245;
		if(bed<1.84)return 58.085;
		if(abs(track-6.22)<.16)return 58.565;
		return abs(track-5.38)<.54 ? 58.0175 : 57.895;
	}
	float top=.0;
	int cross_slot=(own>>11)&7;
	if(cross_slot>0)top=ramp_height(q,9+cross_slot-1,interpolate);
	vec2 edge=min(q,192.-q);
	// Split decks let rain down the central slot to the collector below.
	if(edge.x<15.4){
		int ns=road_at(block_pos+vec2(step(96.,q.x),.0));
		float reach=12.62+((ns&16384)!=0?2.78*smoothstep(.0,72.,edge.y):.0);
		if((ns&1)!=0 && edge.x<reach)top=max(top,edge.x>=.12 ? 46.65 : 36.6);
	}
	if(edge.y<8.91){
		vec2 row=block_pos+vec2(.0,step(96.,q.y));
		int flags=road_at(row);
		if((flags&2)!=0)top=max(top,edge.y>=.12 ? 29.45 : 22.6);
		if(edge.y<1.665 && (flags&4)!=0)top=max(top,edge.y>1.255 ? 12.475 : 12.33);
		if(edge.y<7.90 && top<6.4){
			float s=(flags&8)!=0?q.x:((road_at(row+vec2(1.,.0))&8)!=0?192.-q.x:192.);
			if(s<128.){
				float x=floor(s*.5)*2.;
				top=max(top,mix(bridge_knot(x),bridge_knot(x+2.),(s-x)*.5));
			}
		}
	}
	int layer=(own>>4)&15;
	if(layer>0)top=max(top,ramp_height(q,layer-1,interpolate));
	return top;
}

bool below_road(vec3 wp){
	if(wp.y>=58.565)return false;
	float top=road_top(wp.xz,wp.y>.13);
	return top>.0 && wp.y<top;
}
