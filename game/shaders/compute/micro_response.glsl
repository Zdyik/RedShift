#[compute]
#version 450
// Godot 4.8 Forward+ sends internal HDR alpha to FSR2 as its reactive mask.
// Only change the amount of history trusted. Never displace receiver albedo,
// overwrite geometry velocities, or read a neighbour being written here.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform restrict image2D color;
layout(set=0,binding=1) uniform sampler2D motion;
layout(set=0,binding=2) uniform sampler2D current_field;
layout(set=0,binding=3) uniform sampler2D old_field;
layout(push_constant,std430) uniform Parameters {
	mat4 to_previous;
	vec2 step_uv;
	float near_z;
	float strength;
	vec2 jitter_delta;
	vec2 padding;
} p;

// Four bilinear footprints suppress projection jitter. This filtering only
// drives the confidence mask; neither the image nor the shadow is blurred.
vec4 footprint(sampler2D field,vec2 uv){
	vec2 d=.675*p.step_uv;
	return vec4(textureLod(field,uv-d,0.).r,textureLod(field,uv+d,0.).r,
		textureLod(field,uv+vec2(d.x,-d.y),0.).r,textureLod(field,uv+vec2(-d.x,d.y),0.).r);
}
void main(){
	ivec2 xy=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(xy,imageSize(color))))return;
	vec2 cur=texelFetch(current_field,xy,0).rg;
	if(cur.y<p.near_z/55.)return;
	vec2 uv=(vec2(xy)+.5)*p.step_uv;
	vec2 delta=texelFetch(motion,xy,0).rg;
	// The FSR2 motion pass clears static pixels to (-1,-1) and draws only
	// dynamic surfaces over them. The camera matrices include jitter,
	// whereas the geometry velocities have it removed by Forward+.
	vec4 prev=p.to_previous*vec4(uv*vec2(2.,-2.)+vec2(-1.,1.),1.-2.*cur.y,1.);
	if(prev.w<=0.)return;
	vec2 prev_uv=prev.xy/prev.w*vec2(.5,-.5)+.5;
	if(any(notEqual(delta,vec2(-1.))))prev_uv=uv+delta+p.jitter_delta;
	if(any(lessThan(prev_uv,vec2(0.)))||any(greaterThan(prev_uv,vec2(1.))))return;
	float speed=length((prev_uv-uv-p.jitter_delta)/p.step_uv);
	if(speed>24.)return;
	vec2 old=textureLod(old_field,prev_uv,0.).rg;
	float predicted=.5-.5*prev.z/prev.w;
	// Leave newly exposed geometry and strong parallax to FSR2's depth rejection.
	if(abs(old.y-predicted)>.065*max(predicted,.00001))return;
	vec4 a=footprint(current_field,uv);
	vec4 b=footprint(old_field,prev_uv);
	float drift=abs(dot(a-b,vec4(.25)));
	float edge=max(length(a-a.wxyz),length(b-b.wxyz));
	float change=abs(cur.x-old.x);
	// A coherent moving transition is more reliable than one flickering
	// subpixel sample. Limit the response at high camera speeds.
	// A high-contrast grating can alternate one tap while the other
	// three remain stationary. Only coherent changes need a fast reset.
	float aligned=abs(dot(a-b,vec4(1.)))/(.001+dot(abs(a-b),vec4(1.)));
	float agreement=smoothstep(.38,.87,aligned);
	float react=smoothstep(.14,.74,drift)*smoothstep(.15,.68,edge+change*.5)*mix(.10,1.,agreement);
	react*=p.strength*(1.-smoothstep(5.,24.,speed))*(1.-smoothstep(30.,55.,p.near_z/cur.y));
	if(react>.005){
		vec4 c=imageLoad(color,xy);
		c.a=max(c.a,react);
		imageStore(color,xy,c);
	}
}
