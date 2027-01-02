shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
void fragment(){
	float panel = fract(UV.x*10.);
	float spine = smoothstep(.467,.49,abs(panel-.5));
	float hem = smoothstep(.968,.978,UV.y);
	float wet = vnoise2(UV*vec2(147.,22.)+vec2(0.,-TIME*.41))*sqrt(planet_weather.x);
	float rib = sin(panel*3.1416);
	ALBEDO = mix(tint*(.16+.23*rib+.12*wet),vec3(.027),spine);
	ROUGHNESS = .46-.19*planet_weather.y-.13*wet;
	METALLIC = .05;
	EMISSION = tint*(hem*1.56+.06*spine);
}
