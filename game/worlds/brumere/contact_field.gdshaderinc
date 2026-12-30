// Read one or more close occluders using metre-scaled, object-local
// coordinates. The RGBAF table is point-sampled, never colour corrected.
uniform bool fine_contacts = false;
uniform sampler2DArray contact_index : filter_nearest, repeat_disable;
uniform sampler2D horizons : filter_linear_mipmap, repeat_disable;

vec3 contact_cell(vec3 world, vec2 corner, vec3 dx, vec3 dy) {
	ivec2 wrap = ivec2(round(corner/96.)) & ivec2(7);
	int layer = wrap.x+8*wrap.y;
	vec3 local = world-vec3(corner.x,0.,corner.y);
	ivec2 uv = ivec2(floor(local.xz*.5))+ivec2(2);
	vec4 refs = texelFetch(contact_index,ivec3(uv,layer),0);
	if(refs.x<.5) return vec3(0.);
	vec3 key = texelFetch(contact_index,ivec3(63,0,layer),0).xyz;
	if(key.z<.5 || any(notEqual(key.xy,corner))) return vec3(0.);
	vec3 result = vec3(0.);
	for(int lane=0;lane<4;lane++){
		int i = int(refs[lane]) - 1;
		if(i<0) break;
		ivec3 address = ivec3(3*(i%20),52+i/20,layer);
		vec4 obj = texelFetch(contact_index,address,0);
		vec4 a = texelFetch(contact_index,address+ivec3(1,0,0),0);
		vec4 b = texelFetch(contact_index,address+ivec3(2,0,0),0);
		vec3 r = local-obj.xyz;
		vec2 v = vec2(dot(r,a.xyz),dot(r,b.xyz))+.5;
		if(any(greaterThan(abs(v-.5),vec2(.498)))) continue;
		// A branch reaching over a change in slope must not project a
		// tight line onto empty air. Recover the supporting plane normal.
		float lift = a.w-dot(normalize(cross(b.xyz,a.xyz)),r);
		float receiver = 1.-smoothstep(.025,.145,abs(lift));
		vec2 screen_dx = vec2(dot(dx,a.xyz),dot(dx,b.xyz));
		vec2 screen_dy = vec2(dot(dy,a.xyz),dot(dy,b.xyz));
		float lod = clamp(log2(max(.5,160.*max(length(screen_dx),length(screen_dy)))),0.,3.);
		vec2 tile = vec2(mod(obj.w,8.),floor(obj.w*.125));
		vec3 m = textureLod(horizons,(tile+v)/vec2(8.,4.),lod).rgb;
		float guard = 1.-smoothstep(.445,.498,max(abs(v.x-.5),abs(v.y-.5)));
		m *= vec3(.52+.48*receiver,receiver,receiver)*guard;
		result = max(result,m);
	}
	return result;
}

vec3 local_contacts(vec3 p, vec3 dx, vec3 dy, float radius){
	if(!fine_contacts || radius>=24.) return vec3(0.);
	vec2 corner = 96.*floor(p.xz/96.);
	vec2 q = p.xz-corner;
	vec2 next = step(vec2(92.),q)-step(q,vec2(3.9999));
	vec3 field = contact_cell(p,corner,dx,dy);
	if(next.x!=0.) field=max(field,contact_cell(p,corner+vec2(next.x*96.,0.),dx,dy));
	if(next.y!=0.) field=max(field,contact_cell(p,corner+vec2(0.,next.y*96.),dx,dy));
	if(next.x*next.y!=0.) field=max(field,contact_cell(p,corner+next*96.,dx,dy));
	return field*(1.-smoothstep(11.,24.,radius));
}
