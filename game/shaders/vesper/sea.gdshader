shader_type spatial;
#include "res://shaders/common.gdshaderinc"
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y += .26*sin(world.x*.078+TIME*.76)+.16*cos(dot(world.xz,vec2(.14,.05))+TIME);
}
void fragment(){
	vec2 p = world.xz;
	float a = vnoise2(p*vec2(.28,.085)+TIME*vec2(.14,-.05));
	float b = vnoise2(p*vec2(.14,.66)-TIME*vec2(.03,.23));
	vec3 normal = normalize(vec3(.24*(a-.5),1.,.31*(b-.5)));
	NORMAL = (VIEW_MATRIX*vec4(normal,0.)).xyz;
	float horizon = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	ALBEDO = vec3(.006,.045,.066);
	ROUGHNESS = .18+.12*b;
	METALLIC = .45;
	EMISSION = vec3(.02,.093,.114)*(a*b*.65+horizon);
}
