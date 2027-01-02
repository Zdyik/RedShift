shader_type spatial;
render_mode blend_mix, unshaded, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D scene_depth: hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 cloud_tone : source_color;
uniform float strength;
varying float opacity;
varying float seed;
varying float width;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	width = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	seed = INSTANCE_CUSTOM.x;
	float d = distance(CAMERA_POSITION_WORLD,center);
	opacity = INSTANCE_CUSTOM.y * smoothstep(.17,.66,d/width) * (1.-smoothstep(1380.,2020.,d));
	// High drifting banks trail the river; keep a few detached wisps.
	float moisture=mix(air_weather.w,passing_mist(.086+.15*seed),.54);
	float bank = smoothstep(.36,.96,planet_weather.z);
	opacity *= mix(.09+.24*bank,.91+.21*bank,moisture);
	MODELVIEW_MATRIX = mat4(vec4(width,0,0,0),vec4(0,height,0,0),vec4(0,0,1,0),VIEW_MATRIX*vec4(center,1.));
}
void fragment() {
	vec2 span = UV*2.-1.;
	float radial = dot(span,span);
	if (radial > 1. || opacity<.003) discard;
	float depth = textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,depth,1.);
	float fade = smoothstep(0.,width*.086,VERTEX.z-back.z/back.w);
	vec2 p = span * vec2(3.92,1.56)+seed*79.;
	float t=air_seconds(TIME);
	p.x -= t*.034;
	float sweep = vnoise2(p*.43+vec2(t*.025,0.));
	float veil = fbm2(p + vec2(sweep*.36,sweep*1.61),4);
	float billow = smoothstep(.15,.77,veil*.77+sweep*.33-radial*.45);
	float wet = planet_weather.x;
	ALBEDO = cloud_tone*(.79+veil*.38)*mix(vec3(1.),vec3(.42,.52,.65),wet);
	ALBEDO += vec3(.19,.25,.33)*planet_weather.w;
	ALPHA = min(.84,billow*opacity*fade*(1.-radial)*strength);
}
