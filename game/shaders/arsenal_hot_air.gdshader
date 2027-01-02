// A local wake drawn behind the fire and sparks. The density changes across
// the plume bend background detail. No tint or screen-wide displacement.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D opaque : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_z : hint_depth_texture, repeat_disable, filter_nearest;
varying flat float age;
varying flat float phase;
varying flat float blast;
varying flat float strength;
void vertex() {
	age = (now-INSTANCE_CUSTOM.x)/max(.001,INSTANCE_CUSTOM.y);
	phase = INSTANCE_CUSTOM.w * 31.;
	blast = INSTANCE_CUSTOM.z;
	vec3 base = (VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	vec3 rise = mat3(VIEW_MATRIX)*MODEL_MATRIX[1].xyz;
	float width = length(MODEL_MATRIX[0].xyz);
	vec2 across = length(rise.xy) > .0001 ? normalize(vec2(rise.y,-rise.x)) : vec2(1.,0.);
	float height = length(rise);
	// Reduce near-field coverage before the camera crosses a hot volume.
	// Fade the foreshortened silhouette when looking straight up/down.
	float dist = -base.z/max(.001,height);
	strength = smoothstep(.37,.96,dist)*smoothstep(.08,.41,length(rise.xy)/max(.001,height));
	float clearance = -base.z - max(rise.z,0.) - .18*width;
	strength *= smoothstep(.1,.42,clearance/max(.001,height));
	vec3 p = base + rise*(1.-UV.y);
	p.xy += across * width*VERTEX.x;
	p.z += .18*width;
	VERTEX = age < 0. || age >= 1. || strength < .001 ? vec3(0.,0.,-1.) : p;
	NORMAL = vec3(0.,0.,1.);
}
float nearest_z(vec2 uv) {
	// Reverse Z. Test all four texels contributing to the linear screen sample.
	vec4 taps = textureGather(scene_z,uv);
	return max(max(taps.x,taps.y),max(taps.z,taps.w));
}
void fragment() {
	float y = 1.-UV.y;
	float x = UV.x*2.-1.;
	float rise = age*mix(1.48,1.21,blast);
	vec2 q = vec2(x+phase,y-rise);
	float drift = vnoise2(q*vec2(1.67,3.9))-.5;
	float bend = vnoise2(q*vec2(3.14,4.6)+drift*1.52)-.5;
	float axis = x+drift*(.23+.56*y)+.21*bend;
	q.x += drift*.25;
	q.y += bend*.09;
	float eddy = vnoise2(q*vec2(6.1,8.3)+vec2(bend,-rise*1.45))-.5;
	float streak = vnoise2(q*vec2(13.7,15.8)+vec2(eddy*1.76,phase))-.5;
	// The head rises and spreads, then the last hot gas detaches from the source.
	float height = y+.084*eddy;
	float top = .11+rise*1.97;
	float bottom = .035+age*age*.61;
	float mask = smoothstep(bottom,bottom+.22,height)*(1.-smoothstep(top,top+.25,height));
	float radius = mix(.46,.65,blast)+.22*y+.12*bend;
	mask *= (1.-smoothstep(.13*radius,radius,abs(axis)));
	mask *= 1.-smoothstep(.76,.99,max(y,abs(x)));
	float density = mask*(.79+.65*bend+.45*eddy+.145*streak);
	// Screen gradient of integrated density, normalised by projected width.
	// At distance, shrink both displacement and contrast below a pixel.
	float pixels = 1./max(.0001,length(vec2(dFdx(UV.x),dFdy(UV.x))));
	vec2 gradient = vec2(dFdx(density),dFdy(density))*pixels*vec2(.154,.192);
	vec2 slope = gradient*inversesqrt(1.+dot(gradient,gradient));
	float pulse = smoothstep(.01,.12,age)*(1.-smoothstep(.42,.99,age));
	float amp = strength*pulse*smoothstep(14.,109.,pixels);
	float limit = min(pixels*.025,mix(8.5,10.,blast)*VIEWPORT_SIZE.y/720.);
	vec2 shift = slope*limit*amp/VIEWPORT_SIZE;
	vec2 border = min(SCREEN_UV,1.-SCREEN_UV)*VIEWPORT_SIZE;
	shift *= smoothstep(1.,limit+2.,min(border.x,border.y));
	vec2 uv = SCREEN_UV+shift;
	float closest = max(nearest_z(uv),nearest_z(SCREEN_UV+.5*shift));
	float visible = 1.-smoothstep(FRAGCOORD.z*.993,FRAGCOORD.z,closest);
	ALBEDO = textureLod(opaque,uv,0.).rgb;
	ALPHA = visible*smoothstep(.001,.13,mask)*smoothstep(0.,.22,amp)*.92;
}
