shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_canvas.gdshaderinc"
#include "wet_gear.gdshaderinc"

void vertex(){
	weave_position=VERTEX;
	gear_level=gear_height((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,TIME,CAMERA_POSITION_WORLD);
}
void fragment(){
	canvas_surface(VERTEX,NORMAL,VIEW,ALBEDO,ROUGHNESS,SPECULAR);
	if(min(gear_level.x,gear_level.y)<.16){
		vec2 wet=gear_wet(vnoise3(weave_position*vec3(42.,25.,58.)));
		ALBEDO*=1.-.54*wet.x;
		ROUGHNESS=mix(ROUGHNESS,.46,wet.x)-.29*wet.y;
		SPECULAR+=.095*wet.x+.124*wet.y;
	}
}
