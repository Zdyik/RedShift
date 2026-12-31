#include "res://shaders/vesper/neon_drive.gdshaderinc"

// The road and passing vehicles reflect the same streamed shop atlas.
// Rows follow local curb direction. Negative Y marks a ray beyond the atlas.
uniform sampler2D sign_map : filter_nearest, repeat_disable;
uniform vec2 map_cell = vec2(-100000.);
ivec2 frontage_index(bool ns, float across, float cross_hit, float u, out float along){
	float side_count=textureSize(sign_map,0).y>=200?5.:3.;
	vec2 block=floor((ns?vec2(cross_hit,u):vec2(u,cross_hit))/192.)-map_cell+floor(side_count*.5);
	int side=ns?(across>0.?3:1):(across>0.?2:0);
	along=(mod(u,192.)-96.)*((side==3 || side==0)?1.:-1.);
	if(any(lessThan(block,vec2(0.))) || any(greaterThanEqual(block,vec2(side_count))))return ivec2(-1);
	return ivec2(int(clamp((along+96.)*2.,0.,383.)),int(block.x+side_count*block.y)*8+side*2);
}
