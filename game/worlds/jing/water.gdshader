shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec2 origin;
#include "res://shaders/common.gdshaderinc"
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz + origin;
}
void fragment() {
	float t = TIME;
	vec2 q = pos + vec2(sin(pos.y*.4+t*.37),sin(pos.x*.65+t*.45)) * .36;
	float a = fbm2(q * vec2(.66,2.18)+vec2(-.27,.72)*t,3);
	float b = fbm2(q.yx * vec2(1.26,.45)+vec2(.4,-.27)*t,3);
	float h = sin(dot(q,vec2(.67,2.1))+t*1.36+b*6.);
	NORMAL = normalize((VIEW_MATRIX * vec4(.14*(a-.5),1.,.18*(b-.5)+.009*h,0.)).xyz);
	float fres = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	vec3 deep = vec3(.011,.074,.066);
	vec3 mirror = vec3(.042,.112,.121);
	ALBEDO = mix(deep,mirror,fres)*(.98+.02*h);
	ROUGHNESS = .12;
	SPECULAR = .44;
}
