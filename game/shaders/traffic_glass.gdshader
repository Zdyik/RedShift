shader_type spatial;
render_mode cull_back, shadows_disabled;
#include "res://shaders/relay_reflect.gdshaderinc"
void fragment(){
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float fade=clamp(.38+.45*f+.12*abs(ray.y),.0,.86);
	ALBEDO=vec3(.008,.028,.041);
	EMISSION=skylight(ray,.94)*vec3(.55,.79,.89)*(.62+.415*f);
	ROUGHNESS=.11;
	SPECULAR=.34;
	METALLIC=.4;
	ALPHA=fade;
}
