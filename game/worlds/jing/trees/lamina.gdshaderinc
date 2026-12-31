#include "res://shaders/leaf_shadow.gdshaderinc"
// The fitted sky visibility is stored by rest vertex, so the indirect
// component follows the same moving blade without temporal reprojection.
uniform sampler2D crown_light : hint_default_white,filter_nearest,repeat_disable;
varying float crown_open;

float sky_visibility(int id, vec4 batch) {
	int crown_row=int(round(batch.z));
	if(batch.w<0. || crown_row<=0) return -1.;
	return texelFetch(crown_light,ivec2(id%1024,crown_row+id/1024),0).r;
}

float canopy_ambient(float original, float exposure) {
	if(exposure<0.) return original;
	float sky=smoothstep(.02,.81,exposure);
	return mix(original,.59+.41*sky,.68);
}

// Interpolated crown normals may point away from either side of the
// actual blade. Resolve the side using its wind-deformed plane, then
// preserve the curved vertex normals in that hemisphere. Both vectors
// are in view space. Do this before alpha rejection or texture relief.
vec3 blade_normal(vec3 p, vec3 eye, vec3 n, float plane_weight) {
	vec3 plane=cross(dFdx(p),dFdy(p));
	plane*=inversesqrt(max(dot(plane,plane),1.e-20));
	if(dot(plane,eye)<0.) plane=-plane;
	if(dot(plane,n)<0.) n=-n;
	vec3 curved=mix(n,plane,plane_weight);
	return normalize(curved-eye*min(0.,dot(curved,eye)));
}
