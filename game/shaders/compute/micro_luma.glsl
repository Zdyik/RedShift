#[compute]
#version 450
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0) uniform sampler2D hdr;
layout(set=0,binding=1) uniform sampler2D depth;
layout(set=0,binding=2,rg16f) uniform restrict writeonly image2D field;
void main(){
	ivec2 p=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(p,imageSize(field))))return;
	vec3 rgb=texelFetch(hdr,p,0).rgb;
	float stops=log2(.045+max(0.,dot(rgb,vec3(.2126,.7152,.0722))));
	imageStore(field,p,vec4(stops,texelFetch(depth,p,0).r,0.,0.));
}
