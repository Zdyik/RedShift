extends RefCounted
## HDR history in raster space, before FSR2. Field and history are immutable
## for this dispatch. Never read a neighbour of the image being modified.
const CODE:="""#version 450
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform image2D color;
layout(set=0,binding=1) uniform sampler2D motion;
layout(set=0,binding=2) uniform sampler2D field;
layout(set=0,binding=3) uniform sampler2D history;
layout(set=0,binding=4,rgba16f) uniform writeonly image2D outgoing;
layout(push_constant,std430) uniform Parameters {
	mat4 to_previous;
	vec2 step_uv;
	float padding;
	float confidence;
	vec2 jitter_delta;
	float depth_bias;
	float depth_scale;
} p;
const vec3 Y=vec3(.2126,.7152,.0722);

// A compact cubic reconstruction. Combine the two positive taps on each
// axis using hardware interpolation. Drop the four low-weight corners and
// normalise, suppressing repeated bilinear softening on fine trim.
vec3 rebuild(vec2 uv){
	vec2 grid=uv/p.step_uv-.5;
	vec2 t=fract(grid), b=(floor(grid)+.5)*p.step_uv;
	vec2 left=-.5*t*(1.-t)*(1.-t), right=-.5*(1.-t)*t*t;
	vec2 middle=1.-left-right;
	vec2 pos=b+p.step_uv*t*(.5+t*(2.-1.5*t))/middle;
	vec2 w0=left*middle.yx, w1=right*middle.yx;
	float wm=middle.x*middle.y;
	vec3 c=textureLod(history,pos,0.).rgb*wm
		+textureLod(history,vec2(b.x-p.step_uv.x,pos.y),0.).rgb*w0.x
		+textureLod(history,vec2(b.x+2.*p.step_uv.x,pos.y),0.).rgb*w1.x
		+textureLod(history,vec2(pos.x,b.y-p.step_uv.y),0.).rgb*w0.y
		+textureLod(history,vec2(pos.x,b.y+2.*p.step_uv.y),0.).rgb*w1.y;
	return max(vec3(0.),c/(wm+w0.x+w0.y+w1.x+w1.y));
}

vec3 resolve(ivec2 xy,vec2 cur,vec3 now,float weight){
	vec2 uv=(vec2(xy)+.5)*p.step_uv;
	vec4 clip=p.to_previous*vec4(uv*vec2(2.,-2.)+vec2(-1.,1.),1.-2.*cur.y,1.);
	if(clip.w<=0.)return now;
	vec2 prev=clip.xy/clip.w*vec2(.5,-.5)+.5;
	vec2 delta=texelFetch(motion,xy,0).rg;
	float travel=0.;
	if(any(notEqual(delta,vec2(-1.)))){
		vec2 moving=uv+delta+p.jitter_delta;
		travel=length((moving-prev)/p.step_uv);
		// Follow slow moving geometry, never pull wall colours onto traffic.
		if(travel>1.5)return now;
		prev=moving;
		weight*=1.-smoothstep(.14,1.5,travel);
	}
	float speed=length((prev-uv-p.jitter_delta)/p.step_uv);
	weight*=1.-smoothstep(1.5,8.,speed);
	if(weight<=.0||any(lessThan(prev,2.*p.step_uv))||any(greaterThan(prev,1.-2.*p.step_uv)))return now;
	// Test individual depths. The bilinear depth of a railing against a
	// distant wall can fall in empty space even when the rail is visible.
	float expected=.5-.5*clip.z/clip.w;
	vec4 depths=textureGather(history,prev,3);
	float tol=max(expected+p.depth_bias,1.e-6);
	vec4 dz=abs(depths-expected)/tol;
	float closest=min(min(dz.x,dz.y),min(dz.z,dz.w));
	if(closest>.052){
		// A previously uncovered subpixel line just hit the sampling grid.
		// Only admit partial coverage when it has the same rear surface
		// on BOTH sides. Never blend across a one-sided disocclusion.
		if(travel>.12||speed>1.6||any(lessThan(depths,vec4(0.))))return now;
		vec4 rear=vec4(textureLod(field,uv-vec2(p.step_uv.x,0.),0.).g,textureLod(field,uv+vec2(p.step_uv.x,0.),0.).g,
			textureLod(field,uv-vec2(0.,p.step_uv.y),0.).g,textureLod(field,uv+vec2(0.,p.step_uv.y),0.).g);
		vec4 rel=abs(rear-expected)/tol;
		float isolated=max(min(rel.x,rel.y),min(rel.z,rel.w));
		float back=textureLod(history,prev,0.).a;
		vec4 err=abs(rear-back)/tol;
		float match=min(max(err.x,err.y),max(err.z,err.w));
		float coverage=smoothstep(.035,.105,isolated)*(1.-smoothstep(.02,.078,match));
		if(coverage<=.0)return now;
		vec3 h=textureLod(history,prev,0.).rgb;
		return mix(now,h,.235*coverage*weight);
	}
	float spread=max(max(dz.x,dz.y),max(dz.z,dz.w));
	float border=smoothstep(.014,.07,spread);
	weight*=1.-smoothstep(.009,.052,closest);
	weight*=1.-border*(.16+.84*smoothstep(.06,.42,travel));
	if(any(lessThan(depths,vec4(0.))))return now;
	vec2 d=p.step_uv;
	vec4 block=vec4(textureLod(field,uv-vec2(d.x,0.),0.).r,textureLod(field,uv+vec2(d.x,0.),0.).r,
		textureLod(field,uv-vec2(0.,d.y),0.).r,textureLod(field,uv+vec2(0.,d.y),0.).r);
	float low=min(cur.x,min(min(block.x,block.y),min(block.z,block.w)));
	float high=max(cur.x,max(max(block.x,block.y),max(block.z,block.w)));
	float detail=smoothstep(.04,.36,high-low);
	vec3 linear=textureLod(history,prev,0.).rgb;
	vec3 old=mix(linear,rebuild(prev),.28+.47*border);
	float old_y=dot(Y,old);
	float stops=log2(.045+old_y);
	// A subpixel, stationary wire may go entirely unsampled for one
	// jitter. Require the same backing surface on both sides of the old
	// wire. A broad reveal behind a passing train cannot meet this test.
	float gap=0.;
	if(border>.0&&travel<.10&&speed<1.6&&detail<.55&&(stops<low-.08||stops>high+.08)
			&&all(greaterThanEqual(depths,vec4(0.)))){
		vec2 delta=d*1.35;
		vec4 sides=vec4(textureLod(history,prev+vec2(delta.x,0.),0.).a,textureLod(history,prev-vec2(delta.x,0.),0.).a,
			textureLod(history,prev+vec2(0.,delta.y),0.).a,textureLod(history,prev-vec2(0.,delta.y),0.).a);
		sides=abs(sides-expected)/tol;
		float support=min(max(sides.x,sides.y),max(sides.z,sides.w));
		gap=(1.-smoothstep(.025,.115,support))*smoothstep(.032,.12,spread);
	}
	float bounded=clamp(stops,low-.026-gap*2.35,high+.026+gap*1.25);
	weight*=1.-smoothstep(.04,.53,abs(bounded-stops));
	weight*=.30+.70*max(gap*.94,detail);
	// A chromatic change with almost constant luminance is common on
	// animated signs. Reject hue history independently from brightness.
	float current_y=dot(Y,now);
	vec3 chroma=(old-old_y)/(old_y+.055)-(now-current_y)/(current_y+.055);
	weight*=1.-.73*smoothstep(.68,1.45,length(chroma));
	// A run wider than one pixel has a stable interior. Hold onto its
	// contrast rather than feeding background radiance across the edge.
	if(border>.0&&detail>.5){
		float rear=abs(textureLod(history,prev,0.).a-expected)/tol;
		// Keep a majority-covered foreground sample dark. For thin
		// silhouettes on a brighter sky the two depths must never average.
		float foreground=smoothstep(.045,.14,(expected-textureLod(history,prev,0.).a)/tol);
		weight*=1.-(.23+.53*foreground)*border*smoothstep(.015,.11,rear);
	}
	vec3 safe=old*clamp((exp2(bounded)-.045)/max(old_y,.0001),.0,1.6);
	// Limit isolated HDR flashes in a compressed intensity domain.
	float relative=(dot(Y,now)+.38)/(dot(Y,safe)+.38);
	float gain=clamp(relative,.72,1.42);
	return mix(now,safe,weight*gain/(1.-weight+weight*gain));
}

void main(){
	ivec2 xy=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(xy,imageSize(color))))return;
	vec4 now=imageLoad(color,xy);
	vec2 cur=texelFetch(field,xy,0).rg;
	float z=p.depth_scale/max(cur.y+p.depth_bias,1.e-8);
	float weight=p.confidence*smoothstep(14.,42.,z);
	if(weight>0. && cur.y>1.e-7){
		now.rgb=resolve(xy,cur,now.rgb,weight);
		imageStore(color,xy,now);
	}
	vec2 velocity=texelFetch(motion,xy,0).rg;
	bool moving_sample=any(notEqual(velocity,vec2(-1.))) && length(velocity/p.step_uv)>1.75;
	imageStore(outgoing,xy,vec4(now.rgb,moving_sample?-cur.y:cur.y));
}
"""
