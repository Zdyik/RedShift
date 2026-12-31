// Read one or more close occluders using metre-scaled, object-local
// coordinates. The RGBAF table is point-sampled, never colour corrected.
uniform bool fine_contacts = false;
uniform sampler2DArray contact_index : filter_nearest, repeat_disable;
uniform sampler2D horizons : filter_linear_mipmap, repeat_disable;
uniform bool root_contact = true;

// Project a tapered segment onto the soil. A raised section shades a
// wider, weaker patch. A completely buried tip cannot darken the ground.
float root_span(vec2 p, vec3 a, vec3 b, float ra, float rb, float aa) {
	vec2 line = b.xz-a.xz;
	float t = clamp(dot(p-a.xz,line)/max(.00001,dot(line,line)),0.,1.);
	vec3 q = mix(a,b,t);
	float r = mix(ra,rb,t);
	float exposed = smoothstep(-.002,.035,q.y+r);
	float gap = max(.0,q.y-r);
	float reach = .035+.42*r+min(.14,gap)*.72;
	float side = length(p-q.xz)-r;
	float seal = 1.-smoothstep(-aa,reach+aa,side);
	return exposed*seal*(1.-smoothstep(.001,.165,gap))*(.85-.31*smoothstep(.0,.081,gap));
}

// Match woodland._roots() in the upright tree frame, not the tilted
// scanned apron. Only the bends near the ground contribute a tight seam.
float root_fan(vec2 p, float floor_y, float size, float variant, float footprint) {
	float radial = length(p);
	if(radial>1.24 || floor_y>.37 || floor_y<-.28 || footprint>.125) return .0;
	float aa = clamp(.48*footprint,.002,.046);
	float blocked = .72*(1.-smoothstep(.157,.283,radial));
	for(int i=0;i<7;i++){
		float arm = float(i);
		float theta = arm*2.39996323+variant*.61;
		vec2 d = vec2(cos(theta),sin(theta));
		if(dot(p,d)<.042) continue;
		vec2 bend = vec2(d.y,-d.x)*sin(arm*1.62+variant)*.22;
		float len = .87+.24*cos(arm*2.39);
		vec2 c = d*(len*.62)+bend*.39;
		vec2 k = d*.216+bend*.27;
		vec2 m = mix(k,c,.42)+bend*.16;
		float y = (.68+.15*sin(arm*1.54))*.63+.043;
		float correction = .24/size-.244;
		float base = .244+floor_y;
		vec3 knee = vec3(k.x,y-base-correction*(1.-smoothstep(.15,.48,length(k))),k.y);
		vec3 mid = vec3(m.x,mix(y,.23,.42)-.046-base-correction*(1.-smoothstep(.15,.48,length(m))),m.y);
		vec3 crook = vec3(c.x,.23-base-correction*(1.-smoothstep(.15,.48,length(c))),c.y);
		vec2 tip = d*len+bend;
		float w = .131*(.85+.18*sin(arm));
		float r1 = mix(w,.014,.2), r2 = mix(w,.014,.4), r3 = mix(w,.014,.6);
		blocked=max(blocked,root_span(p,knee,mid,r1,r2,aa));
		blocked=max(blocked,root_span(p,mid,crook,r2,r3,aa));
		blocked=max(blocked,root_span(p,crook,vec3(tip.x,.115-base,tip.y),r3,mix(w,.014,.8),aa));
		if(i%2==1){
			vec2 branch = c+d*.25-bend*1.17;
			blocked=max(blocked,root_span(p,crook,vec3(branch.x,.186-base,branch.y),.049,.029,aa));
		}
	}
	return blocked*(1.-smoothstep(.035,.125,footprint))*(1.-smoothstep(.99,1.24,radial));
}

vec4 contact_cell(vec3 world, vec2 corner, vec3 dx, vec3 dy) {
	ivec2 wrap = ivec2(round(corner/96.)) & ivec2(7);
	int layer = wrap.x+8*wrap.y;
	vec3 local = world-vec3(corner.x,0.,corner.y);
	ivec2 uv = ivec2(floor(local.xz*.5))+ivec2(2);
	vec4 refs = texelFetch(contact_index,ivec3(uv,layer),0);
	if(refs.x<.5) return vec4(0.);
	vec3 key = texelFetch(contact_index,ivec3(63,0,layer),0).xyz;
	if(key.z<.5 || any(notEqual(key.xy,corner))) return vec4(0.);
	vec4 result = vec4(0.);
	for(int lane=0;lane<4;lane++){
		int i = int(refs[lane]) - 1;
		if(i<0) break;
		ivec3 address = ivec3(3*(i%20),52+i/20,layer);
		vec4 obj = texelFetch(contact_index,address,0);
		vec4 a = texelFetch(contact_index,address+ivec3(1,0,0),0);
		vec4 b = texelFetch(contact_index,address+ivec3(2,0,0),0);
		vec3 r = local-obj.xyz;
		float id = floor(obj.w);
		if(root_contact && id>=13. && id<=15. && fract(obj.w)>.0){
			vec3 up = normalize(cross(b.xyz,a.xyz));
			vec3 tangent = normalize(vec3(up.y,-up.x,.0));
			// Recover the yaw before the fitted terrain basis and undo
			// the 25 mm burial of the independent root scan.
			vec2 rot = vec2(dot(normalize(a.xyz),tangent),dot(normalize(b.xyz),tangent));
			vec3 tree_p = r/b.w - (id<15. ? up*.025 : vec3(.0));
			vec2 p = mat2(rot,vec2(-rot.y,rot.x))*tree_p.xz;
			float plane = dot(tree_p,up)/max(.56,up.y);
			float footprint = max(length(dx),length(dy))/b.w;
			result.a = max(result.a,root_fan(p,plane,b.w,fract(obj.w)*8.-1.,footprint));
		}
		vec2 v = vec2(dot(r,a.xyz),dot(r,b.xyz))+.5;
		if(any(greaterThan(abs(v-.5),vec2(.498)))) continue;
		// A branch reaching over a change in slope must not project a
		// tight line onto empty air. Recover the supporting plane normal.
		float lift = a.w-dot(normalize(cross(b.xyz,a.xyz)),r);
		float receiver = 1.-smoothstep(.025,.145,abs(lift));
		vec2 screen_dx = vec2(dot(dx,a.xyz),dot(dx,b.xyz));
		vec2 screen_dy = vec2(dot(dy,a.xyz),dot(dy,b.xyz));
		float lod = clamp(log2(max(.5,160.*max(length(screen_dx),length(screen_dy)))),0.,3.);
		vec2 tile = vec2(mod(id,8.),floor(id*.125));
		vec3 m = textureLod(horizons,(tile+v)/vec2(8.,4.),lod).rgb;
		float guard = 1.-smoothstep(.445,.498,max(abs(v.x-.5),abs(v.y-.5)));
		m *= vec3(.52+.48*receiver,receiver,receiver)*guard;
		result.rgb = max(result.rgb,m);
	}
	return result;
}

vec4 local_contacts(vec3 p, vec3 dx, vec3 dy, float radius){
	if(!fine_contacts || radius>=24.) return vec4(0.);
	vec2 corner = 96.*floor(p.xz/96.);
	vec2 q = p.xz-corner;
	vec2 next = step(vec2(92.),q)-step(q,vec2(3.9999));
	vec4 field = contact_cell(p,corner,dx,dy);
	if(next.x!=0.) field=max(field,contact_cell(p,corner+vec2(next.x*96.,0.),dx,dy));
	if(next.y!=0.) field=max(field,contact_cell(p,corner+vec2(0.,next.y*96.),dx,dy));
	if(next.x*next.y!=0.) field=max(field,contact_cell(p,corner+next*96.,dx,dy));
	return field*(1.-smoothstep(11.,24.,radius));
}
