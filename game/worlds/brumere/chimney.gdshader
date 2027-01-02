shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled,
	unshaded, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"

varying flat float seed;
varying flat float travel;

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	float v = VERTEX.y+.5;
	seed = COLOR.a*83.;
	travel = TIME * 3.17/size.y;
	// Chimney stays pinned in world space while smoke drifts leeward.
	vec2 gust = air_wind(MODEL_MATRIX[3].xz,TIME-1.46*v,1.).xy;
	vec2 curl = air_current(1.)*(.13+.19*planet_wind.w)+gust*.267;
	vec3 drift = vec3(curl.x,.0,curl.y)*size.y*v*v;
	vec3 wind = (VIEW_MATRIX*vec4(drift,0.)).xyz;
	vec3 p = MODELVIEW_MATRIX[3].xyz;
	p.xy += VERTEX.xy*size;
	VERTEX = p+wind;
}

void fragment() {
	vec2 uv = vec2(UV.x-.5,1.-UV.y);
	vec2 flow = vec2(uv.x+seed,uv.y-travel);
	float billows = fbm2(flow*vec2(7.5,5.),3);
	float x = uv.x+.18*uv.y*(vnoise2(vec2(uv.y*4.-travel*3.,seed))-.5);
	x += (billows-.5)*(.065+.33*uv.y);
	float edge = .049 + uv.y*.38;
	float fog = 1.-smoothstep(.0,edge,abs(x));
	fog *= smoothstep(.0,.071,uv.y)*(1.-smoothstep(.06,1.,uv.y));
	fog *= smoothstep(.04,.7,billows);
	ALBEDO = mix(vec3(.055,.067,.078),vec3(.28,.31,.32),billows*.7+uv.y*.28);
	ALPHA = COLOR.a*fog*(1.-.29*planet_weather.x*uv.y);
}
