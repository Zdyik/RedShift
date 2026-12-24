shader_type spatial;
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
instance uniform bool occupied=false;
varying vec3 loc;
varying vec3 pigment;
varying vec3 coat;
void vertex(){
	loc=VERTEX;
	if(occupied)VERTEX.y+=.112*smoothstep(.22,.54,loc.y);
	pigment=pow(COLOR.rgb,vec3(2.2));
	coat=CUSTOM0.xyz;
}
void fragment(){
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float f=arch_fresnel(dot(NORMAL,VIEW));
	vec3 env=skylight(ray,1.+coat.x*3.);
	bool liner=occupied && (loc.y>.525 || (abs(loc.x)>.725 && abs(loc.z)<1.46 && loc.y<.165));
	ALBEDO=liner?vec3(.009,.012,.016):pigment;
	METALLIC=coat.y;
	ROUGHNESS=filtered_roughness(coat.x,NORMAL);
	CLEARCOAT=.63*coat.y;
	CLEARCOAT_ROUGHNESS=.157;
	SPECULAR=.45;
	EMISSION=pigment*(.14+coat.z*9.)+env*(.028+.27*f+.134*coat.y)*(.42+coat.y);
	if(liner){
		EMISSION=vec3(.007,.009,.012);
		ROUGHNESS=.87;
		SPECULAR=.13;
		METALLIC=.0;
		CLEARCOAT=.0;
	}
}
