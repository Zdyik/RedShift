shader_type spatial;
render_mode shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
varying vec2 m;
void vertex(){
	m=VERTEX.xy*vec2(7.73,2.768);
}
void fragment(){
	float pixel=length(fwidth(m))*.51;
	float lip=1.-smoothstep(.081,.43,m.y+1.384);
	float trail=vnoise2(m*vec2(18.,.758));
	float salt=smoothstep(.21,.83,trail)*lip;
	vec4 rain=beaded_rain(m,pixel,TIME,.74,.69);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=mix(vec3(.105,.167,.174),vec3(.59,.57,.48),salt);
	ROUGHNESS=.136+.39*salt;
	EMISSION=vec3(.038,.069,.083)*(.27+rim)+rain.z*vec3(.081,.113,.149);
	ALPHA=clamp(.112+.376*rim+.431*salt+.263*rain.z,.09,.77);
}
