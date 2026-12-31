// Clock and shapes shared by every weapon effect. Effects are instances that know when they were born;
// nothing is stepped on the CPU after it has been placed.
#include "res://shaders/common.gdshaderinc"
uniform float now = 0.;
float cut(float d, float w) { float f = fwidth(d) + .0001; return clamp((w - d) / f + .5, 0., 1.); }
float spot(float r, float w) { return w > .002 ? clamp(1. - r / w, 0., 1.) : 0.; }      // a round core that closes to nothing
float ease_out(float t) { t = 1. - t; return 1. - t * t * t; }
vec3 hot(vec3 body, vec3 deep, float k) {
	float x = clamp(k,0.,1.28);
	float peak = max(body.r,max(body.g,body.b));
	vec3 tint = mix(deep,body,smoothstep(.0,.63,x));
	return mix(tint,vec3(peak),.68*smoothstep(.41,1.18,x))*(.16+1.68*x);
}
// The station's lens blooms hard. Whatever a round asks for, it settles just above the point where that starts,
// so the flash reads as a shape and the target stays visible through it.
vec3 soft(vec3 c, float top) { float m = max(c.r, max(c.g, c.b)); return c * top / (m + top * .55); }
