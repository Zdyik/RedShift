// Back face of the same displaced mesh that renders the air/water interface.
// All directions below are from the submerged observer towards the surface.
#include "res://shaders/dive_optics.gdshaderinc"
#include "res://shaders/ripple_spectrum.gdshaderinc"

// Short, dark meniscus and the narrow light it catches on the far side.
// Measure the edge in screen pixels instead of world depth at grazing angles.
float dive_rim(vec3 at,mat4 ip){
	float near_clip=-ip[3].z/(ip[2].w+ip[3].w);
	float pixels=max(.0,-at.z-near_clip)/clamp(fwidth(at.z),.00002,.0013);
	return 1.-.51*exp(-.21*pixels)+.24*exp(-.93*abs(pixels-5.5));
}

// Reproject the transmitted ray. Reject samples from the submerged side of
// a silhouette (especially the near half of a boat or a bridge abutment).
vec3 dive_through(vec3 at,vec3 dir,mat4 proj,mat4 inv_proj,vec3 up,vec2 uv,vec3 sky){
	float run=18.;
	float trust=1.;
	vec2 pick=uv;
	// A ray in homogeneous space projects onto one screen-space line.
	// Its direction and its allowed displacement are constant per ray.
	vec2 advance=(proj*vec4(dir,0.)).xy*.5+(uv-.5)*dir.z;
	vec2 available=max(mix(uv,1.-uv,step(vec2(0.),advance)),vec2(.0001));
	vec2 ratio=abs(advance)/available;
	float bound=max(ratio.x,ratio.y);
	for(int i=0;i<2;i++){
		// Fade the angular displacement into the available screen margin
		// instead of replacing an off-screen pier with a bright sky halo.
		float projected=run/max(.02,-at.z-dir.z*run);
		float extent=projected*bound;
		float shift=.43+.48*(1.-exp(-max(.0,extent-.43)/.48));
		pick=uv+advance*min(projected,shift/max(.00001,bound));
		float raw=textureLod(dive_z,pick,0.).r;
		vec4 eye_pos=inv_proj*vec4(pick*2.-1.,raw,1.);
		vec3 hit=eye_pos.xyz/max(.000001,eye_pos.w);
		trust=smoothstep(-.038,.059,dot(hit-at,up))*smoothstep(-.01,.12,at.z-hit.z);
		run=clamp(length(hit-at),.03,120.);
	}
	vec3 direct=textureLod(dive_scene,pick,0.).rgb;
	if(trust<1.){
		// A hull or pier at the refracted UV can hide the air-side hit.
		// Use its shaded contact colour, bounded by the undisplaced ray.
		// A sky fallback here would outline the entire object in white.
		vec3 intact=textureLod(dive_scene,uv,0.).rgb;
		vec3 contact=min(intact,direct*.81+sky*.055);
		return mix(contact,direct,trust);
	}
	return direct;
}

// March only reflected rays. Outside the opaque screen buffer a submerged
// reflection sees the water column, never an unattenuated strip of sky.
vec3 dive_mirror(vec3 at,vec3 dir,mat4 proj,mat4 inv_proj,vec3 up,vec3 reflected,float kind,vec2 uv){
	vec3 veil=dive_water(kind,1.4,reflected);
	float step_m=.061+min(10.,length(at))*.022;
	float path=step_m;
	vec2 advance=(proj*vec4(dir,0.)).xy*.5+(uv-.5)*dir.z;
	vec2 available=max(mix(uv,1.-uv,step(vec2(0.),advance)),vec2(.000001));
	vec2 ratio=abs(advance)/available;
	float limit=min(20.,-at.z/max(.00001,max(ratio.x,ratio.y)+dir.z));
	float height=dot(at,up);
	for(int j=0;j<13;j++){
		float w=-at.z-path*dir.z;
		if(path>limit || w<.035) break;
		vec2 pick=uv+advance*(path/w);
		float raw=textureLod(dive_z,pick,0.).r;
		float inv_z=inv_proj[2].w*raw+inv_proj[3].w;
		float gap=w*inv_z+inv_proj[3].z;
		if(gap>.0 && gap<(step_m*1.45+.11)*inv_z
			&& (height+reflected.y*path)*(-inv_proj[3].z)<(height-.024)*w*inv_z){
			vec3 sample_rgb=textureLod(dive_scene,pick,0.).rgb;
			vec3 bounce=dive_path(sample_rgb,reflected,path,.5,kind);
			return mix(veil,bounce,dive_edge(pick)*(1.-smoothstep(6.,17.,path)));
		}
		step_m*=1.33;
		path+=step_m;
	}
	return veil;
}

vec3 dive_exit(vec3 at, mat4 view, mat4 iv, mat4 proj, mat4 ip, vec2 uv, float level, float kind){
	vec3 ray=normalize(mat3(iv)*at);
	vec3 world=iv[3].xyz+mat3(iv)*at;
	vec2 patch=world.xz+dive_offset;
	float footprint=length(fwidth(patch));
	vec3 geometric=mat3(iv)*normalize(cross(dFdx(at),dFdy(at)));
	if(geometric.y<.0) geometric=-geometric;
	vec2 slopes=dive_chop(patch,TIME)*(.038+.019*min(1.,kind));
	vec4 micro=ripple_band(patch*.65,.42*footprint,TIME*.81);
	slopes-=micro.xy*(.28+.12*min(1.,kind));
	vec3 n=normalize(mix(vec3(.0,1.,.0),geometric,.62)+vec3(slopes.x,.0,slopes.y));
	vec3 up=view[1].xyz;
	float metres=length(at);
	float below=max(.0,level-iv[3].y);
	// Water to air. Negative radicand means total internal reflection.
	float mu=clamp(dot(ray,n),.0,1.);
	const float eta=1.333;
	float k=1.-eta*eta*(1.-mu*mu);
	float ct=sqrt(max(.0,k));
	float rs=(eta*mu-ct)/max(.0001,eta*mu+ct);
	float rp=(mu-eta*ct)/max(.0001,mu+eta*ct);
	float fresnel=k<=.0 ? 1. : .5*(rs*rs+rp*rp);
	vec3 through=vec3(.0);
	vec3 back=vec3(.0);
	if(k>.0){
		vec3 out_ray=eta*ray+(ct-eta*mu)*n;
		vec3 sky=mix(vec3(.085,.13,.17),vec3(.45,.67,.84),sqrt(dive_day()));
		sky*=.63+.46*max(.0,out_ray.y);
		if(kind>1.5) sky=vec3(.069,.039,.08);
		through=dive_through(at,mat3(view)*out_ray,proj,ip,up,uv,sky);
		through*=vec3(.79,.95,.98);
	}
	if(fresnel>.045){
		vec3 refl=reflect(ray,n);
		back=dive_mirror(at,mat3(view)*refl,proj,ip,up,refl,kind,uv);
	}
	float ridge=dot(n.xz,vec2(.86,-.52));
	float fold=micro.w*.41;
	back*=max(.44,1.+2.63*ridge+.24*fold);
	vec3 light=mix(through,back,fresnel);
	light+=vec3(.019,.044,.052)*(.31+dive_day())*(.63+1.44*slopes.x+.55*fold);
	vec3 colour=dive_path(light,ray,metres,below,kind);
	vec3 sun=-refract(-normalize(dive_light.xyz),vec3(0.,1.,0.),.75019);
	colour+=dive_shafts(iv[3].xyz,ray,metres,below,kind,sun);
	// Darken the contact at the near clip, including when a wave rolls
	// completely across the lens. Keep the effect off distant geometry.
	return colour*dive_rim(at,ip);
}
