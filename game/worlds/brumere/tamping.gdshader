shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 chart;
varying float exposure;
varying flat float tone;

void vertex(){
	// All vertices of one chip share an id. Slide each cluster along its
	// own sleeper, keeping the bottom of the chip inside the ballast.
	vec2 random = hash22(vec2(INSTANCE_CUSTOM.z*71.,UV.x*3.4));
	vec2 centre = vec2((UV.x<6.?-1.:1.)*(.111+UV.y*(.33+1.67*random.y)),(random.x-.5)*2.79);
	float distance_m = length(MODEL_MATRIX[3].xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade = 1.-smoothstep(13.,26.,distance_m);
	VERTEX *= fade;
	VERTEX.xz += centre;
	VERTEX.y += .024;
	chart = VERTEX.xz*.36+random;
	exposure = smoothstep(.026,.055,VERTEX.y);
	tone = .77+.6*random.y;
}

void fragment(){
	vec3 sample_colour = texture(aggregate,chart).rgb;
	ALBEDO = sample_colour*vec3(1.26,1.13,1.06)*tone*(.76+.28*exposure);
	NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(aggregate_n,chart).rg,.47);
	AO = .58+.42*exposure;
	ROUGHNESS = .77;
}
