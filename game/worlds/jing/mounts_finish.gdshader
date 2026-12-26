shader_type spatial;
#include "res://shaders/common.gdshaderinc"
varying vec3 pigment;
varying flat vec4 finish;
varying vec3 point;
void vertex() {
	pigment = pow(COLOR.rgb,vec3(2.2));
	finish = CUSTOM0;
	point = VERTEX;
}
void fragment() {
	float coat = 1.0-step(0.5,abs(finish.w*32.0-2.0));
	float grain = vnoise3(point*vec3(138.0,172.0,45.0));
	float mottled = vnoise3(point*vec3(16.0,13.0,8.0));
	vec3 base = pigment * (0.884+0.168*grain+0.078*mottled);
	base *= 1.0+coat*(0.32*mottled+0.16*grain-0.24);
	ALBEDO = base;
	ROUGHNESS = clamp(finish.x+.089*(grain-.5),.13,.98);
	METALLIC = finish.y;
	EMISSION = base*finish.z*12.0;
	RIM = .25*coat;
	RIM_TINT = .65;
}
