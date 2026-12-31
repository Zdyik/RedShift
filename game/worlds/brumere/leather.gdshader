shader_type spatial;
#include "wet_gear.gdshaderinc"
uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 material;
varying vec3 o;
void vertex(){
	material = CUSTOM0.xyz;
	o = VERTEX;
	gear_level=gear_height((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,TIME,CAMERA_POSITION_WORLD);
}
void fragment(){
	float grain = texture(hide,(o.xy+o.z*vec2(.19,.7))*6.).r;
	vec3 leather = pow(COLOR.rgb,vec3(2.2));
	ALBEDO = leather*(.76+grain*2.1);
	ROUGHNESS = clamp(material.x+.17-grain*.38,.19,.94);
	METALLIC = material.y;
	vec2 wet=gear_wet(grain*2.);
	ALBEDO*=1.-.32*wet.x*(1.-METALLIC);
	ROUGHNESS=mix(ROUGHNESS,.14,.44*wet.x+.55*wet.y);
	EMISSION = leather*vec3(1.,.59,.27)*material.z*3.;
}
