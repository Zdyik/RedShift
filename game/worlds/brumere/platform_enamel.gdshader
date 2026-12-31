shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D works : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tours : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scratches : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int design;
varying flat float seed;

void vertex(){
	design = int(round(COLOR.a*8.));
	seed = INSTANCE_CUSTOM.z;
}

void fragment(){
	vec2 tile = vec2(float(design%2),float((design/2)%2));
	vec2 guard = clamp(fwidth(UV)*.7,vec2(.012,.01),vec2(.09));
	vec2 uv = (tile+clamp(UV,guard,1.-guard))*.5;
	vec2 dx = dFdx(UV)*.5, dy = dFdy(UV)*.5;
	vec3 glaze;
	if (design<4) glaze = textureGrad(works,uv,dx,dy).rgb;
	else glaze = textureGrad(tours,uv,dx,dy).rgb;
	vec2 edge = min(UV,1.-UV);
	float chip = 1.-smoothstep(.003,.049,min(edge.x,edge.y));
	float scuff = texture(scratches,UV*vec2(1.6,2.29)+seed).r;
	float gilt = smoothstep(.081,.46,glaze.r-glaze.b)*smoothstep(.10,.45,glaze.g);
	float spall = smoothstep(.32,.93,scuff+.23*chip)*(.16+.81*chip);
	float intact = 1.-spall;
	ALBEDO = mix(vec3(.14,.066,.032),glaze*(.95-.13*chip),intact);
	METALLIC = .08+.39*gilt*intact+.21*spall;
	NORMAL = bump_dd(VERTEX,NORMAL,.00032*gilt*intact-.00081*spall,1.);
	float glaze_r=clamp(.39+.28*chip+.24*scuff-.12*gilt,.24,.90);
	if(finish_detail && length(VERTEX)<24.){
		float mask=1.-smoothstep(9.,24.,length(VERTEX));
		tooling(VERTEX,UV*vec2(3.6,1.81)+seed,3.,mask,.28*gilt*intact,.0,NORMAL,glaze_r);
	}
	ROUGHNESS=filtered_roughness(glaze_r,NORMAL);
}
