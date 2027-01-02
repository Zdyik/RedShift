// Pressure front: a thin lit shell that bends what is behind it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color = vec3(1., .7, .3);
uniform float t = 1.;
uniform float flat_ = 0.;
uniform bool heated = false;
varying vec3 pos;
void vertex() { pos = VERTEX; }
void fragment() {
	float f = clamp(abs(dot(NORMAL, VIEW)), 0., 1.);
	float n = vnoise3(pos * 8. + t * 3.);
	float r = length(pos.xz) + (n - .5) * .095;
	float rim = flat_ > .5 ? smoothstep(.73, .95, r) * (1. - smoothstep(.95, 1.03, r)) : pow(1. - f, 2.6);
	float band = smoothstep(.32, .96, rim + (n - .5) * .64);
	float life = (1. - t) * (1. - t);
	vec2 push = (flat_ > .5 ? normalize(NORMAL.xy + vec2(.0001)) : NORMAL.xy) * rim * life * .023;
	vec2 uv = SCREEN_UV - push * vec2(1., -1.);
	float opacity = rim * .78 * (1. - smoothstep(.58, 1., t));
	if (heated) {
		// The shell already encloses the blast. Its local Y tracks buoyancy.
		// Advect short eddies in that space rather than rippling the whole image.
		vec2 flow = vec2(pos.x+pos.z*.74,pos.y-t*1.63);
		float swirl = vnoise2(flow*vec2(8.,5.)+(n-.5)*1.75)-.5;
		float curl = vnoise2(flow*vec2(19.,12.)+vec2(swirl*3.,t))-.5;
		float haze = (1.-smoothstep(.27,.84,pos.y)) * smoothstep(-.16,.12,pos.y);
		haze *= smoothstep(.13,.72,f)*(1.-smoothstep(.4,.98,t));
		if (flat_>.5) haze = 0.;
		float front = rim*life*smoothstep(.26,.76,n)*smoothstep(.005,.115,f);
		// Bound travel in pixels. Suppress displaced samples of foreground
		// silhouettes, including the player's own weapon, using reverse Z.
		vec2 offset = 5.*haze*vec2(swirl,curl*.76) + NORMAL.xy*vec2(1.,-1.)*front*4.;
		uv = clamp(SCREEN_UV-offset/VIEWPORT_SIZE, vec2(0.),vec2(1.));
		float z = textureLod(scene_depth,uv,0.).r;
		float visible = 1.-smoothstep(FRAGCOORD.z,FRAGCOORD.z+.0002,z);
		opacity = max(front*.31,haze*.54)*visible;
		band *= .14;
	}
	ALBEDO = textureLod(behind,uv,0.).rgb + tint * band * life * (flat_ > .5 ? .40 : .86);
	ALPHA = opacity;
}
