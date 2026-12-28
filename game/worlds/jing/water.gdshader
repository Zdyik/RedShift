shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/planet_water.gdshaderinc"
varying vec2 pos;
void vertex() {
	pos = water_position(MODEL_MATRIX,VERTEX);
}
void fragment() {
	float t = TIME;
	vec2 q = pos + vec2(sin(pos.y*.4+t*.37),sin(pos.x*.65+t*.45)) * .36;
	float a = fbm2(q * vec2(.66,2.18)+vec2(-.27,.72)*t,3);
	float b = fbm2(q.yx * vec2(1.26,.45)+vec2(.4,-.27)*t,3);
	float h = sin(dot(q,vec2(.67,2.1))+t*1.36+b*6.);
	NORMAL = water_view_normal(VIEW_MATRIX,vec2(.14*(a-.5),.18*(b-.5)+.009*h));
	float fres = water_fresnel(NORMAL,VIEW,4.);
	vec3 deep = vec3(.011,.074,.066);
	vec3 mirror = vec3(.042,.112,.121);
	ALBEDO = mix(deep,mirror,fres)*(.98+.02*h);
	ROUGHNESS = .12;
	SPECULAR = .44;
}
