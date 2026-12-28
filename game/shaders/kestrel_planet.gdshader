shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/kestrel_world.gdshaderinc"
uniform vec3 sun_dir;
uniform int destination;
varying vec3 n;
varying vec3 to_eye;
varying vec3 sun;
void vertex(){
	mat3 frame=transpose(mat3(MODEL_MATRIX));
	n=NORMAL;
	to_eye=frame*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)-VERTEX;
	sun=frame*sun_dir;
}
void fragment(){
	ALBEDO=marble(normalize(n),normalize(sun),normalize(to_eye),destination,TIME*.0015+.74)*1.18;
}
