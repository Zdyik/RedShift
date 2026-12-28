// Prints, light boxes and screens, all from one sheet (art/town/signs.py).
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float air = 1.;
uniform float glow_gain = 1.;
varying vec4 pay;
varying vec4 light;
void vertex(){ pay=CUSTOM1; light=CUSTOM0; }
void fragment(){
	vec3 c=texture(art,UV).rgb;
	float glow=pay.z*12.*glow_gain;
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 mirror=skylight(ray,1.6)*(.03+.8*pow(1.-facing,5.));
	vec3 e=c*glow*mix(.78,1.,facing)+mirror;
	if(glow<=0.) e=c*(light.rgb+vec3(.10,.11,.15)*light.a*air)+mirror*light.a;
	ALBEDO=c*(glow>0.?.12:.9); ROUGHNESS=pay.x; SPECULAR=.4;
	vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float thick=air_thick(length(VERTEX))*air;
	EMISSION=mix(e,air_tint(8.,w.x),thick*.8);
	ALBEDO*=1.-thick;
}
