#[compute]
#version 450
// Near-field only. Sample the opaque HDR image before any workgroup writes
// into it. Store a bounded RGB attenuation, not a copy of the lit scene.
layout(local_size_x=8, local_size_y=8) in;
layout(rgba16f, set=0, binding=0) readonly uniform image2D lighting;
layout(set=0, binding=1) uniform sampler2D depth_tex;
layout(rgba8, set=0, binding=2) writeonly uniform image2D response;
layout(push_constant, std430) uniform Params {
	vec2 size;
	float near_p;
	float far_p;
	vec4 light_dir;
	float tan_half_y;
	float aspect;
	float max_dist;
	float thickness;
} p;

const vec3 luma = vec3(.2126, .7152, .0722);
float depth_at(ivec2 pixel) {
	float d = texelFetch(depth_tex,pixel,0).r;
	return p.far_p*p.near_p / (p.near_p + d*(p.far_p-p.near_p));
}

vec3 delta_pos(ivec2 offset, float sample_z, float z, vec3 ray, vec2 pixel_step) {
	return ray*(sample_z-z) + vec3(vec2(offset)*pixel_step*sample_z,0.);
}

// Reconstruct on the same side of an edge. A foreground silhouette must
// not tilt the normal of the wall behind it.
vec3 tangent_at(ivec2 pixel, ivec2 off, float z, vec3 ray, vec2 step_uv) {
	float a=depth_at(pixel+off), b=depth_at(pixel-off);
	return abs(a-z)<abs(b-z) ? delta_pos(off,a,z,ray,step_uv) : -delta_pos(-off,b,z,ray,step_uv);
}

vec3 nearby(ivec2 pix, float z, float edge) {
	vec2 step_uv=vec2(p.aspect,-1.)*(2.*p.tan_half_y)/p.size;
	float pitch=z*abs(step_uv.y);
	// 6 cm is the maximum distance between the two visible surfaces.
	// Bound the projected kernel as well, so it never crosses the viewport.
	float radius=min(32.,min(.059/pitch,edge-.6));
	if(radius<2.6) return vec3(1.);
	vec3 local=max(imageLoad(lighting,pix).rgb,vec3(0.));
	float lum=dot(local,luma);
	float blend=(1.-smoothstep(5.,10.,z))*(1.-smoothstep(.55,1.9,lum))*smoothstep(2.6,7.,radius);
	if(blend<.001) return vec3(1.);
	vec3 ray=vec3((vec2(pix)+.5-.5*p.size)*step_uv,-1.);
	vec3 dx=tangent_at(pix,ivec2(1,0),z,ray,step_uv);
	vec3 dy=tangent_at(pix,ivec2(0,1),z,ray,step_uv);
	vec3 normal=cross(dy,dx);
	if(dot(normal,normal)<1.e-18) return vec3(1.);
	normal=normalize(normal);

	float blocked=0.;
	vec3 reflected=vec3(0.);
	// Fixed directions: the result is stable without a temporal history.
	for(int i=0;i<8;++i){
		float a=(float(i)+.31)*.785398163;
		vec2 dir=vec2(cos(a),sin(a));
		float horizon=0.;
		ivec2 hit=pix;
		for(int j=0;j<3;++j){
			float step_px=j==0 ? 1.65 : (j==1 ? sqrt(1.65*radius) : radius);
			ivec2 off=ivec2(round(dir*step_px));
			float other=depth_at(pix+off);
			vec3 v=delta_pos(off,other,z,ray,step_uv);
			float d2=dot(v,v);
			float h=max(0.,dot(v,normal)-max(.00014,.16*pitch))*inversesqrt(max(1.e-10,d2));
			// Reject unrelated depth layers and grazing coplanar samples.
			float occ=h*h*(1.-smoothstep(.00012,.0036,d2));
			if(occ>horizon){ horizon=occ; hit=pix+off; }
		}
		if(horizon<.008) continue;
		vec3 incoming=clamp(imageLoad(lighting,hit).rgb,vec3(0.),vec3(1.5));
		float energy=dot(incoming,luma);
		// A bright adjacent surface returns more flux than dark rubber.
		// Use chromaticity only for a small share. No glow across silhouettes.
		vec3 tint=clamp((incoming+.035)/(energy+.035),vec3(.45),vec3(1.85));
		reflected+=horizon*tint*min(energy/(lum+.045),1.25);
		blocked+=horizon;
	}
	// Most broad occlusion and indirect light already come from SSAO/SSIL.
	// Protect the highlights, leave the original hue in open areas.
	vec3 loss=max(.65*blocked-.238*reflected,vec3(0.))*.125;
	return vec3(1.)-min(loss,vec3(.37))*blend;
}
void main(){
	ivec2 pix=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(pix,ivec2(p.size)))) return;
	float z=depth_at(pix);
	vec2 border=min(vec2(pix),p.size-1.-vec2(pix));
	float edge=min(border.x,border.y);
	vec3 ratio=vec3(1.);
	if(z<10. && edge>=4.) ratio=nearby(pix,z,edge);
	imageStore(response,pix,vec4(ratio,1.));
}
