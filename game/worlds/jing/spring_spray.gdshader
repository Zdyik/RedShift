shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint = vec3(.64,.72,.75);
instance uniform vec4 stream;
varying flat vec4 state;

void vertex() {
	float i = float(INSTANCE_ID);
	vec3 seed = hash33(vec3(i,stream.w+.33,23.17));
	float duration = sqrt(2.*stream.x/9.81);
	float speed = 4.89+sin(stream.w)*.65;
	bool fine = i>=23.;
	bool spindrift = i>=23. && i<36.;
	float t = fract(TIME/(fine ? .81 : duration*1.58)+seed.y);
	float s = seed.x*2.-1.;
	float age = fine ? t*.81 : mix(.126,1.,t);
	float y = -stream.x*age*age;
	float wind = age*age*(4.8+3.6*seed.z);
	float z = speed*duration*age;
	float x = s*(stream.y+age*6.2)+wind;
	vec2 size = vec2(.64+seed.z,.56+.41*seed.x)*(.78+age*13.);
	if (fine) {
		// Droplets detach at the fractured lip and follow short arcs.
		x = s*1.48*stream.y+age*(s+1.3*seed.z);
		z = age*(speed+seed.z)+.5*seed.y;
		y = .11+(1.+1.6*seed.z)*age-4.905*age*age;
		size = vec2(.022+.051*seed.x,.037+.16*age);
		if(spindrift){
			// A little spray trails the rocks where the flow first splits.
			x = sign(s)*stream.y*(.75+.46*seed.z)+s*age*.76;
			y = .14+age*(1.2+seed.x)-5.9*age*age;
			size = vec2(.24+.52*seed.x,.21+.31*seed.z)*(.35+1.42*t);
		}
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
	state = vec4(seed.z,visibility,(fine && !spindrift) ? 1.:0.,size.x);
}

void fragment() {
	vec2 uv = UV*2.-1.;
	float radius = dot(uv,uv);
	if (radius>=1. || state.y<.002) discard;
	float alpha = .65*(1.-smoothstep(.1,.94,radius));
	if (state.z<.5) {
		vec2 p = uv*2.45+state.x*71.;
		float vapour = fbm2(p+vec2(-TIME*.17,TIME*.089),3);
		float raw = textureLod(scene_depth,SCREEN_UV,0.).r;
		vec4 back = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
		float intersection = smoothstep(.0,state.w*.35,VERTEX.z-back.z/back.w);
		float density = mix(.46,.197,smoothstep(.6,2.2,state.w));
		alpha = density*smoothstep(.12,.89,vapour)*(1.-radius)*(1.-radius)*intersection;
	}
	ALBEDO = tint*(.76+.42*state.x+.36*state.z);
	ALPHA = alpha*state.y;
}
