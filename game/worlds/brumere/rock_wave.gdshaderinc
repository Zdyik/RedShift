// Intersect the wave with a scan in its own sloping frame. The streamed
// 96 m contact pages are shared with ground shading. No per-frame readback.
uniform bool fine_contacts = false;
uniform sampler2DArray contact_index : filter_nearest, repeat_disable;
uniform sampler2D sections : filter_linear, repeat_disable;

float rock_in_page(vec3 p,vec2 corner) {
	ivec2 wrap=ivec2(round(corner/96.))&ivec2(7);
	int page=wrap.x+8*wrap.y;
	vec3 local=p-vec3(corner.x,0.,corner.y);
	ivec2 cell=ivec2(floor(local.xz*.5))+ivec2(2);
	vec4 refs=texelFetch(contact_index,ivec3(cell,page),0);
	if(refs.x<.5) return 2.;
	vec3 key=texelFetch(contact_index,ivec3(63,0,page),0).xyz;
	if(key.z<.5 || any(notEqual(key.xy,corner))) return 2.;
	float nearest=2.;
	for(int lane=0;lane<4;lane++){
		int i=int(refs[lane])-1;
		if(i<0) break;
		ivec3 addr=ivec3(3*(i%20),52+i/20,page);
		vec4 obj=texelFetch(contact_index,addr,0);
		if(obj.w>=6. && obj.w<16.) continue;
		vec4 a=texelFetch(contact_index,addr+ivec3(1,0,0),0);
		vec4 b=texelFetch(contact_index,addr+ivec3(2,0,0),0);
		vec3 rel=local-obj.xyz;
		vec2 uv=vec2(dot(rel,a.xyz),dot(rel,b.xyz))*(3.18/2.88)+.5;
		float h=dot(normalize(cross(b.xyz,a.xyz)),rel)/b.w;
		if(any(greaterThan(abs(uv-.5),vec2(.49))) || h<-.17 || h>1.38) continue;
		float level=(h+.17)*20.;
		float style=obj.w<6.?obj.w:mod(obj.w-16.,6.);
		vec2 xy=(uv+vec2(min(30.,floor(level)),style))/vec2(32.,6.);
		float d=mix(textureLod(sections,xy,0.).r,textureLod(sections,xy+vec2(1./32.,0.),0.).r,
			level-min(30.,floor(level)));
		// Fade at the ends of the scanned interval, including small rocks
		// whose entire footprint is smaller than our response radius.
		d=d*.54*b.w+.78*smoothstep(.72,1.,d);
		d+=.6*(1.-smoothstep(.0,.8,min(level,31.-level)));
		nearest=min(nearest,d);
	}
	return nearest;
}

float rock_distance(vec3 p){
	vec2 tile=96.*floor(p.xz/96.);
	vec2 q=p.xz-tile;
	vec2 next=step(vec2(92.),q)-step(q,vec2(3.9999));
	float d=rock_in_page(p,tile);
	if(next.x!=0.) d=min(d,rock_in_page(p,tile+vec2(next.x*96.,0.)));
	if(next.y!=0.) d=min(d,rock_in_page(p,tile+vec2(0.,next.y*96.)));
	if(next.x*next.y!=0.) d=min(d,rock_in_page(p,tile+next*96.));
	return d;
}
