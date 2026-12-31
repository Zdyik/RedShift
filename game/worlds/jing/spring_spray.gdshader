shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint = vec3(.64,.72,.75);
instance uniform vec4 stream;
varying flat vec3 state;

void vertex() {
	float i = float(INSTANCE_ID);
	vec3 seed = hash33(vec3(i,stream.w+.33,23.17));
	float duration = sqrt(2.*stream.x/9.81);
	float speed = 2.68*stream.z/7.5;
	bool fine = i>=46.;
	float t = fract(TIME/(fine ? .81 : duration*1.58)+seed.y);
	float s = seed.x*2.-1.;
	float age = fine ? t*.81 : mix(.126,1.,t);
	float y = -stream.x*age*age;
	float wind = age*age*(4.8+3.6*seed.z);
	float z = .61+speed*duration*age;
	float x = s*(stream.y+age*6.2)+wind;
	vec2 size = vec2(.64+seed.z,.56+.41*seed.x)*(.78+age*13.);
	if (fine) {
		// Fine droplets and tongues are geometry in spring_breakup.gdshader.
		// Retain only the vapour carried off the edge and down the drop.
		x = s*stream.y*(.87+.27*seed.z)+s*age*.35;
		y = .13+age*(.26+seed.x)-5.35*age*age;
		z = .61+age*(speed+.47*seed.z)+.17*seed.y;
		size = vec2(.39+.58*seed.x,.74+.68*seed.z)*(.35+1.42*t);
	} else {
		z += (seed.z-.5)*6.*age;
		y += sin(2.*TIME*.27+i)*age;
	}
	vec4 centre = MODELVIEW_MATRIX*vec4(x,y,z,1.);
	float visibility = smoothstep(.0,.16,t)*(1.-smoothstep(.65,1.,t));
	visibility *= 1.-smoothstep(fine ? 26.:310.,fine ? 62.:480.,-centre.z);
	visibility *= smoothstep(.2,2.0,-centre.z);
	centre.xy += VERTEX.xy * size * min(1.,visibility*24.);
	VERTEX = centre.xyz;
	MODELVIEW_MATRIX = mat4(1.);
	state = vec3(seed.z,visibility,size.x);
}

void fragment() {
	vec2 uv = UV*2.-1.;
	float radius = dot(uv,uv);
	if (radius>=1. || state.y<.002) discard;

	vec2 p = uv*2.45+state.x*71.;
	float vapour = fbm2(p+vec2(-TIME*.17,TIME*.089),3);
	float raw = textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 back = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float intersection = smoothstep(.0,state.z*.35,VERTEX.z-back.z/back.w);
	float density = mix(.085,.139,smoothstep(.6,2.2,state.z));
	float alpha = density*smoothstep(.12,.89,vapour)*(1.-radius)*(1.-radius)*intersection;
	ALBEDO = tint*(.76+.42*state.x);
	ALPHA = alpha*state.y;
}
