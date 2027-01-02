shader_type spatial;
render_mode unshaded, depth_draw_never;
// Only full-size street and platform glazing uses the transparent queue.
// Its opaque cage remains in the usual iron and brass draw streams.
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// Pressure deltas are shared with the shaded lights. Zero is steady.
uniform float supply[256];
#include "lamp_optics.gdshaderinc"

varying vec3 model;
varying vec3 surface;
varying flat vec3 edges;
varying flat vec2 key;
varying flat float form;
varying flat float flow;
varying flat mat3 axes;

void vertex() {
	vec3 scale = vec3(length(MODELVIEW_MATRIX[0].xyz),
		length(MODELVIEW_MATRIX[1].xyz),length(MODELVIEW_MATRIX[2].xyz));
	model = VERTEX*scale;
	surface = NORMAL;
	edges = .5*scale;
	key = fract(INSTANCE_CUSTOM.zz*vec2(17.849,73.461)+scale.xy*.231);
	form = INSTANCE_CUSTOM.y;
	flow = 1.;
	if(INSTANCE_CUSTOM.w < -.5) flow += supply[clamp(int(-INSTANCE_CUSTOM.w)-1,0,255)];
	axes = mat3(MODELVIEW_MATRIX[0].xyz/scale.x,
		MODELVIEW_MATRIX[1].xyz/scale.y,MODELVIEW_MATRIX[2].xyz/scale.z);
}

void fragment() {
	float opacity, rough;
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 eye = VIEW*axes;
	ALBEDO = lamp_glass(model,edges,surface,eye,facing,form,key,COLOR.rgb,rough,opacity,flow);
	ALPHA = opacity;
}
