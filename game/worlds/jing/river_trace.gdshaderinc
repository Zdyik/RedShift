// Perspective-correct projected ray, Forward+ reverse depth. Clip once,
// then step in screen space. Only a confirmed crossing needs to be
// converted to metres. Off-screen rays keep the environment reflection.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
float eye_z(vec2 uv, mat4 ip) {
	float raw = textureLod(depth_map,uv,0.).r;
	return -ip[3].z/(ip[2].w*raw+ip[3].w);
}

// In a narrow reach the drop, distance to the next rock and channel
// width bound the useful range. Issue three independent probes, so the
// GPU can overlap their reads instead of waiting at every step.
vec3 riffle_ray(vec3 at,vec3 ray,vec2 uv,mat4 proj,mat4 ip,float path) {
	float eye = -at.z;
	vec4 direction = proj*vec4(ray,0.);
	vec3 src = vec3(uv,(proj[3].z+at.z*proj[2].z)/eye);
	vec3 delta = vec3(.5*direction.xy+(.5-uv)*direction.w,direction.z-src.z*direction.w);
	vec3 metres = vec3(.012,.18,.97)+vec3(.32,.59,1.)*min(.62,path);
	vec3 scale = metres/max(vec3(.05),eye+direction.w*metres);
	vec3 a = src+delta*scale.x, b = src+delta*scale.y, c = src+delta*scale.z;
	vec3 error = vec3(textureLod(depth_map,a.xy,0.).r-a.z,
		textureLod(depth_map,b.xy,0.).r-b.z,textureLod(depth_map,c.xy,0.).r-c.z);
	if(max(error.x,max(error.y,error.z))<=.0) return vec3(.0);
	vec2 span = error.x>0.?vec2(.0,scale.x):(error.y>0.?scale.xy:scale.yz);
	vec2 diff = error.x>0.?vec2(.0,error.x):(error.y>0.?error.xy:error.yz);
	float s = mix(span.x,span.y,clamp(diff.x/(diff.x-diff.y),.48,1.));
	vec3 pick = src+delta*s;
	float obj = eye_z(pick.xy,ip);
	float miss = abs(obj-eye/max(.02,1.-s*direction.w));
	vec2 rim = min(pick.xy,1.-pick.xy);
	float confidence = smoothstep(.0,.03,min(rim.x,rim.y))*(1.-smoothstep(.058,.28,miss));
	return vec3(pick.xy,confidence);
}

vec3 mirror_ray(vec3 at,vec3 ray,vec2 uv,mat4 proj,mat4 ip,float gap_m,float reach_m,int steps) {
	float eye = -at.z;
	vec4 step_clip = proj*vec4(ray,0.);
	vec3 src = vec3(uv,(proj[3].z+at.z*proj[2].z)/eye);
	vec3 delta = vec3(.5*step_clip.xy+(.5-uv)*step_clip.w,step_clip.z-src.z*step_clip.w);
	// q = src + delta*s, where s = t / (eye + t*step_clip.w).
	vec2 edge = mix(uv,1.-uv,step(vec2(0.),delta.xy))/max(vec2(.00001),abs(delta.xy));
	float extent = reach_m/max(.08,eye+step_clip.w*reach_m);
	extent = min(extent,min(edge.x,edge.y));
	float start = min(.061+.009*eye,.006+gap_m*.46);
	float first = min(.98*extent,start/max(.08,eye+start*step_clip.w));
	float last = 0.;
	float prev = 0.;
	// Compress intervals near the waterline to keep the first submerged
	// millimetres of a hull or a sloping bank connected to its image.
	for(int i=0; i<=steps; i++) {
		float u = float(i)/float(steps);
		float s = mix(first,extent,u*u*(.51+.49*u));
		vec3 q = src+delta*s;
		float diff = textureLod(depth_map,q.xy,0.).r-q.z;
		if (diff>0. && prev<=0.) {
			float a = last, b = s;
			float low = prev, high = diff;
			// Bounded secant search. Keep the foreground sample at a
			// silhouette instead of fetching a colour from behind it.
			for(int j=0;j<3;j++) {
				float probe = mix(a,b,clamp(low/(low-high),.17,.83));
				vec3 hit = src+delta*probe;
				float d = textureLod(depth_map,hit.xy,0.).r-hit.z;
				if(d>.0) { b=probe; high=d; }
				else { a=probe; low=d; }
			}
			vec3 pick = src+delta*b;
			float t = eye*b/max(.001,1.-step_clip.w*b);
			float scene = -ip[3].z/(ip[2].w*(pick.z+high)+ip[3].w);
			float err = eye+step_clip.w*t-scene;
			float tolerance = .092+.014*scene+abs(step_clip.w)*eye*(s-last);
			if(err<tolerance*2.) {
				vec2 rim = min(pick.xy,1.-pick.xy);
				float valid = smoothstep(.001,.031,min(rim.x,rim.y));
				valid *= (1.-smoothstep(tolerance,tolerance*2.,err));
				return vec3(pick.xy,valid*(1.-smoothstep(reach_m*.52,reach_m,t)));
			}
		}
		prev=diff; last=s;
	}
	return vec3(.0);
}
