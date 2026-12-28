// World positions in metres; the colour and wave spectra stay with each map.
// A zero offset also covers the initial local frame of Vesper's ocean.
#include "res://shaders/common.gdshaderinc"
uniform vec2 origin = vec2(0.);

vec2 water_position(mat4 model, vec3 local_vertex) {
	return (model * vec4(local_vertex,1.)).xz + origin;
}

vec3 water_normal(vec2 gradient) {
	return normalize(vec3(gradient.x,1.,gradient.y));
}

vec3 water_view_normal(mat4 world_to_eye, vec2 gradient) {
	return normalize((world_to_eye * vec4(gradient.x,1.,gradient.y,0.)).xyz);
}

float water_fresnel(vec3 n, vec3 eye, float power) {
	return pow(1.-clamp(dot(n,eye),0.,1.),power);
}

// Only a transmitting surface needs a resolve of colour and depth. Opaque
// water keeps the native opaque pass, screen-space reflections and sky.
#ifdef TRANSMITTING_WATER
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

// Forward+ perspective, reverse Z. Screen space rays reflect piers, hulls
// and trees near the banks. Missing or off-screen hits fall back to the sky.
float eye_z(vec2 uv, mat4 ip) {
	float raw = textureLod(depth_map,uv,0.).r;
	return -ip[3].z/(ip[2].w*raw+ip[3].w);
}
vec3 bounce(vec3 at, vec3 ray,mat4 proj,mat4 ip) {
	float step_size = .053+min(85.,-at.z)*.0072;
	float march = step_size;
	float gap = 0.;
	vec2 pick = vec2(0.);
	float impact = 0.;
	for(int i=0; i<22; i++) {
		vec3 p = at+march*ray;
		vec4 clip = proj*vec4(p,1.);
		vec2 q = clip.xy/clip.w*.5+.5;
		if (p.z>-.08 || any(greaterThan(abs(q-.5),vec2(.499)))) break;
		float d = eye_z(q,ip);
		float delta = -p.z-d;
		if (delta>0. && delta<step_size*1.71+.19 && gap<=0.) {
			float t = min(1.,delta/max(.001,delta-gap));
			vec4 original = proj*vec4(at+(march-step_size*t)*ray,1.);
			pick = original.xy/original.w*.5+.5;
			if (abs(eye_z(pick,ip)-d) > step_size*1.83) pick = q;
			vec2 edge = min(q,1.-q);
			impact = smoothstep(0.,.046,min(edge.x,edge.y))*(1.-smoothstep(32.,90.,march));
			break;
		}
		gap = delta;
		step_size *= 1.24;
		march += step_size;
	}
	return vec3(pick,impact);
}

vec4 water_radiance(vec3 at, vec3 n, vec3 eye, mat4 view_matrix, mat4 proj, mat4 inv_proj) {
	vec3 ray = reflect(-eye,n);
	vec3 hit = vec3(0.);
	if (-at.z<136. && dot(ray,mat3(view_matrix)*vec3(0,1,0))>.002) {
		hit = bounce(at,ray,proj,inv_proj);
		hit.z *= 1.-smoothstep(76.,136.,-at.z);
	}
	vec3 mirror = min(textureLod(behind,hit.xy,0.).rgb,vec3(5.));
	return vec4(mirror,hit.z);
}
#endif
