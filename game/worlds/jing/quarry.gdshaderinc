#include "res://shaders/patina.gdshaderinc"
uniform sampler2D quarry_sheet : source_color, filter_linear_mipmap, repeat_disable;

// Use the same beds along the street and across the bridge. Neither chart
// is screen projected. 'width' is measured before changing courses or
// offsetting individual blocks, otherwise the joint gets a stripe of blur.
void quarry_cut(float id,vec2 uv,float width,float strength,
		inout vec3 color,inout float rough,inout float height) {
	vec3 stone_cut = patina_repeat(quarry_sheet,id,uv,width);
	float luma = dot(stone_cut,vec3(.25,.65,.1));
	float vein = clamp(log2((luma+.046)*4.1)*.39,-.69,.74);
	vec3 pigment = (stone_cut-luma)/(.091+luma);
	color *= 1.+strength*clamp(.76*vein+.61*pigment,vec3(-.64),vec3(.82));
	rough = clamp(rough-strength*.16*vein,.14,.97);
	height += .0036*vein*strength;
}
