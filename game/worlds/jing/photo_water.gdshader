shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 origin;
varying vec2 pos;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xz + origin;
}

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
void fragment() {
	float t = TIME;
	vec2 skew = mat2(vec2(.915,.404),vec2(-.404,.915))*pos;
	vec2 a = skew*vec2(.51,2.45)+t*vec2(-.21,.63);
	vec2 b = skew*vec2(1.37,8.2)-t*vec2(-.31,1.19);
	float fetch = smoothstep(.05,.87,vnoise2(skew*.036+t*.022));
	float large = fbm2(a,3)-.5;
	float ripple = fbm2(b+large*1.7,3)-.5;
	float cross_ripple = fbm2(pos*vec2(3.5,.91)-t*vec2(.41,.2),2)-.5;
	float far = smoothstep(39.,226.,-VERTEX.z);
	float amp = (.68+fetch*.52)*(1.-far*.67);
	vec2 gradient = vec2(large*.13+cross_ripple*.06,large*.19+ripple*.154)*amp;
	vec3 n = normalize(vec3(gradient.x,1.,gradient.y));
	NORMAL = mat3(VIEW_MATRIX)*n;
	float cosi = clamp(dot(NORMAL,VIEW),0.,1.);
	float f = .021+.979*pow(1.-cosi,5.);
	float path = max(0.,eye_z(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
	float depth = path*max(.065,cosi);
	float shallow = 1.-smoothstep(0.,.92,depth);
	vec2 under = SCREEN_UV+gradient*.034*smoothstep(.0,.31,path);
	if (eye_z(under,INV_PROJECTION_MATRIX)<-VERTEX.z) under = SCREEN_UV;
	vec3 bed = textureLod(behind,under,0.).rgb;
	vec3 ray = reflect(-VIEW,NORMAL);
	vec3 hit = vec3(0.);
	if (-VERTEX.z<136. && dot(ray,mat3(VIEW_MATRIX)*vec3(0,1,0))>.002) {
		hit = bounce(VERTEX,ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
		hit.z *= 1.-smoothstep(76.,136.,-VERTEX.z);
	}
	vec3 mirror = min(textureLod(behind,hit.xy,0.).rgb,vec3(5.));
	vec3 body = mix(vec3(.009,.025,.023),vec3(.038,.064,.044),shallow);
	float transmission = .79*exp(-1.9*path);
	ALBEDO = body*(1.-transmission)*(1.-.69*f)*(.9+fetch*.13);
	EMISSION = bed*vec3(.76,.91,.85)*transmission*(1.-f);
	// Use the HDR sky for reflections that leave the frame.
	RADIANCE = vec4(mirror,hit.z);
	SPECULAR = .31;
	ROUGHNESS = .117+.084*fetch;
}
