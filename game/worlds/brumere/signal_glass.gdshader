shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D film : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D streaks : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
varying flat vec2 size;
varying flat float seed;
void vertex(){
	size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	p = VERTEX.xy*size;
	seed = INSTANCE_CUSTOM.z;
}
void fragment(){
	vec2 uv = p*vec2(.98,.63)+seed;
	vec2 edge = size*.5-abs(p);
	float marks = texture(film,uv*.77).r;
	float drops = texture(grit,uv*vec2(2.16,.154)).g;
	float damp = smoothstep(.082,.225,drops+.27*marks);
	float spill = 1.-smoothstep(.015,.089+marks*.23,min(edge.x,edge.y));
	float frost = clamp(.27*damp+.32*spill+.46*marks,0.,1.);
	float glint = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(streaks,uv).rg,.039+.114*frost);
	ALBEDO = mix(vec3(.028,.047,.051),vec3(.192,.173,.134),frost);
	SPECULAR = .72;
	ROUGHNESS = filtered_roughness(.114+.36*frost,NORMAL);
	ALPHA = clamp(.128+.41*frost+.37*glint,.13,.68);
}
