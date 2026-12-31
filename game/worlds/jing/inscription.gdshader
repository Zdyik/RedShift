shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibre : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D polish : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 cell = vec4(0.,0.,1.,1.);
varying flat vec2 size_m;
varying flat float front;
varying vec2 panel;

void vertex() {
	size_m = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	// Derive the face from the blank rather than BoxMesh's unfolded UVs.
	front = step(.99,NORMAL.z);
	panel = vec2(VERTEX.x,-VERTEX.y)+.5;
}

float leaf_coverage(vec3 paint) {
	return smoothstep(.096,.38,paint.r)*smoothstep(.047,.22,paint.g);
}

void fragment() {
	// Keep the gradient of the entire board even when clamping the edge
	// inward to avoid ink from another shop at oblique viewing angles.
	vec2 pixel = 1. / vec2(textureSize(sheet, 0));
	vec2 point = cell.xy + panel * cell.zw;
	vec2 inset = min(cell.zw * .16, pixel * 2. + fwidth(point) * 1.16);
	vec2 at = clamp(point, cell.xy + inset, cell.xy + cell.zw - inset);
	vec3 stain = textureGrad(sheet, at, dFdx(point), dFdy(point)).rgb;
	// Keep rays of timber continuous underneath writing and bare lacquer.
	vec2 board = (panel-.5)*size_m;
	vec2 axes = size_m.x>size_m.y ? board.yx : board;
	float seed = fract(cell.x*.41+cell.y*.72+cell.z*2.31);
	vec2 cut = vec2(.168+.113*floor(seed*6.)+axes.x*.061,seed+axes.y*.59);
	vec3 wood = texture(grain,cut).rgb;
	vec2 grooves = texture(fibre,cut).xy;
	float gloss = texture(polish,cut).r;
	float fine = (1.-smoothstep(.002,.019,length(fwidth(board))))*front;
	float edge = min(size_m.x*.5-abs(board.x),size_m.y*.5-abs(board.y));
	float shadow = 1.-smoothstep(.002,.034,edge);
	float scuff = smoothstep(.47,.80,gloss+.31*wood.r+.12*shadow);
	float pigment = leaf_coverage(stain)*front;
	// Shell white stays chalky. Gold leaf breaks over rough grain and
	// catches a narrow highlight from the direction of the lantern.
	float gilt = smoothstep(.10,.42,stain.r-stain.b)*pigment;
	gilt *= 1.-.63*scuff;
	vec3 finish = stain*(.83+.57*wood.g+.17*pigment);
	float bare = clamp((.07+.28*scuff)*shadow+.11*scuff,0.,.45);
	finish = mix(finish,wood*vec3(.77,.47,.27),bare);
	ALBEDO = mix(wood*vec3(.59,.33,.17),finish,front);
	METALLIC = .62*gilt;
	AO = mix(.76,1.-.39*shadow,front);
	float relief = fine*(.00048*wood.r-.0024*pigment+.00035*gilt-.0013*shadow);
	NORMAL = relief_normal(VERTEX,NORMAL,cut,grooves,(.26+.19*scuff)*fine);
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.79);
	float dry = clamp(.49+.22*gloss+.07*shadow+.07*pigment-.31*gilt,.31,.84);
	if(finish_detail && front>.5 && fine>0.){
		tooling(VERTEX,panel.yx*size_m.yx*vec2(1.29,3.13),2.,fine,.48*gilt,.0,NORMAL,dry);
	}
	ROUGHNESS = filtered_roughness(dry,NORMAL);
}
