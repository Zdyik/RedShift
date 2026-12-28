// Keep quarry cuts tied to the slab. The existing stone shader supplies
// the joints and their normals. Here only the grain of the cut is changed.
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D quarry_stock : source_color, filter_linear_mipmap, repeat_disable;

// Mean linear reflectance per stone, measured away from the sheet edges.
// Retain a little of its hue without whitening every dark paving slab.
vec4 quarry_cut(float id, vec2 chart, float footprint) {
	vec3 mean;
	if(id<3.) mean=id<1.?vec3(.452,.429,.410):(id<2.?vec3(.557,.308,.178):vec3(.452,.358,.290));
	else if(id<6.) mean=id<4.?vec3(.477,.453,.425):(id<5.?vec3(.124,.153,.195):vec3(.384,.373,.374));
	else mean=id<7.?vec3(.087,.086,.090):(id<8.?vec3(.153,.145,.140):vec3(.262,.258,.256));
	vec3 mineral=patina_repeat(quarry_stock,id,chart,footprint);
	vec3 weights=vec3(.24,.65,.11);
	float neutral=dot(mean,weights);
	vec3 cut=(mineral-mix(mean,vec3(neutral),.25))/(neutral+.061);
	float detail=1.-smoothstep(.044,.155,footprint);
	cut=clamp(cut,vec3(-.61),vec3(.86))*detail;
	return vec4(cut,dot(cut,weights));
}
