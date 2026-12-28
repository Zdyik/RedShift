// Notices, tags, stencils and labels cut out of assets/aboard/papers.webp. scripts/crew_kit.gd lays them down.
// COLOR.r is 1 for a printed label and 0 for paper.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
	vec4 t=texture(art,UV);
	ALPHA=t.a;
	ALPHA_SCISSOR_THRESHOLD=.5;
	float label=COLOR.r;
	ALBEDO=FRONT_FACING?t.rgb*mix(.80,.70,label):vec3(.60,.58,.53);
	ROUGHNESS=mix(.84,.40,label);
	SPECULAR=mix(.25,.5,label);
}
