// Up to eight local sole plates per tile. Coordinates are measured relative
// to a four-metre bin, not the player. An empty record terminates the list.
uniform sampler2D supports : filter_nearest, repeat_disable;
uniform sampler2D paving_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt_ao : filter_linear_mipmap, repeat_enable;

// Components: projected sky occlusion and narrow foot of the seam.
// A finite lip blocks less light near an end than along the centre of a wall.
vec2 support_shadow(vec2 p,vec2 centre_cell,float footprint) {
	ivec2 cell=ivec2(floor(p/192.)-centre_cell+1.);
	if(any(lessThan(cell,ivec2(0))) || any(greaterThan(cell,ivec2(2)))) return vec2(0.);
	vec2 block=mod(p,192.);
	vec2 b=floor(block*.25);
	vec2 point=block-(b+.5)*4.;
	ivec2 first=ivec2(b)*ivec2(8,1)+ivec2(0,(cell.y*3+cell.x)*48);
	vec2 shadow=vec2(0.);
	for(int i=0;i<8;i++) {
		vec4 box=texelFetch(supports,first+ivec2(i,0),0);
		if(box.z==box.x) break;
		vec2 half_size=.5*abs(box.zw-box.xy);
		vec2 offset=abs(point-.5*(box.xy+box.zw));
		if(box.w<box.y){
			// Bench seats sit 405 mm above the pavement. Approximate
			// projected solid angle with two finite orthogonal strips.
			// Sunlight can enter under an edge, unlike at a sealed base.
			vec2 near_edge=half_size-offset;
			vec2 far_edge=half_size+offset;
			vec2 blocked=.5*(near_edge*inversesqrt(near_edge*near_edge+.164)
				+far_edge*inversesqrt(far_edge*far_edge+.164));
			float feather=1.-smoothstep(.28,.63,max(-near_edge.x,-near_edge.y));
			shadow.x=max(shadow.x,.64*blocked.x*blocked.y*feather);
			continue;
		}
		float radius=box.z<box.x ? half_size.x : min(.017,min(half_size.x,half_size.y)*.5);
		vec2 outside=offset-half_size+radius;
		float d=max(0.,length(max(outside,vec2(0.)))-radius);
		if(d>=.62) continue;
		float half_width=outside.x>outside.y ? half_size.y:half_size.x;
		float width=min(.30,.034+half_width*.57);
		float falloff=1.-smoothstep(.39,.62,d);
		float blocked=lip_blocked(d,width)*falloff;
		float core=1.-smoothstep(0.,.034+footprint,d);
		// Multiple trim pieces along one wall share the same hemisphere.
		shadow=max(shadow,vec2(blocked,core));
	}
	return shadow;
}

// Same bin-local space as the supports. Each extra texel describes one
// assembly, including its real orientation and footprint on this tile.
vec3 runoff_sources(vec2 p,vec2 centre_cell,float aa,float grain,float pores,inout vec4 pulse){
	ivec2 cell=ivec2(floor(p/192.)-centre_cell+1.);
	if(any(lessThan(cell,ivec2(0))) || any(greaterThan(cell,ivec2(2)))) return vec3(0.);
	vec2 block=mod(p,192.);
	vec2 b=floor(block*.25);
	vec2 point=block-(b+.5)*4.;
	ivec2 first=ivec2(384+int(b.x)*3,int(b.y)+(cell.y*3+cell.x)*48);
	vec3 result=vec3(0.);
	for(int i=0;i<3;i++){
		vec4 emitter=texelFetch(supports,first+ivec2(i,0),0);
		if(emitter.z==0.) break;
		vec2 r=point-emitter.xy;
		int facing=int(emitter.w);
		if((facing&1)!=0) r=vec2(-r.y,r.x);
		if((facing&2)!=0) r=-r;
		vec2 q=abs(r);
		vec2 at=round((block-point+emitter.xy)*4.);
		float seed=fract(dot(at,vec2(.2443,.618))+.277*emitter.w+.351*step(0.,r.x)+.514*step(0.,r.y));
		vec3 flow=vec3(0.);
		if(emitter.z>=8.){
			// Cabinet anchoring straps turn over the chamfer, then run
			// down the 162 mm front and into the nearest paving joints.
			int bay=clamp(int(round(r.x/1.066))+1,0,2);
			float u=r.x-float(bay-1)*1.066;
			bool large=((int(emitter.z)-8)&(1<<bay))!=0;
			float dx=abs(u)-(large?.412:.212);
			float age=fract(.267+.371*float(bay)+.697*step(0.,u));
			float drift=(r.y-.38)*(.18*seed-.075);
			flow=leach_trace(dx-drift,r.y-.38+.211,.43+.56*age,.034+.013*age,aa,grain,pores,age);
			flow*=smoothstep(.328,.378,r.y)*(.40+.67*age);
			pulse=max(pulse,seep_at(r.y-.38+.211,age,flow,grain));
			if(q.x>1.59){
				float pipe=clamp(round((q.x-1.82)/.134),0.,r.x>0.?1.:2.);
				float gap=q.x-1.82-pipe*.134;
				flow=max(flow,leach_trace(gap,r.y+.336,.47,.039,aa,grain,pores,seed)*.72);
			}
		}else if(emitter.z<0.){
			float span=-emitter.z;
			float dx=q.x-(q.x<span*.261?.88:2.78)*span/7.;
			flow=leach_trace(dx-.113*r.y,r.y,.28+.46*seed,.048,aa,grain,pores,seed);
			pulse=max(pulse,seep_at(r.y+.34,seed,flow,grain)*.48);
		}else if(emitter.z==1.){
			float leg=q.x<1.43?0.:2.86;
			float dx=abs(q.x-leg)-.129;
			float age=fract(leg*.24+seed+.631*step(leg,q.x));
			float distance_out=q.y-.56;
			flow=leach_trace(dx-.16*distance_out,distance_out,.21+.26*age,.046,aa,grain,pores,age);
			flow*=.46+.49*age;
			pulse=max(pulse,seep_at(distance_out+.08,age,flow,grain)*.68);
		}else{
			// At the booth, water leaving the corner channel carries oxide
			// past the rubber base. The middle of the counter stays sheltered.
			vec2 delta=q-vec2(1.55,.624);
			vec2 downhill=normalize(vec2(.29+.71*seed,.93-.32*seed));
			float path=dot(delta,downhill);
			float across=dot(delta,vec2(-downhill.y,downhill.x));
			flow=leach_trace(across,path,.45+.31*seed,.081,aa,grain,pores,seed);
			flow=max(flow,.67*leach_trace(across-.46*path,path,.36,.046,aa,grain,pores,seed));
			pulse=max(pulse,seep_at(path+.16,seed,flow,grain)*.63);
		}
		result=max(result,flow);
	}
	return result;
}
