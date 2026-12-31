// Dyed cotton and ballistic nylon. The weave fades when a pixel spans a thread.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "relay_canvas.gdshaderinc"
void vertex(){weave_position=VERTEX;}
void fragment(){
	canvas_surface(VERTEX,NORMAL,VIEW,ALBEDO,ROUGHNESS,SPECULAR);
}
