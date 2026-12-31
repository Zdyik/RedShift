#include "res://shaders/vesper/cart_cover.gdshaderinc"
uniform int roofs[9];
uniform int road_cover[9];
uniform sampler2D ramp_heights : filter_nearest, repeat_disable;
uniform vec2 rain_block;
uniform vec4 bulb_tint : source_color;

int street_at(vec2 p){
	ivec2 index = ivec2(clamp(floor(p/192.)-rain_block+1.,vec2(0.),vec2(2.)));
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
bool below_track(vec2 q,int kind){
	if(kind==0)return false;
	if(kind==1)return abs(q.y)<6.4;
	if(kind==2)return abs(192.-q.y)<6.4;
	if(kind==4)q.y=192.-q.y;
	float r=96.*(sqrt(3.)-1.);
	vec2 t=vec2(.5,.8660254);
	vec2 u=q-r*t.yx;
	float station=dot(u,t);
	if(station<.0)return abs(length(q-vec2(.0,r))-r)<6.4;
	if(station>2.*r)return abs(length(q-vec2(192.,192.-r))-r)<6.4;
	return abs(dot(u,vec2(t.y,-t.x)))<6.4;
}

float ramp_height(vec2 q,int slot){
	ivec2 tile=ivec2(slot%3,slot/3);
	vec2 uv=(q/192.+vec2(tile))/vec2(3.,5.);
	return textureLod(ramp_heights,uv,.0).r;
}

bool below_road(vec3 wp){
	if(wp.y>=58.)return false;
	vec2 block_pos=floor(wp.xz/192.);
	vec2 q=mod(wp.xz,192.);
	int own=road_at(block_pos);
	if(below_track(q,(own>>8)&7))return true;
	if(q.y<6.4 && below_track(q+vec2(.0,192.),(road_at(block_pos-vec2(.0,1.))>>8)&7))return true;
	if(q.y>185.6 && below_track(q-vec2(.0,192.),(road_at(block_pos+vec2(.0,1.))>>8)&7))return true;
	int cross_slot=(own>>11)&7;
	if(cross_slot>0 && wp.y<54.45){
		float top=ramp_height(q,9+cross_slot-1);
		if(top>.0 && wp.y<top)return true;
	}
	if(wp.y>=46.65)return false;
	vec2 edge=min(q,192.-q);
	// Split decks let rain down the central slot to the collector below.
	if(edge.x<15.4){
		int ns=road_at(block_pos+vec2(step(96.,q.x),.0));
		float reach=12.62+((ns&16384)!=0?2.78*smoothstep(.0,72.,edge.y):.0);
		if((ns&1)!=0 && edge.x<reach && (edge.x>=.12 || wp.y<36.6))return true;
	}
	if(edge.y<8.91){
		vec2 row=block_pos+vec2(.0,step(96.,q.y));
		int flags=road_at(row);
		if((flags&2)!=0 && wp.y<29.45 && (edge.y>=.12 || wp.y<22.6))return true;
		if(edge.y<1.45 && (flags&4)!=0 && wp.y<12.33)return true;
		if(edge.y<7.90 && wp.y<6.4){
			float s=(flags&8)!=0?q.x:((road_at(row+vec2(1.,.0))&8)!=0?192.-q.x:192.);
			if(s<128.){
				float x=floor(s*.5)*2.;
				if(wp.y<mix(bridge_knot(x),bridge_knot(x+2.),(s-x)*.5))return true;
			}
		}
	}
	int layer=(own>>4)&15;
	if(layer==0)return false;
	float h=ramp_height(q,layer-1);
	return h>.0 && wp.y<h;
}

float exposed(vec3 wp, int layout_bits, float margin){
	if(layout_bits<0) return 1.;
	if(below_road(wp))return .0;
	if(layout_bits==0) return max(1.-smoothstep(10.85,13.6,margin),smoothstep(4.7,5.2,wp.y));
	vec2 delta = mod(wp.xz,192.)-96.;
	vec2 v = abs(delta);
	vec2 octant = vec2(min(v.x,v.y),max(v.x,v.y));
	float roof = (1.-smoothstep(.2,1.6,canopy_distance(delta,octant,layout_bits)))
			*(1.-smoothstep(3.1,4.5,wp.y));
	if(layout_bits>=32){
		float petal = length(octant-vec2(10.7,28.4));
		roof = max(roof,(1.-smoothstep(4.4,6.3,petal))*(1.-smoothstep(6.,12.,wp.y)));
	}
	return 1.-max(roof,cart_shelter(wp.xz)*(1.-smoothstep(2.65,2.94,wp.y)));
}


// Matches gutter.gd's 2.113 x .339 m inlet at each 12 m interval.
bool over_inlet(vec2 street){
	float s=max(street.x,street.y);
	float z=20.+12.*clamp(round((s-20.)/12.),0.,6.);
	return abs(min(street.x,street.y)-7.827)<.17 && abs(s-z)<1.057;
}

vec3 rain_drift(float t){
	vec2 gust=vec2(.056,.028)*sin(t*1.47)+vec2(.013,-.035)*cos(t*.57);
	return vec3(.088+gust.x,-1.,.036+gust.y);
}

// A cylinder of cells, fading completely before the grid steps over.
float macro_drop(float d){
	return 1.-smoothstep(1.96,2.63,d);
}
