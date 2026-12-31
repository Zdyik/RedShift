shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled,
	unshaded, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"

varying flat float seed;
varying flat float travel;
varying flat float humidity;

void vertex() {
	float t = VERTEX.y+.5;
	float h = length(MODEL_MATRIX[1].xyz);
	float width = length(MODEL_MATRIX[0].xyz);
	seed = INSTANCE_CUSTOM.z * 97.;
	float time = air_seconds(TIME);
	travel = time * (3.1 + .35*sin(seed))/h;
	vec2 source = MODEL_MATRIX[3].xz;
	humidity = passing_mist(bank_phase(source,1.) + .036);
	// Share the pennants' wind and the mist cycle. Turn each cross-section
	// towards the viewer, keeping its centre above the mouth, even from below.
	vec2 gust = air_wind(source,time - 1.55*t,1.).xy;
	vec2 wind = air_current(1.)*.39 + gust*.19;
	vec3 drift = vec3(wind.x,0.,wind.y);
	vec3 bend = drift*t*t;
	bend.x += t*.047*sin(seed + 10.*t - 7.*travel);
	vec3 centre = MODELVIEW_MATRIX[3].xyz + mat3(VIEW_MATRIX)*(h*(vec3(0.,VERTEX.y,0.)+bend));
	vec3 flow = mat3(VIEW_MATRIX)*(vec3(0.,1.,0.)+2.*drift*t);
	vec3 across = cross(flow, -centre);
	across = dot(across,across) > .001 ? normalize(across) : vec3(1.,0.,0.);
	VERTEX = centre + across * VERTEX.x * width * (.34+.66*t);
}

void fragment() {
	vec2 q = vec2(UV.x-.5,1.-UV.y);
	vec2 lift = vec2(seed+q.x, q.y-travel);
	float curl = vnoise2(lift * vec2(3.,6.) + vec2(.43*travel,0.));
	float billow = fbm2(lift * vec2(5.,9.) + vec2(curl*.87, .34*travel), 4);
	float radial = abs(q.x + (curl-.5)*(.07+.21*q.y));
	float coverage = 1. - smoothstep(.015,.41,radial + (.48-billow)*(.13+.25*q.y));
	float smoke = coverage * smoothstep(.08,.63,billow+.11);
	smoke *= smoothstep(0.,.035,q.y)*(1.-smoothstep(.075,1.,q.y));
	ALBEDO = mix(vec3(.018,.015,.013),vec3(.192,.204,.21),.28*billow+.32*q.y+.32*(1.-coverage)+.07*humidity);
	ALPHA = COLOR.a * smoke * (1.-.24*humidity*q.y);
}
