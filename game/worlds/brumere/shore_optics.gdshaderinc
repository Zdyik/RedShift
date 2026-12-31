// Forward+ perspective cameras. Both depth and colour are sampled from
// the opaque scene, before the water/spray passes. Distances are metres.
uniform sampler2D scenery : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform int reflection_steps = 20;

float opaque_z(vec2 uv,mat4 ip) {
	float d=textureLod(scene_depth,uv,0.).r;
	return -ip[3].z/(ip[2].w*d+ip[3].w);
}
vec2 image_pos(vec3 v,mat4 proj) {
	vec4 clip=proj*vec4(v,1.);
	return .5+.5*clip.xy/max(.0001,clip.w);
}
float border_weight(vec2 uv) {
	vec2 d=min(uv,1.-uv);
	return smoothstep(.001,.033,min(d.x,d.y));
}

// Probe the opaque geometry on the actual displaced water plane. The
// opposing pairs give the direction toward wet stone, timber or a boot.
// A distant object in front of the lens must not cast a screen-wide halo.
float bank_probe(vec3 v,mat4 proj,mat4 ip) {
	vec2 uv=image_pos(v,proj);
	float d=opaque_z(uv,ip)+v.z;
	return smoothstep(-.21,-.044,d)*(1.-smoothstep(.002,.062,d))*border_weight(uv);
}
vec3 bank_normal(vec3 v,mat3 camera,mat4 proj,mat4 ip,float pixel) {
	float r=clamp(pixel*1.6,.014,.041);
	vec3 dx=camera[0]*r, dz=camera[2]*r;
	vec4 s=vec4(bank_probe(v+dx,proj,ip),bank_probe(v-dx,proj,ip),
		bank_probe(v+dz,proj,ip),bank_probe(v-dz,proj,ip));
	return vec3(s.x-s.y,s.z-s.w,max(max(s.x,s.y),max(s.z,s.w)));
}

// A refracted texel is only usable if it is actually below the surface.
// Calculate its signed height by reconstructing the 3D point. Testing
// just camera Z would let a shoreline behind a wave appear under the bed.
vec2 check_bed(vec2 uv,vec3 at,vec3 up,vec3 ray,mat4 ip) {
	vec4 v=ip*vec4(uv*2.-1.,textureLod(scene_depth,uv,0.).r,1.);
	vec3 span=v.xyz/max(.00001,v.w)-at;
	float below=-dot(span,up);
	float along=dot(span,ray);
	float weight=smoothstep(-.002,.018,below)*smoothstep(.0,.026,along)*border_weight(uv);
	return vec2(along,weight);
}

// Analytic visibility through the water at the trestle. The depth buffer
// contains straight, unrefracted columns all the way down to the seabed.
// A refracted ray may miss that column entirely or reach a different one.
// Return optical path and fractional coverage of the closest cylinder.
vec2 pile_hit(vec2 q,vec2 ray,float pixel){
	float rate=max(.0001,length(ray));
	vec2 dir=ray/rate;
	float along=-dot(q,dir);
	float side=abs(q.x*dir.y-q.y*dir.x);
	float aa=clamp(1.47*pixel,.008,.066);
	float d=max(.0,along-sqrt(max(.0,.425*.425-side*side)))/rate;
	float coverage=smoothstep(-aa,aa,along)*(1.-smoothstep(.425-aa,.425+aa,side));
	return vec2(d,coverage*(1.-smoothstep(1.81,3.26,d)));
}

vec4 lake_transmission(vec3 at,vec3 view,vec3 normal,vec3 up,vec2 uv,mat4 proj,mat4 ip,mat3 to_world,
		float path,float depth,float contact,float salt,float pixel,vec2 surface,float clock) {
	vec3 ray=refract(-view,normal,.75019);
	vec2 into=(to_world*ray).xz;
	vec2 field=surface-jetty;
	if(abs(field.x)<20. && abs(field.y-64.)<69.){
		vec2 q=pile_offset(field);
		if(length(q)<4.){
			vec2 pier=pile_hit(q,into,pixel);
			// Beyond the shallow collar the 24 m piles stand in deep
			// water. A missed cylinder must show open water, never the
			// original silhouette from a different path through the lens.
			vec2 old=pile_hit(q,-(to_world*view).xz,pixel);
			float span=smoothstep(.006,.105,max(old.x,pier.x));
			if(pier.y>.0 || (old.y>.0 && abs(path-old.x)<.22+.23*old.x)){
				vec2 xz=q+into*pier.x;
				vec3 tint=vec3(.012,.014,.013)*(.54+.56*vnoise2(xz*vec2(8.,21.)));
				vec3 raw=textureLod(scenery,uv,0.).rgb;
				vec3 pigment=mix(min(raw,vec3(.066)),tint,span);
				float distance_m=pier.x-1.24*log(max(.001,pier.y));
				return vec4(pigment,distance_m);
			}
		}
	}
	float cost=max(.34,-dot(up,ray));
	float dist=min(path,depth/cost);
	// Small offsets where the ray skims a silhouette. A second intersection
	// estimate reduces sliding over sloped bottoms. Blend back to the real
	// undistorted pixel when the remapped point crosses a foreground edge.
	float cover=(1.-smoothstep(2.35,4.6,dist))*(1.-smoothstep(24.,55.,-at.z));
	if(cover<=.001) return vec4(0.,0.,0.,32.);
	vec3 raw=textureLod(scenery,uv,0.).rgb;
	// A silhouette can hide the refracted terrain. Keep the valid
	// part of the ray continuous instead of switching to an unrelated
	// patch of ground when a wave crosses the edge of the screen.
	float bend=(1.-.82*contact)*smoothstep(.005,.13,path);
	vec2 probe=image_pos(at+ray*min(1.46,dist),proj)-uv;
	probe*=bend*inversesqrt(1.+dot(probe,probe)*105.);
	probe*=mix(.78,1.,smoothstep(.0,.075,abs(dot(normal,view))));
	vec2 check=check_bed(uv+probe,at,up,ray,ip);
	float correction=clamp(check.x/max(.007,dist),.27,1.17);
	vec2 shift=probe*mix(.36,correction,check.y);
	vec2 sample_uv=uv+shift;
	vec2 test=check;
	if(dot(shift-probe,shift-probe)>.00000016){
		test=check_bed(sample_uv,at,up,ray,ip);
	}
	float match_depth=1.-smoothstep(.24+.43*dist,.63+dist,abs(test.x-dist));
	float use_texel=test.y*mix(.06,1.,match_depth)*bend*smoothstep(.0,.076,min(min(sample_uv.x,sample_uv.y),min(1.-sample_uv.x,1.-sample_uv.y)));
	vec3 under=mix(raw,textureLod(scenery,sample_uv,0.).rgb,use_texel);
	float optical=mix(dist,clamp(test.x,.0,4.6),use_texel*match_depth);
	// Caustics change illumination on captured geometry, including buried
	// rocks and shadows. There is no substitute bottom texture.
	float focus=smoothstep(.024,.22,optical)*(1.-smoothstep(.94,2.35,optical));
	if(focus>.001 && pixel<.095){
		vec3 light=-refract(-normalize(dive_light.xyz),vec3(.0,1.,.0),.75019);
		float cover_m=optical*cost;
		vec2 at_sun=surface+into*optical+light.xz*cover_m/max(.42,light.y);
		float pattern=receiver_flux(at_sun,clock,pixel,cover_m);
		float energy=focus*(.19+.85*dive_day())*(1.-.23*salt);
		under*=max(vec3(.29),1.+energy*pattern*vec3(1.09,1.,.84));
	}
	return vec4(under,optical+(1.-cover)*5.);
}

// Trace in projected UV and reverse depth. As in McGuire & Mara (JCGT
// 3.4, 2014), the homogeneous divide only has to happen at the ends.
// Here the independent samples are issued in groups of four. Clipping
// both endpoints first keeps all samples useful, including at screen edges.
vec3 lake_reflection(vec3 v,vec3 ray,vec3 up,mat4 proj,mat4 ip,float reach) {
	float rise=dot(ray,up);
	if(rise<.003 || reflection_steps==0) return vec3(0.);
	float limit=ray.z>.0 ? min(reach,(-v.z-.038)/ray.z) : reach;
	vec4 a=proj*vec4(v,1.);
	vec4 b=a+limit*(proj*vec4(ray,0.));
	vec3 start=a.xyz/a.w;
	vec3 delta=b.xyz/b.w-start;
	start.xy=start.xy*.5+.5;
	delta.xy*=.5;
	vec2 room=mix(start.xy,1.-start.xy,step(vec2(0.),delta.xy));
	float clip=1./max(1.,max(abs(delta.x)/max(.00001,room.x),abs(delta.y)/max(.00001,room.y)));
	delta*=clip;
	float width=length(delta.xy*vec2(textureSize(scene_depth,0)));
	if(width<.55) return vec3(0.);
	float count=min(ceil(float(reflection_steps)*.25),ceil(1.+.122*sqrt(width)));
	// Bias the steps towards the hull and the first few pixels of a bank.
	// The edge is cropped before the cubic distribution, not after.
	float stride=1./(count*4.);
	float left=.0;
	float right=.0;
	float raw=.0;
	float first=.52/width;
	for(int i=0;i<5;i++){
		if(float(i)>=count) break;
		vec4 u=(vec4(1.,2.,3.,4.)+float(i)*4.)*stride;
		vec4 f=first+(1.-first)*u*u*u;
		vec4 scene=vec4(
			textureLod(scene_depth,start.xy+f.x*delta.xy,0.).r,
			textureLod(scene_depth,start.xy+f.y*delta.xy,0.).r,
			textureLod(scene_depth,start.xy+f.z*delta.xy,0.).r,
			textureLod(scene_depth,start.xy+f.w*delta.xy,0.).r);
		bvec4 behind=greaterThan(scene,start.z+f*delta.z);
		if(any(behind)){
			if(behind.x){ right=f.x; raw=scene.x; }
			else if(behind.y){ left=f.x; right=f.y; raw=scene.y; }
			else if(behind.z){ left=f.y; right=f.z; raw=scene.z; }
			else{ left=f.z; right=f.w; raw=scene.w; }
			break;
		}
		left=f.w;
	}
	if(right<=.0) return vec3(0.);
	// Binary search in screen space. A planar surface has linear hardware
	// depth, including at grazing angles. Preserve the last valid texel.
	float interval=right-left;
	for(int j=0;j<6;j++){
		if((right-left)*width<.65) break;
		float mid=.5*(left+right);
		float z=textureLod(scene_depth,start.xy+mid*delta.xy,0.).r;
		if(z>start.z+mid*delta.z){ right=mid; raw=z; }
		else left=mid;
	}
	float s=right*clip;
	float t=limit*s*a.w/mix(b.w,a.w,s);
	vec3 q=v+ray*t;
	float z=-ip[3].z/(ip[2].w*raw+ip[3].w);
	float err=abs(z+q.z);
	vec2 hit=start.xy+right*delta.xy;
	float thick=.028+.023*t+.009*interval*width;
	float height=dot(q*(z/max(.01,-q.z))-v,up);
	float confidence=border_weight(hit)*(1.-smoothstep(.27*thick,thick,err));
	confidence*=smoothstep(-.005,.015,height)*smoothstep(.002,.09,rise);
	confidence*=1.-smoothstep(reach*.57,reach,t);
	return vec3(hit,confidence);
}
