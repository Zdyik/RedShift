#[compute]
#version 450
// Diagnostic only. Reduce GPU velocity and reactive alpha without copying
// private render targets or modifying their usage flags.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0) uniform sampler2D velocity;
layout(set=0,binding=1) uniform sampler2D hdr;
layout(set=0,binding=2,std430) buffer Counters {
	uint moving;
	uint floor_speed;
	uint floor_response;
	uint displaced;
	uint total;
} tally;
void main(){
	ivec2 p=ivec2(gl_GlobalInvocationID.xy)*3;
	ivec2 res=textureSize(velocity,0);
	if(any(greaterThanEqual(p,res)))return;
	float y=float(p.y)/float(res.y);
	// Fixed-camera bench. FSR2 leaves static geometry at (-1,-1).
	vec2 mv=texelFetch(velocity,p,0).xy;
	float delta=all(equal(mv,vec2(-1.)))?0.:length(mv*vec2(res));
	uint q=uint(round(delta*1000.0));
	if(y>.54 && y<.65)atomicMax(tally.moving,q);
	if(y>.73 && y<.79){
		atomicMax(tally.floor_speed,q);
		atomicMax(tally.floor_response,uint(round(texelFetch(hdr,p,0).a*1000.)));
	}
	if(delta>.02)atomicAdd(tally.displaced,1u);
	atomicAdd(tally.total,1u);
}
