shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/contact_receiver.gdshaderinc"

// Derive the feather at the vertices. Both UV channels are in metres,
// avoiding a 3.92 mm quantisation step on thin book and pen contacts.
varying flat vec2 profile;
void vertex(){
	profile=vec2(max(.001,abs(UV.x)-UV2.x),CUSTOM0.y);
}
void fragment(){
	vec2 base=UV2;
	float feather=profile.x;
	float radius=min(base.x,base.y)*profile.y;
	vec3 pt=supported_point(UV,VERTEX,NORMAL,SCREEN_UV,INV_PROJECTION_MATRIX,feather>.09?.021:.008);
	float d=edge_distance(pt.xy,base,radius);
	float lifted=1.-smoothstep(.30,.48,COLOR.a);
	float loss=seat_visibility(d,feather,COLOR.a,lifted);
	loss*=pt.z*(1.-smoothstep(10.,15.,length(VERTEX)));
	ALBEDO=seat_filter(loss,COLOR.rgb);
	ALPHA=1.;
}
