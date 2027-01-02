// Reproject two points on the transmitted ray and refine its length
// against opaque geometry. Reject foreground pixels in world height,
// including the dry gunwale and stones which lean over the water.
vec3 transmit(vec3 at,vec3 dir,vec3 up,vec2 uv,float path,float depth,mat4 proj,mat4 ip) {
	float descent = max(.12,-dot(up,dir));
	float len = depth/descent;
	if (depth>3.8 || -at.z>88.) return vec3(uv,len);
	float confidence = 1.-smoothstep(1.56,3.8,depth);
	vec2 under = uv;
	for (int i=0;i<2;i++) {
		vec3 q = at+dir*min(1.46,len);
		vec4 clip = proj*vec4(q,1.);
		vec2 aim = clip.xy/clip.w*.5+.5;
		vec2 edge = min(aim,1.-aim);
		confidence *= smoothstep(.001,.027,min(edge.x,edge.y));
		float z = eye_z(aim,ip);
		float drop = dot(at-q*(z/max(.03,-q.z)),up);
		float valid = smoothstep(-.001,.009,drop)*smoothstep(-.02,.012,z+at.z);
		// Crossing a depth discontinuity should never import a distant
		// facade into the thin layer of water above a nearby object.
		valid *= 1.-smoothstep(.09+.53*path,.36+path,abs(z+at.z)-path);
		confidence *= valid;
		len = mix(len,max(.0,drop)/descent,.56*valid);
		under = aim;
	}
	return vec3(mix(uv,under,confidence),mix(path,len,confidence));
}
